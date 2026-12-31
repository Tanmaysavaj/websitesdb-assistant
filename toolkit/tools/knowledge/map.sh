#!/usr/bin/env bash
# map.sh — generate application maps on demand from an explicit ref (read-only).
#
# Usage:
#   tools/knowledge/map.sh routes   --ref REF                   API route registrations (websitesdb-api)
#   tools/knowledge/map.sh fe-calls --ref REF                   frontend $api calls and source files (websitesdb-frontend)
#   tools/knowledge/map.sh links    --api-ref REF --fe-ref REF [--fe-base PATH]
#                                                               frontend calls joined to API routes
# REF is a fully qualified ref (refs/heads|remotes|tags/...) or HEAD (committed state only).
# --fe-base supplies the $api baseURL when plugins/api.ts does not declare it as a literal; it is
# reported as caller-supplied (not verified from source).
# Output is generated on demand and must not be committed. Extraction is heuristic: anything not
# parsed is listed (UNPARSED, REF, OTHER-HTTP, OUTSIDE-APP.GO, DYNAMIC, UNMATCHED), never dropped.
# Exit: 0 complete | 2 output contains unparsed or incomplete items | 64 usage error.
set -u -f
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"

usage() { sed -n '2,15p' "$0" >&2; exit 64; }
CMD=${1:-}; (($#)) && shift
REF=; AREF=; FREF=; FEBASE=
while (($#)); do
  (($# >= 2)) || usage
  case "$1" in --ref) REF=$2 ;; --api-ref) AREF=$2 ;; --fe-ref) FREF=$2 ;; --fe-base) FEBASE=$2 ;; *) usage ;; esac
  shift 2
done
[[ -z $FEBASE || $FEBASE =~ ^/[A-Za-z0-9_/-]*$ ]] || kt_die "--fe-base must look like /api"

resolve() {  # repo-key ref -> M_DIR M_SHA
  M_DIR=$(kt_repo_dir "$1") || kt_die "repository '$1' is unavailable or out of scope"
  [[ $2 == HEAD ]] || kt_ref_valid "$2" || kt_die "ref must be fully qualified (refs/heads|remotes|tags/...) or HEAD: '$2'"
  M_SHA=$(kt_resolve "$M_DIR" "$2") || true
  [[ -n $M_SHA ]] || kt_die "ref not found in $(kt_repo_name "$1"): $2"
}

FE_GLOBS=('*.vue' '*.ts' '*.js' '*.mjs' '*.cjs')

# Machine records: R method path handler group group_mw route_mw line | G echo mw | UNPARSED | COMMENTED | O loc | X msg
routes_tsv() {
  local dir=$1 sha=$2 loc
  if ! kt_git "$dir" cat-file -e "$sha:app.go" 2>/dev/null; then printf 'X\tapp.go not found at this commit\n'; return; fi
  kt_git "$dir" cat-file blob "$sha:app.go" | awk -f "$KT_DIR/routes.awk" | awk -F'\t' -v OFS='\t' '
    function pfx(v, d) { if (d > 20) return "?"; if (v in GP) return pfx(GPAR[v], d + 1) GP[v]; if (v in E) return ""; return "?" }
    function gmw(v, d,   x) { if (d > 20 || !(v in GP)) return ""; x = gmw(GPAR[v], d + 1); if (MW[v] != "") x = (x == "" ? MW[v] : x "+" MW[v]); return x }
    $1 == "ECHO"  { E[$3] = 1; next }
    $1 == "GROUP" { GP[$3] = $5; GPAR[$3] = $4; next }
    $1 == "MW"    { MW[$3] = (MW[$3] == "" ? $4 : MW[$3] "+" $4); next }
    $1 == "ROUTE" { n++; RL[n] = $2; RR[n] = $3; RV[n] = $4; RP[n] = $5; RH[n] = $6; RM[n] = $7; next }
    { print }
    END {
      for (v in E) if (MW[v] != "") print "G", v, MW[v]
      for (i = 1; i <= n; i++) {
        p = pfx(RR[i], 0); g = gmw(RR[i], 0)
        print "R", RV[i], (p == "?" ? "?" RP[i] : p RP[i]), RH[i], RR[i], (g == "" ? "-" : g), RM[i], RL[i]
      }
    }'
  kt_git "$dir" grep -n -E '[A-Za-z_][A-Za-z0-9_]*\.(GET|POST|PUT|DELETE|PATCH)\("' "$sha" -- '*.go' ':(exclude)app.go' 2>/dev/null \
    | cut -d: -f2,3 | while IFS= read -r loc; do kt_path_allowed api "${loc%%:*}" && printf 'O\t%s\n' "$loc"; done
}

# Machine records: CALL file line method kind path function client | REF file line | UNPARSED file line reason | H loc | E count
fecalls_tsv() {
  local dir=$1 sha=$2 f loc excluded=0
  while IFS= read -r f; do
    f=${f#"$sha":}
    if kt_path_allowed frontend "$f"; then
      kt_git "$dir" cat-file blob "$sha:$f" | awk -v FILE="$f" -f "$KT_DIR/fecalls.awk"
    else excluded=$((excluded + 1)); fi
  done < <(kt_git "$dir" grep -l -F -e '$api' -e '$fetch' "$sha" -- "${FE_GLOBS[@]}" 2>/dev/null)
  printf 'E\t%s\n' "$excluded"
  kt_git "$dir" grep -n -E '(\$fetch\.create|useFetch|axios(\.[a-z]+)?|(^|[^A-Za-z0-9_.$])fetch)\(' "$sha" -- "${FE_GLOBS[@]}" 2>/dev/null \
    | cut -d: -f2,3 | while IFS= read -r loc; do kt_path_allowed frontend "${loc%%:*}" && printf 'H\t%s\n' "$loc"; done
}

fe_baseurl() {
  kt_git "$1" cat-file blob "$2:plugins/api.ts" 2>/dev/null \
    | sed -n 's/.*baseURL:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1 | grep -E '^/?[A-Za-z0-9_/-]*$' || true
}

cmd_routes() {
  [[ -n $REF ]] || usage
  resolve api "$REF"
  local data; data=$(routes_tsv "$M_DIR" "$M_SHA")
  echo "# map: api-routes | repo: websitesdb-api | ref: $REF | commit: $M_SHA"
  echo "# source: app.go route registrations + scan of other *.go files for route-like calls"
  echo "# extraction: heuristic; GROUP_MIDDLEWARE lists .Use() identifiers declared in app.go (execution order not evaluated)"
  printf '%s\n' "$data" | awk -F'\t' '$1 == "G" { print "# global middleware (" $2 ".Use): " $3 } $1 == "X" { print "# INCOMPLETE: " $2 }'
  printf 'METHOD\tPATH\tHANDLER\tGROUP\tGROUP_MIDDLEWARE\tROUTE_MIDDLEWARE\tAPP.GO_LINE\n'
  printf '%s\n' "$data" | awk -F'\t' -v OFS='\t' '$1 == "R" { print $2, $3, $4, $5, $6, $7, $8 }'
  printf '%s\n' "$data" | awk -F'\t' '
    $1 == "R" { n++; if (!($5 in g)) k[++nk] = $5; g[$5]++ }
    $1 == "UNPARSED" { u++; print "UNPARSED\tapp.go:" $2 "\t" $3 }
    $1 == "COMMENTED" { c++ }
    $1 == "O" { o++; print "OUTSIDE-APP.GO\t" $2 "\tnot parsed" }
    $1 == "X" { x++ }
    END { s = ""; for (i = 1; i <= nk; i++) s = s " " k[i] "=" g[k[i]]
          printf "# summary: routes=%d (by group:%s) unparsed=%d commented-out=%d outside-app.go=%d\n", n, s, u, c, o
          exit (u + o + x > 0) ? 2 : 0 }'
}

cmd_fecalls() {
  [[ -n $REF ]] || usage
  resolve frontend "$REF"
  local data base; data=$(fecalls_tsv "$M_DIR" "$M_SHA"); base=$(fe_baseurl "$M_DIR" "$M_SHA")
  echo "# map: frontend-api-calls | repo: websitesdb-frontend | ref: $REF | commit: $M_SHA"
  echo "# source: tracked ${FE_GLOBS[*]} files containing \$api or \$fetch (allowlisted paths only)"
  echo "# extraction: heuristic; \${...} shown as {}; method defaults to GET when no method option; '?' = not a literal"
  echo "# \$api PATH values are relative to baseURL (plugins/api.ts): ${base:-not a literal in plugins/api.ts (INCOMPLETE)}; \$fetch PATH values are absolute"
  printf 'METHOD\tPATH\tFUNCTION\tFILE:LINE\tKIND\tCLIENT\n'
  printf '%s\n' "$data" | awk -F'\t' -v OFS='\t' '$1 == "CALL" { print $4, $6, $7, $2 ":" $3, $5, $8 }'
  printf '%s\n' "$data" | awk -F'\t' -v B="$base" '
    $1 == "CALL" { n++; k = $5; sub(/-raw$/, "", k); kind[k]++; cl[$8]++; if ($4 == "?") mq++; files[$2] = 1 }
    $1 == "REF" { r++; print "REF\t" $2 ":" $3 "\t$api referenced, not called" }
    $1 == "UNPARSED" { u++; print "UNPARSED\t" $2 ":" $3 "\t" $4 }
    $1 == "H" { h++; print "OTHER-HTTP\t" $2 "\tother HTTP client usage (not mapped)" }
    $1 == "E" { e = $2 }
    END { nf = 0; for (f in files) nf++
          if (e > 0) print "# excluded by path policy: " e " file(s) (names not shown)"
          printf "# summary: calls=%d ($api=%d $fetch=%d; static=%d template=%d dynamic=%d; method-not-literal=%d) files-with-calls=%d refs=%d unparsed=%d other-http=%d\n", n, cl["$api"], cl["$fetch"], kind["static"], kind["template"], kind["dynamic"], mq, nf, r, u, h
          exit (u > 0 || B == "") ? 2 : 0 }'
}

cmd_links() {
  [[ -n $AREF && -n $FREF ]] || usage
  resolve api "$AREF"; local adir=$M_DIR asha=$M_SHA
  resolve frontend "$FREF"; local fdir=$M_DIR fsha=$M_SHA
  local base basenote; base=$(fe_baseurl "$fdir" "$fsha")
  echo "# map: fe-api-links | api: websitesdb-api $AREF $asha | frontend: websitesdb-frontend $FREF $fsha"
  echo "# join: method + normalised path (\$api: baseURL + path; \$fetch: absolute path; :param and \${...} -> {}; query and trailing / ignored)"
  echo "# MATCH exact | MATCH~param static segment matched a parameter | AMBIGUOUS several routes | UNMATCHED | DYNAMIC | API-ONLY no frontend call"
  if [[ -n $base ]]; then
    basenote="declared literal in plugins/api.ts"
    [[ -n $FEBASE && $FEBASE != "$base" ]] && basenote+="; --fe-base $FEBASE ignored"
  elif [[ -n $FEBASE ]]; then base=$FEBASE; basenote="caller-supplied via --fe-base (NOT verified from source)"
  else basenote="INCOMPLETE: not a literal in plugins/api.ts; joined without a prefix (use --fe-base)"; fi
  echo "# frontend \$api baseURL: ${base:-<none>} ($basenote)"
  printf 'STATUS\tMETHOD\tFE_PATH\tFE_FUNCTION\tFE_FILE:LINE\t->\tAPI_ROUTE\tHANDLER\n'
  { routes_tsv "$adir" "$asha"; fecalls_tsv "$fdir" "$fsha"; } | awk -F'\t' -v OFS='\t' -v BASE="$base" '
    function norm(p,   n, a, i, s, out) {
      sub(/\?.*$/, "", p); n = split(p, a, "/"); out = ""
      for (i = 1; i <= n; i++) { s = a[i]; if (s == "") continue; if (s ~ /^:/ || s ~ /\{\}/ || s == "*") s = "{}"; out = out "/" s }
      return (out == "") ? "/" : out
    }
    function cmp(f, a,   nf, na, F, A, i, ex) {
      nf = split(f, F, "/"); na = split(a, A, "/"); if (nf != na) return 0; ex = 2
      for (i = 2; i <= nf; i++) { if (F[i] == A[i]) continue; if (F[i] == "{}" || A[i] == "{}") { ex = 1; continue }; return 0 }
      return ex
    }
    $1 == "R" { nr++; RM[nr] = $2; RO[nr] = $3; RP[nr] = norm($3); RH[nr] = $4; RL[nr] = $8; next }
    $1 == "CALL" { nc++; CM[nc] = $4; CK[nc] = $5; CP[nc] = $6; CF[nc] = $7; CL[nc] = $2 ":" $3; CC[nc] = $8; next }
    $1 == "UNPARSED" || $1 == "O" || $1 == "X" { bad++ }
    END {
      for (c = 1; c <= nc; c++) {
        if (CK[c] ~ /^dynamic/) { print "DYNAMIC", CM[c], "-", CF[c], CL[c], "->", "-", "path is not a literal"; dyn++; continue }
        fp = (CC[c] == "$fetch") ? norm(CP[c]) : norm(BASE "/" CP[c]); best = 0; nb = 0; cand = ""
        for (r = 1; r <= nr; r++) {
          if (CM[c] != "?" && RM[r] != "Any" && RM[r] != CM[c]) continue
          lv = cmp(fp, RP[r]); if (lv == 0) continue
          if (lv > best) { best = lv; nb = 1; cand = r } else if (lv == best) { nb++; cand = cand " " r }
        }
        if (nb == 0) { print "UNMATCHED", CM[c], fp, CF[c], CL[c], "->", "-", "-"; um++; continue }
        st = (nb > 1) ? "AMBIGUOUS" : (best == 2 ? "MATCH" : "MATCH~param")
        if (nb > 1) amb++; else if (best == 2) mx++; else mp++
        k = split(cand, cs, " ")
        for (x = 1; x <= k; x++) { r = cs[x]; USED[r] = 1; print st, CM[c], fp, CF[c], CL[c], "->", RM[r] " " RO[r], RH[r] " app.go:" RL[r] }
      }
      for (r = 1; r <= nr; r++) if (!(r in USED)) { print "API-ONLY", RM[r], RO[r], "-", "-", "->", RM[r] " " RO[r], RH[r] " app.go:" RL[r]; ao++ }
      printf "# summary: fe-calls=%d match=%d match~param=%d ambiguous=%d unmatched=%d dynamic=%d | api-routes=%d api-only=%d | unparsed-inputs=%d\n", nc, mx, mp, amb, um, dyn, nr, ao, bad
      exit (bad > 0 || BASE == "") ? 2 : 0
    }'
  local rc=$?
  [[ $basenote == caller-supplied* ]] && ((rc == 0)) && rc=2
  return $rc
}

case "$CMD" in
  routes) cmd_routes ;;
  fe-calls) cmd_fecalls ;;
  links) cmd_links ;;
  *) usage ;;
esac
