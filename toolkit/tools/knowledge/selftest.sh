#!/usr/bin/env bash
# selftest.sh — hermetic tests for check.sh, map.sh and index.sh.
#
# Usage: tools/knowledge/selftest.sh [--no-live]
# 1. Builds throw-away git repositories in a temporary directory (deleted on exit) and runs the
#    tools against them through KNOWLEDGE_REPO_* overrides. It asserts statuses, variant reporting,
#    exclusions, map extraction and that a planted sentinel "secret" never appears in any output.
# 2. Unless --no-live: snapshots the real api, frontend and infra repositories (refs, HEAD, index,
#    status), runs the tools read-only against them, and asserts that nothing changed.
# Writes only inside the temporary directory. Exit: 0 all passed | 1 failures.
set -u -f
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
LIVE=1; [[ ${1:-} == --no-live ]] && LIVE=0
T=$(mktemp -d "${TMPDIR:-/tmp}/kt-selftest.XXXXXX") || exit 1
trap 'rm -rf "$T"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS + 1)); printf 'PASS  %s\n' "$*"; }
bad() { FAIL=$((FAIL + 1)); printf 'FAIL  %s\n' "$*"; }
expect() { if [[ $2 == "$3" ]]; then ok "$1 [$3]"; else bad "$1: expected '$2', got '$3'"; fi; }
has()    { if grep -qF -- "$2" "$3"; then ok "$1"; else bad "$1: '$2' not found"; fi; }
hasnt()  { if grep -qF -- "$2" "$3"; then bad "$1: unexpected '$2'"; else ok "$1"; fi; }
G() { git -c user.name=selftest -c user.email=selftest@example.invalid -c commit.gpgsign=false -c init.defaultBranch=main "$@"; }
SENTINEL="kt-sentinel-$(od -An -N8 -tx1 /dev/urandom | tr -d ' \n')"
OUT=$T/out; mkdir -p "$OUT"

# ------------------------------------------------------------------ fixture: api repository
A=$T/websitesdb-api; mkdir -p "$A/handler"; G init -q "$A"
cat > "$A/app.go" <<EOF
package main

func main() {
	server := echo.New()
	secureAPI = server.Group("/api/")
	server.Use(handler.AccessLogger())
	server.POST("/api/login", handler.UserLogin)
	server.GET("/api/search/:index", handler.ReturnSearch)
	secureAPI.Use(echojwt.JWT([]byte("$SENTINEL")))
	secureAPI.GET("clusters", handler.GetClusters)
	secureAPI.PUT("cluster", handler.AddCluster)
	secureAPI.GET("ministry/:id", handler.GetMinistry)
	// secureAPI.GET("old", handler.Old)
	secureAPI.Match([]string{"GET"}, "multi", handler.Multi)
}
EOF
printf 'package handler\n\nfunc atomicReindex(alias string) error { return nil }\nfunc indexClusters() error { return atomicReindex("cluster") }\n' > "$A/handler/search.go"
printf 'package handler\n\nfunc Old() {}\n' > "$A/handler/old.go"
printf 'JWT_SECRET=%s\n' "$SENTINEL" > "$A/.env"
G -C "$A" add app.go handler/search.go handler/old.go .env && G -C "$A" commit -qm c1; C1=$(git -C "$A" rev-parse HEAD)
sed -i 's/"clusters", handler.GetClusters/"divisions", handler.GetDivisions/; s/"cluster", handler.AddCluster/"division", handler.AddDivision/' "$A/app.go"
printf 'package handler\n\nfunc atomicReindex(alias string) error { return nil }\nfunc indexDivisions() error { return atomicReindex("division") }\n' > "$A/handler/search.go"
printf 'package handler\n\nfunc extra() { server.GET("/api/extra", handler.Extra) }\n' > "$A/handler/routes_extra.go"
G -C "$A" rm -q handler/old.go && G -C "$A" add app.go handler/search.go handler/routes_extra.go && G -C "$A" commit -qm c2; C2=$(git -C "$A" rev-parse HEAD)
printf '// changed\n' >> "$A/handler/search.go"; G -C "$A" add handler/search.go && G -C "$A" commit -qm c3; C3=$(git -C "$A" rev-parse HEAD)
X=$(G -C "$A" commit-tree "$C3^{tree}" -p "$C1" -m rewritten)
G -C "$A" update-ref refs/remotes/origin/azure-prod "$C1"
G -C "$A" update-ref refs/remotes/origin/azure-dev "$C3"
G -C "$A" update-ref refs/remotes/origin/azure-stage "$C3"
G -C "$A" update-ref refs/heads/origin/azure-dev "$C1"
touch -d '30 days ago' "$A/.git/FETCH_HEAD"

