#!/usr/bin/env bash
# check.sh — read-only verification of engineering knowledge documents.
#
# Usage: tools/knowledge/check.sh [--docs DIR] [--doc ID]... [--at REPO=REF]... [--brief]
#   --docs DIR      knowledge directory (default: docs/engineering)
#   --doc ID        report only this document id (repeatable; dependencies are still evaluated)
#   --at REPO=REF   informational probe of the selected documents at another ref, e.g.
#                   --at api=HEAD before relying on a document during a task (repeatable)
#   --brief         one line per document
#
# Checks: 1 pinned commit exists, 2 source paths changed since pin, 3 anchors present,
#         4 dependency status, 5 verification age, 6 ref health and fetch freshness.
# Results: ok < needs-review < INCOMPLETE < stale. Documents are never edited and the
# effective status is never better than the declared status.
# Exit: 0 all ok | 1 needs-review or stale present | 2 INCOMPLETE present | 64 usage error.
# Env: KNOWLEDGE_MAX_AGE_DAYS (90), KNOWLEDGE_FETCH_WARN_DAYS (7), KNOWLEDGE_TODAY (YYYY-MM-DD).
set -u -f
. "$(cd "$(dirname "$0")" && pwd)/lib.sh"

DOCS=$KT_DOCS_DEFAULT; BRIEF=0; ONLY=(); AT=()
MAX_AGE=${KNOWLEDGE_MAX_AGE_DAYS:-90}; FETCH_WARN=${KNOWLEDGE_FETCH_WARN_DAYS:-7}
TODAY=${KNOWLEDGE_TODAY:-$(date +%F)}

while (($#)); do
  case "$1" in
    --docs) DOCS=${2:?--docs needs a directory}; shift 2 ;;
    --doc) ONLY+=("${2:?--doc needs an id}"); shift 2 ;;
    --at) AT+=("${2:?--at needs REPO=REF}"); shift 2 ;;
    --brief) BRIEF=1; shift ;;
    -h|--help) sed -n '2,17p' "$0"; exit 0 ;;
    *) kt_die "unknown argument: $1 (see --help)" ;;
  esac
done
[[ -d $DOCS ]] || kt_die "docs directory not found: $DOCS"
DOCS=$(cd "$DOCS" && pwd)
[[ $MAX_AGE =~ ^[0-9]+$ && $FETCH_WARN =~ ^[0-9]+$ ]] || kt_die "age thresholds must be whole numbers of days"
TODAY_S=$(date -d "$TODAY" +%s 2>/dev/null) || kt_die "invalid KNOWLEDGE_TODAY: $TODAY"
NOW_S=$(date +%s)

R_OK=0; R_NR=1; R_INC=2; R_STALE=3
RNAME=(ok needs-review INCOMPLETE stale)