# ------------------------------------------------------------------ fixture: frontend repository
F=$T/websitesdb-frontend; mkdir -p "$F/composables" "$F/plugins" "$F/pages" "$F/volumes" "$F/websitesdb-testing" "$F/credentials"; G init -q "$F"
printf 'export default defineNuxtPlugin(() => {\n  const api = $fetch.create({\n    baseURL: "/api",\n  });\n});\n' > "$F/plugins/api.ts"
cat > "$F/composables/useApiService.ts" <<'EOF'
export function useApiService() {
  const { $api } = useNuxtApp();

  function getDivisions() {
    return $api<Division[]>("/divisions");
  }

  function createDivision(d: EditDivision) {
    return $api("/division", {
      method: "PUT",
      body: d,
    });
  }

  function getMinistry(id: number) {
    return $api<Ministry | false>(
      `/ministry/${id}`,
    );
  }

  function search(url: string) {
    return $api(url, { method: "GET" });
  }

  function removeThing(id: number) {
    return $api.raw(`/thing/${id}`, { method: "DELETE" });
  }

  function weird(m: string) {
    return $api("/weird", { method: m });
  }
}
EOF
printf '<script setup>\nasync function fetchMaintenance() {\n  return await $fetch("/api/maintenance");\n}\nconst r = await fetch("https://example.invalid/x");\n</script>\n' > "$F/pages/m.vue"
printf 'export const x = () => $api("/should-not-appear-volumes");\n' > "$F/volumes/leak.ts"
printf 'export const y = () => $api("/should-not-appear-testing");\n' > "$F/websitesdb-testing/leak.ts"
printf 'export const z = () => $api("/should-not-appear-credentials");\n' > "$F/credentials/leak.ts"
printf 'NUXT_SECRET=%s\n' "$SENTINEL" > "$F/.env"
G -C "$F" add plugins/api.ts composables/useApiService.ts pages/m.vue volumes/leak.ts websitesdb-testing/leak.ts credentials/leak.ts .env && G -C "$F" commit -qm f1
G -C "$F" update-ref refs/remotes/origin/azure-dev "$(git -C "$F" rev-parse HEAD)"

export KNOWLEDGE_REPO_API=$A KNOWLEDGE_REPO_FRONTEND=$F KNOWLEDGE_REPO_INFRA=$A KNOWLEDGE_TODAY=2026-06-01

if ( . "$HERE/lib.sh"; kt_path_allowed infra 'nginx/websitesdb-api/nested.conf' ); then
  bad "infra nested api repository path is excluded"
else
  ok "infra nested api repository path is excluded"
fi
if ( . "$HERE/lib.sh"; kt_path_allowed infra 'traefik/websitesdb-frontend/nested.yml' ); then
  bad "infra nested frontend repository path is excluded"
else
  ok "infra nested frontend repository path is excluded"
fi