# ---------------------------------------------------------------- load documents
declare -a F_PATH F_ID F_CLASS F_STATUS F_VDATE F_DEPS F_SRCS F_ANCS
declare -A IDX DUP FETCH_CACHE
SKIPPED=0; N=0
while IFS= read -r f; do
  id=; cls=; st=; vd=; deps=; srcs=; ancs=
  while IFS=$'\t' read -r t k v; do
    case "$t:$k" in
      S:id) id=$v ;; S:class) cls=$v ;; S:status) st=$v ;; S:verified_date) vd=$v ;;
      L:depends_on) deps+=$v$'\n' ;; L:sources) srcs+=$v$'\n' ;; L:anchors) ancs+=$v$'\n' ;;
    esac
  done < <(kt_fm "$f")
  if [[ -z $id ]]; then SKIPPED=$((SKIPPED + 1)); continue; fi
  F_PATH[N]=${f#"$DOCS"/}; F_ID[N]=$id; F_CLASS[N]=$cls; F_STATUS[N]=$st; F_VDATE[N]=$vd
  F_DEPS[N]=$deps; F_SRCS[N]=$srcs; F_ANCS[N]=$ancs
  if [[ -n ${IDX[$id]+x} ]]; then DUP[$id]=1; else IDX[$id]=$N; fi
  N=$((N + 1))
done < <(kt_doc_files "$DOCS")

# ---------------------------------------------------------------- helpers
RES=0; COMPLETE=1; LOG=""; WARNS=0
raise() { (($1 > RES)) && RES=$1; (($1 == R_INC)) && COMPLETE=0; return 0; }
issue() { local r=$1; shift; raise "$r"; LOG+="  ! [${RNAME[r]}] $*"$'\n'; }
warn()  { WARNS=$((WARNS + 1)); LOG+="  ~ [warn] $*"$'\n'; }
info()  { LOG+="  $*"$'\n'; }
safe()  { [[ $1 =~ ^[]A-Za-z0-9_./@:*[-]+$ ]] && printf '%s' "$1" || printf '<unprintable>'; }
short() { printf '%s' "${1:0:12}"; }

fetch_age() {  # repo dir -> days since last fetch, or "unknown"
  local d=$1 fh
  if [[ -z ${FETCH_CACHE[$d]+x} ]]; then
    fh=$(kt_git "$d" rev-parse --git-path FETCH_HEAD 2>/dev/null)
    [[ -n $fh && $fh != /* ]] && fh="$d/$fh"
    if [[ -n $fh && -f $fh ]]; then FETCH_CACHE[$d]=$(((NOW_S - $(stat -c %Y "$fh")) / 86400)); else FETCH_CACHE[$d]=unknown; fi
  fi
  printf '%s' "${FETCH_CACHE[$d]}"
}

# "repo | ref | sha | paths"  -> P_REPO P_REF P_SHA P_PATHS (returns 1 if malformed)
parse_source() {
  local a=$1
  [[ $a == *'|'*'|'*'|'* ]] || return 1
  P_REPO=$(kt_trim "${a%%|*}"); a=${a#*|}
  P_REF=$(kt_trim "${a%%|*}"); a=${a#*|}
  P_SHA=$(kt_trim "${a%%|*}"); P_PATHS=$(kt_trim "${a#*|}")
}
# "repo | * or ref | path | literal" -> A_REPO A_SCOPE A_PATH A_LIT (literal may contain '|')
parse_anchor() {
  local a=$1
  [[ $a == *'|'*'|'*'|'* ]] || return 1
  A_REPO=$(kt_trim "${a%%|*}"); a=${a#*|}
  A_SCOPE=$(kt_trim "${a%%|*}"); a=${a#*|}
  A_PATH=$(kt_trim "${a%%|*}"); A_LIT=${a#*|}; A_LIT=${A_LIT# }
}

# ---------------------------------------------------------------- pass 1: own checks
declare -a OWN_RES OWN_COMPLETE OWN_LOG
eval_doc() {
  local i=$1 id=${F_ID[$1]} cls=${F_CLASS[$1]} st=${F_STATUS[$1]}
  local -a S_REPO=() S_REF=() S_SHA=() S_CUR=() S_DIR=() S_PIN=() S_PATHS=() SH_OK=() SH_N=() SC_OK=() SC_N=()
  local -a lines
  local line n=0 rc pin_rc pin_ok anc dir cur p changed cnt age vs tag j k=0 matched fa alt sname ahead
  RES=0; COMPLETE=1; LOG=""

  [[ $id =~ $KT_RE_ID ]] || issue $R_INC "invalid id (allowed: letters, digits, . _ -)"
  [[ -n ${DUP[$id]+x} ]] && issue $R_INC "duplicate id in docs directory"
  case "$cls" in
    A|B|C) ;;
    D) issue $R_INC "class D (temporary/contextual) content must not be stored as knowledge" ;;
    *) issue $R_INC "missing or invalid class (A, B or C)" ;;
  esac
  case "$st" in draft|verified|needs-review|stale|superseded) ;; *) issue $R_INC "missing or invalid status" ;; esac

  # checks 6, 1, 2 — per source
  mapfile -t lines <<< "${F_SRCS[i]}"
  for line in "${lines[@]}"; do
    [[ -z $line ]] && continue
    n=$((n + 1))
    if ! parse_source "$line"; then issue $R_INC "src#$n: expected 'repo | ref | full-sha | path [path...]'"; continue; fi
    tag="src#$n $(safe "$P_REPO") $(safe "$P_REF")"
    dir=$(kt_repo_dir "$P_REPO"); rc=$?
    if ((rc == 2)); then issue $R_INC "$tag: repository out of toolkit scope (allowed: api, frontend, infra)"; continue; fi
    if ((rc != 0)); then issue $R_INC "$tag: repository not available locally"; continue; fi
    if [[ $P_REF == HEAD ]]; then issue $R_INC "$tag: HEAD is contextual; pin sources to a named ref"; continue; fi
    kt_ref_valid "$P_REF" || { issue $R_INC "$tag: ref must be fully qualified (refs/heads|remotes|tags/...)"; continue; }
    kt_sha_valid "$P_SHA" || { issue $R_INC "$tag: pin must be a full 40-character lowercase commit SHA"; continue; }
    local -a okp=() pl=()
    read -r -a pl <<< "$P_PATHS"
    for p in "${pl[@]}"; do
      if kt_path_allowed "$P_REPO" "$p"; then okp+=("$p"); else issue $R_INC "$tag: path refused by allowlist/deny-list policy: $(safe "$p")"; fi
    done
    ((${#okp[@]})) || { issue $R_INC "$tag: no permitted source paths"; continue; }

    cur=$(kt_resolve "$dir" "$P_REF")
    pin_ok=0; kt_git "$dir" cat-file -e "$P_SHA^{commit}" 2>/dev/null && pin_ok=1
    anc=0; ahead="?"
    if [[ -n $cur ]] && ((pin_ok)) && kt_git "$dir" merge-base --is-ancestor "$P_SHA" "$cur" 2>/dev/null; then
      anc=1; ahead=$(kt_git "$dir" rev-list --count "$P_SHA..$cur" 2>/dev/null)
    fi
    fa=n/a; [[ $P_REF == refs/remotes/* ]] && fa=$(fetch_age "$dir")
    info "[$tag] pin=$P_SHA now=${cur:-missing} commits-since-pin=$ahead fetch-age=${fa}$([[ $fa =~ ^[0-9]+$ ]] && echo d)"

    # check 6: ref health and freshness
    [[ -z $cur ]] && issue $R_INC "$tag: ref not found locally (not fetched, deleted or renamed)"
    if [[ $P_REF == refs/remotes/* ]]; then
      sname=${P_REF#refs/remotes/}
      for alt in "refs/heads/$sname" "refs/tags/$sname"; do
        kt_git "$dir" show-ref --verify --quiet "$alt" && warn "$tag: '$alt' also exists, so the short name '$sname' is ambiguous; always use the fully qualified ref"
      done
      if [[ $fa == unknown ]]; then warn "$tag: no fetch record; remote-tracking ref age unknown (results reflect local refs only)"
      elif ((fa > FETCH_WARN)); then warn "$tag: last fetch ${fa}d ago (> ${FETCH_WARN}d); results reflect local refs only"; fi
    fi

    # check 1: pinned commit exists and is still in the ref's history
    ((pin_ok)) || issue $R_INC "$tag: pinned commit $P_SHA not found (rewritten history, garbage-collected or not fetched)"
    [[ -n $cur ]] && ((pin_ok && !anc)) && issue $R_NR "$tag: pinned commit is not an ancestor of the ref (history rewritten or ref moved)"

    # check 2: source paths changed since the pin
    if [[ -n $cur ]] && ((pin_ok)); then
      for p in "${okp[@]}"; do
        kt_git "$dir" cat-file -e "$P_SHA:$p" 2>/dev/null || issue $R_INC "$tag: $p not present at pinned commit (document error)"
        kt_git "$dir" cat-file -e "$cur:$p" 2>/dev/null || issue $R_STALE "$tag: source path no longer exists at ref: $p"
      done
      if [[ $P_SHA != "$cur" ]]; then
        changed=$(kt_git "$dir" diff --no-ext-diff --no-textconv --name-only "$P_SHA" "$cur" -- "${okp[@]}" 2>/dev/null)
        if [[ -n $changed ]]; then
          cnt=$(printf '%s\n' "$changed" | wc -l)
          issue $R_NR "$tag: $cnt source file(s) changed since pin: $(printf '%s\n' "$changed" | while IFS= read -r p; do kt_path_allowed "$P_REPO" "$p" && printf '%s ' "$p"; done)"
        fi
      fi
    fi
    S_REPO+=("$P_REPO"); S_REF+=("$P_REF"); S_SHA+=("$P_SHA"); S_CUR+=("$cur"); S_DIR+=("$dir"); S_PIN+=("$pin_ok"); S_PATHS+=(" ${okp[*]} ")
    SH_OK+=(0); SH_N+=(0); SC_OK+=(0); SC_N+=(0)
  done
  if [[ $cls == B || $cls == C ]] && ((n == 0)); then issue $R_INC "class $cls documents require at least one source"; fi

  # check 3: anchors
  mapfile -t lines <<< "${F_ANCS[i]}"
  for line in "${lines[@]}"; do
    [[ -z $line ]] && continue
    k=$((k + 1))
    if ! parse_anchor "$line"; then issue $R_INC "anchor#$k: expected 'repo | * or ref | path | literal'"; continue; fi
    [[ -n $A_LIT && ${#A_LIT} -le 200 ]] || { issue $R_INC "anchor#$k: literal must be 1-200 characters"; continue; }
    kt_path_allowed "$A_REPO" "$A_PATH" || { issue $R_INC "anchor#$k: path refused by allowlist/deny-list policy"; continue; }
    [[ $A_SCOPE == '*' ]] || kt_ref_valid "$A_SCOPE" || { issue $R_INC "anchor#$k: scope must be * or a fully qualified ref"; continue; }
    matched=0
    for j in "${!S_REPO[@]}"; do
      [[ ${S_REPO[j]} == "$A_REPO" ]] || continue
      [[ $A_SCOPE == '*' || $A_SCOPE == "${S_REF[j]}" ]] || continue
      matched=1
      if [[ ${S_PATHS[j]} != *" $A_PATH "* ]]; then issue $R_INC "anchor#$k: $A_PATH is not listed in the paths of src#$((j + 1))"; continue; fi
      if [[ $A_SCOPE == '*' ]]; then SH_N[j]=$((SH_N[j] + 1)); else SC_N[j]=$((SC_N[j] + 1)); fi
      pin_rc=-1; rc=0
      if [[ ${S_PIN[j]} == 1 ]]; then
        kt_git "${S_DIR[j]}" grep -q -F -e "$A_LIT" "${S_SHA[j]}" -- "$A_PATH" </dev/null 2>/dev/null; pin_rc=$?
        ((pin_rc == 1)) && issue $R_INC "anchor#$k ($A_PATH): not present at the pinned commit of src#$((j + 1)) (document error)"
        ((pin_rc > 1)) && issue $R_INC "anchor#$k ($A_PATH): git grep failed at pin"
      fi
      [[ -n ${S_CUR[j]} ]] || continue
      ((pin_rc == 1)) && continue
      if [[ ${S_CUR[j]} == "${S_SHA[j]}" ]] && ((pin_rc >= 0)); then rc=$pin_rc; else
        kt_git "${S_DIR[j]}" grep -q -F -e "$A_LIT" "${S_CUR[j]}" -- "$A_PATH" </dev/null 2>/dev/null; rc=$?
      fi
      case $rc in
        0) if [[ $A_SCOPE == '*' ]]; then SH_OK[j]=$((SH_OK[j] + 1)); else SC_OK[j]=$((SC_OK[j] + 1)); fi ;;
        1) issue $R_STALE "anchor#$k ($A_PATH): missing at src#$((j + 1)) $(safe "${S_REF[j]}")" ;;
        *) issue $R_INC "anchor#$k ($A_PATH): git grep failed at ref" ;;
      esac
    done
    ((matched)) || issue $R_INC "anchor#$k: no matching source for repo '$(safe "$A_REPO")' scope '$(safe "$A_SCOPE")'"
  done
  if [[ $cls == B || $cls == C ]] && ((k == 0)); then issue $R_INC "class $cls documents require at least one anchor (staleness is otherwise undetectable)"; fi
  for j in "${!S_REPO[@]}"; do
    info "[anchors src#$((j + 1))] shared ${SH_OK[j]}/${SH_N[j]}, ref-specific ${SC_OK[j]}/${SC_N[j]}$( ((SC_N[j] > 0)) && echo ' (variant evidence for this ref)')"
  done

  # check 5: verification age
  case "$st" in
    verified|needs-review)
      if [[ ${F_VDATE[i]} =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] && vs=$(date -d "${F_VDATE[i]}" +%s 2>/dev/null); then
        age=$(((TODAY_S - vs) / 86400))
        if ((age < 0)); then issue $R_INC "verified_date is in the future"
        elif ((age > MAX_AGE)); then issue $R_NR "last verified $age days ago (max $MAX_AGE)"
        else info "[age] verified $age day(s) ago (max $MAX_AGE)"; fi
      else issue $R_INC "verified_date missing or not YYYY-MM-DD"; fi ;;
    *) info "[age] not applicable to status '$(safe "$st")'" ;;
  esac
  OWN_RES[i]=$RES; OWN_COMPLETE[i]=$COMPLETE; OWN_LOG[i]=$LOG
}

for ((i = 0; i < N; i++)); do eval_doc "$i"; done

selected() {
  ((${#ONLY[@]} == 0)) && return 0
  local o; for o in "${ONLY[@]}"; do [[ $o == "${F_ID[$1]}" ]] && return 0; done; return 1
}
effective() {
  case "$1" in
    draft|superseded|stale) printf '%s' "$1" ;;
    verified|needs-review) case $2 in 0) printf '%s' "$1" ;; 1) printf needs-review ;; 2) printf INCOMPLETE ;; 3) printf stale ;; esac ;;
    *) printf INCOMPLETE ;;
  esac
}

# ---------------------------------------------------------------- pass 2: dependencies + report
echo "check.sh | read-only knowledge verification | docs=${DOCS#"$KT_ROOT"/} | today=$TODAY | max-age=${MAX_AGE}d | fetch-warn=${FETCH_WARN}d"
declare -A COUNT=([ok]=0 [needs-review]=0 [INCOMPLETE]=0 [stale]=0)
SHOWN=0
for ((i = 0; i < N; i++)); do
  selected "$i" || continue
  SHOWN=$((SHOWN + 1))
  RES=${OWN_RES[i]}; COMPLETE=${OWN_COMPLETE[i]}; LOG=${OWN_LOG[i]}
  ndeps=0
  # check 4: dependency status (one level; no cascading)
  while IFS= read -r d; do
    [[ -z $d ]] && continue
    ndeps=$((ndeps + 1))
    if [[ -z ${IDX[$d]+x} ]]; then issue $R_INC "depends_on '$(safe "$d")' not found"; continue; fi
    j=${IDX[$d]}
    if [[ ${F_STATUS[j]} == stale || ${F_STATUS[j]} == superseded || ${OWN_RES[j]} == "$R_STALE" ]]; then
      issue $R_NR "dependency $d is stale or superseded"
    elif [[ ${OWN_RES[j]} == "$R_INC" ]]; then warn "dependency $d could not be fully verified"
    elif [[ ${OWN_RES[j]} == "$R_NR" || ${F_STATUS[j]} == needs-review ]]; then info "[deps] $d needs review (informational)"
    else info "[deps] $d ok (declared ${F_STATUS[j]})"; fi
  done <<< "${F_DEPS[i]}"
  ((ndeps)) || info "[deps] none"
  r=${RNAME[RES]}; COUNT[$r]=$((COUNT[$r] + 1))
  eff=$(effective "${F_STATUS[i]}" "$RES")
  comp=$( ((COMPLETE)) && echo yes || echo no)
  if ((BRIEF)); then
    printf '%-34s result=%-12s effective=%-12s complete=%-3s %s\n' "$(safe "${F_ID[i]}")" "$r" "$eff" "$comp" "${F_PATH[i]}"
  else
    echo
    echo "$(safe "${F_ID[i]}")  [${F_PATH[i]}]  class=$(safe "${F_CLASS[i]:-?}") declared=$(safe "${F_STATUS[i]:-?}")"
    printf '%s' "$LOG"
    echo "  => result=$r effective=$eff complete=$comp"
  fi
done

# ---------------------------------------------------------------- optional probe (--at)
PROBE_INC=0
for spec in "${AT[@]}"; do
  prepo=${spec%%=*}; pref=${spec#*=}
  echo
  echo "probe $(safe "$prepo")=$(safe "$pref") (informational; does not change any status)"
  pdir=$(kt_repo_dir "$prepo") || { echo "  INCOMPLETE: repository out of scope or unavailable"; PROBE_INC=1; continue; }
  [[ $pref == HEAD ]] || kt_ref_valid "$pref" || { echo "  INCOMPLETE: ref must be fully qualified or HEAD"; PROBE_INC=1; continue; }
  psha=$(kt_resolve "$pdir" "$pref") || true
  [[ -n $psha ]] || { echo "  INCOMPLETE: ref not found"; PROBE_INC=1; continue; }
  if [[ $pref == HEAD ]]; then
    echo "  HEAD=$psha branch=$(kt_git "$pdir" symbolic-ref -q --short HEAD 2>/dev/null || echo detached)"
  else echo "  commit=$psha"; fi
  for ((i = 0; i < N; i++)); do
    selected "$i" || continue
    declare -A VOK=() VN=() PINS=()
    pp=" "; sok=0; sn=0
    mapfile -t lines <<< "${F_SRCS[i]}"
    for line in "${lines[@]}"; do
      parse_source "$line" || continue
      [[ $P_REPO == "$prepo" ]] || continue
      kt_sha_valid "$P_SHA" || continue
      read -r -a parr <<< "$P_PATHS"
      for p in "${parr[@]}"; do kt_path_allowed "$prepo" "$p" && [[ $pp != *" $p "* ]] && pp+="$p "; done
      PINS[$P_REF]=$P_SHA
    done
    ((${#PINS[@]})) || continue
    mapfile -t lines <<< "${F_ANCS[i]}"
    for line in "${lines[@]}"; do
      parse_anchor "$line" || continue
      [[ $A_REPO == "$prepo" ]] && kt_path_allowed "$prepo" "$A_PATH" || continue
      kt_git "$pdir" grep -q -F -e "$A_LIT" "$psha" -- "$A_PATH" </dev/null 2>/dev/null; rc=$?
      if [[ $A_SCOPE == '*' ]]; then sn=$((sn + 1)); ((rc == 0)) && sok=$((sok + 1))
      else VN[$A_SCOPE]=$((${VN[$A_SCOPE]:-0} + 1)); ((rc == 0)) && VOK[$A_SCOPE]=$((${VOK[$A_SCOPE]:-0} + 1)); fi
    done
    echo "  $(safe "${F_ID[i]}"): shared anchors $sok/$sn present"
    for v in "${!VN[@]}"; do
      vo=${VOK[$v]:-0}
      if ((vo == VN[$v])); then m="matches"; elif ((vo == 0)); then m="does not match"; else m="partially matches"; fi
      echo "    variant of $(safe "$v"): $vo/${VN[$v]} ref-specific anchors present -> $m"
    done
    for v in "${!PINS[@]}"; do
      read -r -a parr <<< "$pp"
      c=$(kt_git "$pdir" diff --no-ext-diff --no-textconv --name-only "${PINS[$v]}" "$psha" -- "${parr[@]}" 2>/dev/null | wc -l)
      kt_git "$pdir" cat-file -e "${PINS[$v]}^{commit}" 2>/dev/null || c="? (pin missing)"
      echo "    source files differing from pin of $(safe "$v"): $c"
    done
    if [[ $pref == HEAD ]]; then
      read -r -a parr <<< "$pp"
      u=$(kt_git "$pdir" diff --no-ext-diff --no-textconv --name-only HEAD -- "${parr[@]}" 2>/dev/null)
      echo "    uncommitted changes in source paths: $( [[ -n $u ]] && printf '%s' "$u" | tr '\n' ' ' || echo none)"
    fi
    unset VOK VN PINS
  done
done

echo
echo "summary: docs=$SHOWN ok=${COUNT[ok]} needs-review=${COUNT[needs-review]} INCOMPLETE=${COUNT[INCOMPLETE]} stale=${COUNT[stale]} warnings=$WARNS skipped-without-front-matter=$SKIPPED"
if ((COUNT[INCOMPLETE] > 0 || PROBE_INC)); then exit 2; fi
if ((COUNT[needs-review] > 0 || COUNT[stale] > 0)); then exit 1; fi
exit 0