# ------------------------------------------------------------------ fixture documents
D=$T/docs; mkdir -p "$D/architecture" "$D/templates"
DEV=refs/remotes/origin/azure-dev; PROD=refs/remotes/origin/azure-prod
doc() {  # id status vdate sources(;-sep) anchors(;-sep) [depends] [class]
  local f="$D/architecture/$1.md" s
  { echo "---"; echo "id: $1"; echo "class: ${7:-B}"; echo "kind: flow"; echo "status: $2"; echo "summary: fixture $1"
    echo "depends_on: [${6:-}]"; echo "sources:"
    IFS=';' read -r -a arr <<< "$4"; for s in "${arr[@]}"; do echo "  - '$s'"; done
    echo "anchors:"; IFS=';' read -r -a arr <<< "$5"; for s in "${arr[@]}"; do echo "  - '$s'"; done
    echo "verified_date: $3"; echo "verified_by: selftest"; echo "---"; echo "# $1"; } > "$f"
}
AR='api | * | handler/search.go | func atomicReindex('
doc T-ok            verified 2026-05-30 "api | $DEV | $C3 | app.go handler/search.go" "$AR;api | * | app.go | secureAPI.GET(\"divisions\""
doc T-changed       verified 2026-05-30 "api | $DEV | $C2 | handler/search.go" "$AR"
doc T-stale-anchor  verified 2026-05-30 "api | $DEV | $C1 | app.go" "api | * | app.go | secureAPI.GET(\"clusters\""
doc T-stale-path    verified 2026-05-30 "api | $DEV | $C1 | handler/search.go handler/old.go" "$AR"
doc T-missing-ref   verified 2026-05-30 "api | refs/remotes/origin/does-not-exist | $C3 | handler/search.go" "$AR"
doc T-missing-pin   verified 2026-05-30 "api | $DEV | 0123456789abcdef0123456789abcdef01234567 | handler/search.go" "$AR"
doc T-short-sha     verified 2026-05-30 "api | $DEV | ${C3:0:7} | handler/search.go" "$AR"
doc T-rewritten     verified 2026-05-30 "api | $DEV | $X | handler/search.go" "$AR"
doc T-denied-path   verified 2026-05-30 "api | $DEV | $C3 | .env handler/search.go" "$AR"
doc T-out-of-scope  verified 2026-05-30 "testing | $DEV | $C3 | handler/search.go" "$AR"
doc T-head-source   verified 2026-05-30 "api | HEAD | $C3 | handler/search.go" "$AR"
doc T-dep-stale     verified 2026-05-30 "api | $DEV | $C3 | handler/search.go" "$AR" "T-stale-anchor"
doc T-dep-missing   verified 2026-05-30 "api | $DEV | $C3 | handler/search.go" "$AR" "T-nope"
doc T-old           verified 2020-01-01 "api | $DEV | $C3 | handler/search.go" "$AR"
doc T-no-promote    needs-review 2026-05-30 "api | $DEV | $C3 | handler/search.go" "$AR"
doc T-doc-error     verified 2026-05-30 "api | $DEV | $C3 | handler/search.go" "api | * | handler/search.go | NOT_IN_CODE_ANYWHERE"
doc T-class-d       verified 2026-05-30 "api | $DEV | $C3 | handler/search.go" "$AR" "" D
doc T-variant       verified 2026-05-30 "api | $DEV | $C3 | app.go handler/search.go;api | $PROD | $C1 | app.go handler/search.go" \
  "$AR;api | $DEV | app.go | secureAPI.GET(\"divisions\";api | $PROD | app.go | secureAPI.GET(\"clusters\""
printf -- '---\nid: T-template-ignored\nclass: B\n---\n' > "$D/templates/ignored.md"

snap() {  # repo dir -> fingerprint of refs, HEAD, index and status (read-only)
  ( cd "$1" && { git for-each-ref --format='%(refname) %(objectname)'; git rev-parse HEAD 2>/dev/null; git symbolic-ref -q HEAD
    sha256sum .git/index 2>/dev/null; stat -c '%Y %s' .git/index 2>/dev/null; git --no-optional-locks status --porcelain=v1 --untracked-files=normal; } | sha256sum )
}
SA=$(snap "$A"); SF=$(snap "$F")

# ------------------------------------------------------------------ check.sh
"$HERE/check.sh" --docs "$D" --brief > "$OUT/brief.txt" 2>&1; rc=$?
"$HERE/check.sh" --docs "$D" > "$OUT/full.txt" 2>&1
res() { awk -v id="$1" '$1 == id { for (i = 2; i <= NF; i++) if ($i ~ /^(result|effective|complete)=/) printf "%s ", $i }' "$OUT/brief.txt" | sed 's/ $//'; }
expect "ok: anchors present, pin = ref"                       "result=ok effective=verified complete=yes"            "$(res T-ok)"
expect "check 2: source changed since pin"                    "result=needs-review effective=needs-review complete=yes" "$(res T-changed)"
expect "check 3: anchor removed at ref"                       "result=stale effective=stale complete=yes"            "$(res T-stale-anchor)"
expect "check 2: source file deleted at ref"                  "result=stale effective=stale complete=yes"            "$(res T-stale-path)"
expect "check 6: missing ref"                                 "result=INCOMPLETE effective=INCOMPLETE complete=no"    "$(res T-missing-ref)"
expect "check 1: missing pinned commit"                       "result=INCOMPLETE effective=INCOMPLETE complete=no"    "$(res T-missing-pin)"
expect "check 1: short SHA refused"                           "result=INCOMPLETE effective=INCOMPLETE complete=no"    "$(res T-short-sha)"
expect "check 1: rewritten history (pin not an ancestor)"     "result=needs-review effective=needs-review complete=yes" "$(res T-rewritten)"
expect "policy: denied path (.env) refused"                   "result=INCOMPLETE effective=INCOMPLETE complete=no"    "$(res T-denied-path)"
expect "policy: out-of-scope repository refused"              "result=INCOMPLETE effective=INCOMPLETE complete=no"    "$(res T-out-of-scope)"
expect "policy: HEAD cannot be pinned"                        "result=INCOMPLETE effective=INCOMPLETE complete=no"    "$(res T-head-source)"
expect "check 4: stale dependency"                            "result=needs-review effective=needs-review complete=yes" "$(res T-dep-stale)"
expect "check 4: unknown dependency"                          "result=INCOMPLETE effective=INCOMPLETE complete=no"    "$(res T-dep-missing)"
expect "check 5: verification too old"                        "result=needs-review effective=needs-review complete=yes" "$(res T-old)"
expect "never promote: declared needs-review stays"           "result=ok effective=needs-review complete=yes"        "$(res T-no-promote)"
expect "check 3: anchor absent at pin = document error"       "result=INCOMPLETE effective=INCOMPLETE complete=no"    "$(res T-doc-error)"
expect "policy: class D refused"                              "result=INCOMPLETE effective=INCOMPLETE complete=no"    "$(res T-class-d)"
expect "variants: shared + ref-specific anchors"              "result=ok effective=verified complete=yes"            "$(res T-variant)"
expect "templates are ignored"                                "" "$(res T-template-ignored)"
expect "exit code 2 when INCOMPLETE present"                  "2" "$rc"
has   "variant evidence reported per ref"     "ref-specific 1/1 (variant evidence for this ref)" "$OUT/full.txt"
has   "check 6: shadowing branch warned"      "'refs/heads/origin/azure-dev' also exists" "$OUT/full.txt"
has   "check 6: old fetch warned"             "last fetch 30d ago" "$OUT/full.txt"
has   "check 2: changed file named"           "source file(s) changed since pin: handler/search.go" "$OUT/full.txt"

"$HERE/check.sh" --docs "$D" --doc T-variant --at "api=refs/remotes/origin/azure-stage" --at "api=HEAD" > "$OUT/probe.txt" 2>&1
has "probe: stage matches dev variant"       "variant of refs/remotes/origin/azure-dev: 1/1 ref-specific anchors present -> matches" "$OUT/probe.txt"
has "probe: stage does not match prod"       "variant of refs/remotes/origin/azure-prod: 0/1 ref-specific anchors present -> does not match" "$OUT/probe.txt"
has "probe: HEAD reports working tree state" "uncommitted changes in source paths: none" "$OUT/probe.txt"

# ------------------------------------------------------------------ map.sh
"$HERE/map.sh" routes --ref "$DEV" > "$OUT/routes.txt" 2>&1; rc=$?
has    "routes: summary counts"            "routes=5 (by group: server=2 secureAPI=3) unparsed=1 commented-out=1 outside-app.go=1" "$OUT/routes.txt"
has    "routes: group prefix + middleware"  "$(printf 'GET\t/api/divisions\thandler.GetDivisions\tsecureAPI\techojwt.JWT\tno')" "$OUT/routes.txt"
has    "routes: Match listed as UNPARSED"   "Match registration not parsed" "$OUT/routes.txt"
has    "routes: route outside app.go listed" "OUTSIDE-APP.GO	handler/routes_extra.go:3" "$OUT/routes.txt"
hasnt  "azure map output omits substantive sentinel" "$SENTINEL" "$OUT/routes.txt"
expect "routes: exit 2 when unparsed items exist" "2" "$rc"
"$HERE/map.sh" fe-calls --ref "$DEV" > "$OUT/fe.txt" 2>&1
has    "fe-calls: summary counts"       'calls=7 ($api=6 $fetch=1; static=4 template=2 dynamic=1; method-not-literal=1) files-with-calls=2 refs=1 unparsed=0 other-http=2' "$OUT/fe.txt"
has    "fe-calls: multi-line template"  "$(printf 'GET\t/ministry/{}\tgetMinistry\tcomposables/useApiService.ts:16\ttemplate\t$api')" "$OUT/fe.txt"
has    "fe-calls: method from options"  "$(printf 'PUT\t/division\tcreateDivision')" "$OUT/fe.txt"
has    "fe-calls: \$api.raw recognised"  "$(printf 'DELETE\t/thing/{}\tremoveThing')" "$OUT/fe.txt"
has    "fe-calls: dynamic path kept"    "$(printf 'GET\t-\tsearch')" "$OUT/fe.txt"
has    "fe-calls: excluded files counted, not named" "excluded by path policy: 3 file(s)" "$OUT/fe.txt"
hasnt  "fe-calls: volumes/ never mapped"            "should-not-appear-volumes" "$OUT/fe.txt"
hasnt  "fe-calls: websitesdb-testing never mapped"  "should-not-appear-testing" "$OUT/fe.txt"
hasnt  "fe-calls: credentials never mapped"         "should-not-appear-credentials" "$OUT/fe.txt"
"$HERE/map.sh" links --api-ref "$DEV" --fe-ref "$DEV" > "$OUT/links.txt" 2>&1
has "links: dev/dev summary" "fe-calls=7 match=3 match~param=0 ambiguous=0 unmatched=3 dynamic=1 | api-routes=5 api-only=2" "$OUT/links.txt"
"$HERE/map.sh" links --api-ref "$PROD" --fe-ref "$DEV" > "$OUT/links-x.txt" 2>&1
has "links: cross-ref mismatch detected" "$(printf 'UNMATCHED\tGET\t/api/divisions\tgetDivisions')" "$OUT/links-x.txt"
"$HERE/map.sh" routes --ref origin/azure-dev > "$OUT/shortref.txt" 2>&1; rc=$?
expect "map: short ref refused" "64" "$rc"

# ------------------------------------------------------------------ index.sh
"$HERE/index.sh" --docs "$D" --check > /dev/null 2>&1; expect "index: --check fails when INDEX.md missing" "1" "$?"
"$HERE/index.sh" --docs "$D" --write > /dev/null 2>&1
"$HERE/index.sh" --docs "$D" --check > /dev/null 2>&1; expect "index: --check passes after --write" "0" "$?"
has   "index: lists documents" "[T-variant](architecture/T-variant.md)" "$D/INDEX.md"
hasnt "index: ignores templates" "T-template-ignored" "$D/INDEX.md"

# ------------------------------------------------------------------ security and read-only
if git -C "$A" cat-file blob "$C3:app.go" | grep -qF -- "$SENTINEL"; then ok "control: sentinel is planted in fixture source"; else bad "control: sentinel missing from fixture"; fi
find "$OUT" -type f -name '*.txt' -exec cat {} + > "$OUT/all.log"; cat "$D/INDEX.md" >> "$OUT/all.log"
if (($(wc -l < "$OUT/all.log") > 100)); then ok "secret scan covers all outputs ($(wc -l < "$OUT/all.log") lines)"; else bad "secret scan input unexpectedly small"; fi
hasnt "no planted secret in any output" "$SENTINEL" "$OUT/all.log"
expect "fixture api repo unchanged by tools"      "$SA" "$(snap "$A")"
expect "fixture frontend repo unchanged by tools" "$SF" "$(snap "$F")"

# ------------------------------------------------------------------ live read-only run
if ((LIVE)); then
  unset KNOWLEDGE_REPO_API KNOWLEDGE_REPO_FRONTEND KNOWLEDGE_REPO_INFRA KNOWLEDGE_TODAY
  declare -A BEFORE=() LIVE_NAME=()
  for k in api frontend infra; do
    r=$( . "$HERE/lib.sh" && kt_repo_dir "$k" ) || continue
    [[ -d $r/.git ]] && { BEFORE[$r]=$(snap "$r"); LIVE_NAME[$r]="websitesdb-$k"; }
  done
  if ((${#BEFORE[@]} == 3)); then
    "$HERE/check.sh" > "$OUT/live-check.txt" 2>&1
    "$HERE/check.sh" --at api=HEAD --at frontend=HEAD > "$OUT/live-probe.txt" 2>&1
    "$HERE/map.sh" routes --ref HEAD > /dev/null 2>&1
    "$HERE/map.sh" fe-calls --ref HEAD > /dev/null 2>&1
    "$HERE/index.sh" > /dev/null 2>&1
    for r in "${!BEFORE[@]}"; do expect "live: ${LIVE_NAME[$r]} unchanged (refs, HEAD, index, status)" "${BEFORE[$r]}" "$(snap "$r")"; done
  else
    printf 'SKIP  live read-only run: real repositories not all present\n'
  fi
fi

printf '\nselftest: %d passed, %d failed\n' "$PASS" "$FAIL"
((FAIL == 0))
