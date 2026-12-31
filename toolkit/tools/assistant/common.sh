# common.sh — shared helpers for the Jira-driven assistant tools (sourced, not executed).
#
# Sourcing only defines functions and variables (plus what lib.sh sets); it reads no file.
# as_conf_load reads config/assistant.conf, or $ASSISTANT_CONF when set (self-test only), into:
#   AS_CONF           the configuration file that was read
#   AS_PROJECT_KEYS   array of Jira project keys (ticket_project_keys)
#   AS_TICKET_SOURCE  manual | rovo-mcp (ticket_source; rovo-mcp is usable only if as_rovo_approved)
#   AS_TICKETS_DIR    root of the ticket working folders (tickets_dir, "~/" expanded)
#   AS_ROVO_APPROVAL  optional rovo_mcp_approval: path of the class A decision record that approves
#                     rovo-mcp ("~/" expanded; a relative path is relative to the toolkit root)
#   AS_JIRA_SITE      optional jira_site, as written; as_rovo_approved requires <site>.atlassian.net
# Unknown keys are ignored. A missing file, a missing or empty required key, or an unrecognised value
# is refused with an error naming the file (data-model.md › Project key configuration). The optional
# Jira keys never stop the script: a bad value only makes as_rovo_approved fall back to manual intake.
# No project or ticket key is hardcoded here; keys come only from the configuration (FR-003, FR-004).

. "$(cd "$(dirname "${BASH_SOURCE[0]}")/../knowledge" && pwd)/lib.sh"

AS_CONF=
AS_PROJECT_KEYS=()
AS_TICKET_SOURCE=
AS_TICKETS_DIR=
AS_ROVO_APPROVAL=
AS_JIRA_SITE=
AS_ROVO_ID=
AS_ROVO_REASON=

AS_RE_PROJECT_LIST='^[A-Z][A-Z0-9]*([[:space:]]*,[[:space:]]*[A-Z][A-Z0-9]*)*$'
AS_RE_KEY='^([A-Z][A-Z0-9]*)-[1-9][0-9]*$'
AS_RE_JIRA_SITE='^[a-z0-9]([a-z0-9-]*[a-z0-9])?\.atlassian\.net$'
AS_RE_DECISION_ID='^A-decision-[0-9]+-[a-z0-9-]+$'
AS_RE_APPROVER="^[[:alpha:]][[:alnum:] .,;:&/@()'-]*\$"

as_conf_file() { printf '%s\n' "${ASSISTANT_CONF:-$KT_ROOT/config/assistant.conf}"; }

# Value of the first non-comment "key=value" line for key $2 in file $1, trimmed.
# Read the same way as lib.sh's kt_conf_repo. Fails when the key is absent or its value is empty.
as_conf_value() {
  local v
  v=$(awk -F= -v k="$2" '$0 !~ /^[[:space:]]*#/ && $1 == k { sub(/^[^=]*=/, ""); print; exit }' "$1") || return 1
  v=$(kt_trim "$v")
  [[ -n $v ]] || return 1
  printf '%s\n' "$v"
}

# Load and validate the configuration. Call directly, not in $(...): on error it exits via kt_die (64).
as_conf_load() {
  local f v k parts
  f=$(as_conf_file)
  [[ -f $f && -r $f ]] || kt_die "assistant configuration missing or unreadable: $f"

  v=$(as_conf_value "$f" ticket_project_keys) || kt_die "ticket_project_keys missing or empty in $f"
  [[ $v =~ $AS_RE_PROJECT_LIST ]] ||
    kt_die "ticket_project_keys must be a comma-separated list of [A-Z][A-Z0-9]* keys in $f"
  IFS=, read -r -a parts <<<"$v"
  AS_PROJECT_KEYS=()
  for k in "${parts[@]}"; do AS_PROJECT_KEYS+=("$(kt_trim "$k")"); done

  v=$(as_conf_value "$f" ticket_source) || kt_die "ticket_source missing or empty in $f"
  case $v in
    manual|rovo-mcp) AS_TICKET_SOURCE=$v ;;
    *) kt_die "unrecognised ticket_source '$v' in $f (expected manual or rovo-mcp)" ;;
  esac

  v=$(as_conf_value "$f" tickets_dir) || kt_die "tickets_dir missing or empty in $f"
  [[ $v == "~/"* ]] && v="$HOME/${v#\~/}"
  AS_TICKETS_DIR=$v

  AS_ROVO_APPROVAL=
  if v=$(as_conf_value "$f" rovo_mcp_approval); then
    [[ $v == "~/"* ]] && v="$HOME/${v#\~/}"
    [[ $v == /* ]] || v="$KT_ROOT/$v"
    AS_ROVO_APPROVAL=$v
  fi

  AS_JIRA_SITE=
  if v=$(as_conf_value "$f" jira_site); then
    AS_JIRA_SITE=$v
  fi

  AS_CONF=$f
}

# Approval fields of a decision record, strictly: prints "key<TAB>value" for id, class, kind, status,
# approved_by and approved_date, with comments and one pair of matching quotes removed. Fails when the
# file does not open and close its front matter with "---", when one of these fields appears twice or
# in any spelling other than an unquoted, unindented "key:" line (quoted, indented, list, "? key" or
# different case), when any other unindented line is not a plain "name:" key or a "- " list item
# (escaped, quoted, anchored or tagged keys, or "..."), or when an indented line continues one of them.
as_approval_fm() {
  awk '
    function norm(s,   c) {
      sub(/^[ \t]+/, "", s)
      if (s ~ /^#/) s = ""; else sub(/[ \t]+#.*$/, "", s)
      sub(/[ \t]+$/, "", s); c = substr(s, 1, 1)
      if (length(s) >= 2 && (c == "\"" || c == "\047") && substr(s, length(s)) == c) s = substr(s, 2, length(s) - 2)
      return s
    }
    function keyof(s,   c) {
      sub(/^[ \t]*([-?][ \t]+)?/, "", s); sub(/:.*/, "", s); sub(/[ \t]+$/, "", s); c = substr(s, 1, 1)
      if (length(s) >= 2 && (c == "\"" || c == "\047") && substr(s, length(s)) == c) s = substr(s, 2, length(s) - 2)
      return tolower(s)
    }
    BEGIN { OFS = "\t"; n = split("id class kind status approved_by approved_date", a, " "); for (i = 1; i <= n; i++) want[a[i]] = 1 }
    { sub(/\r$/, "") }
    NR == 1 { if ($0 != "---") { bad = 1; exit }; next }
    $0 == "---" { closed = 1; exit }
    /^[ \t]*(#.*)?$/ { next }
    {
      if (cont && $0 ~ /^[ \t]/) { bad = 1; exit }
      if ($0 !~ /^([ \t]|-([ \t]|$))/ && $0 !~ /^[A-Za-z_][A-Za-z0-9_-]*[ \t]*:([ \t]|$)/) { bad = 1; exit }
      cont = 0; k = keyof($0)
      if (!(k in want)) next
      if ($0 !~ ("^" k "[ \t]*:([ \t]|$)") || (k in val)) { bad = 1; exit }
      v = $0; sub(/^[^:]*:/, "", v); val[k] = norm(v); cont = 1
    }
    END { if (bad || !closed) exit 1; for (k in val) print k, val[k] }
  ' "$1"
}

# Rovo MCP approval (FR-010, FR-012). Returns 0 only when ticket_source=rovo-mcp, jira_site is a
# <site>.atlassian.net host, and rovo_mcp_approval names a readable class A decision record with
# well-formed front matter, an A-decision id, status: verified, a real approved_by (not empty, a
# placeholder word or a <placeholder>) and an approved_date (YYYY-MM-DD) not in the future.
# A human sets status: verified; agents never do. Otherwise returns 1 and sets AS_ROVO_REASON
# (fixed text, no file content); the caller falls back to manual intake. Sets AS_ROVO_ID on success.
as_rovo_approved() {
  local fm k v lc run i j id= cls= kind= st= by= ad= IFS=$' \t\n'
  local ph='none|tbd|tbc|tba|todo|pending|awaiting|placeholder|unknown|null'
  local phrase=' (to be (determined|confirmed|announced|decided)|not (applicable|available|approved|yet)) '
  local -a words
  AS_ROVO_ID= AS_ROVO_REASON=
  [[ -n $AS_CONF ]] || as_conf_load
  [[ $AS_TICKET_SOURCE == rovo-mcp ]] || { AS_ROVO_REASON="ticket_source is not rovo-mcp"; return 1; }
  [[ -n $AS_ROVO_APPROVAL ]] || { AS_ROVO_REASON="rovo_mcp_approval is not set"; return 1; }
  [[ -f $AS_ROVO_APPROVAL && -r $AS_ROVO_APPROVAL ]] ||
    { AS_ROVO_REASON="approval record is missing or unreadable"; return 1; }
  fm=$(as_approval_fm "$AS_ROVO_APPROVAL") ||
    { AS_ROVO_REASON="approval record front matter is malformed or repeats a field"; return 1; }
  while IFS=$'\t' read -r k v; do
    case $k in
      id) id=$v ;; class) cls=$v ;; kind) kind=$v ;; status) st=$v ;;
      approved_by) by=$v ;; approved_date) ad=$v ;;
    esac
  done <<<"$fm"
  [[ $id =~ $AS_RE_DECISION_ID && $cls == A && $kind == decision ]] ||
    { AS_ROVO_REASON="approval record is not a class A decision"; return 1; }
  [[ $st == verified ]] || { AS_ROVO_REASON="approval record status is not verified"; return 1; }
  [[ $by =~ $AS_RE_APPROVER ]] || { AS_ROVO_REASON="approval record has no approved_by"; return 1; }
  # approved_by heuristics for an unfinished template (a human still sets status: verified): split on
  # anything but letters, reject a placeholder word, a spelled-out placeholder phrase, or a placeholder
  # formed by any contiguous run of 1-2 letter words (T.B.D., To Do, N / A, n/a, also inside a name).
  lc=${by,,}
  read -r -a words <<<"${lc//[^a-z]/ }"
  [[ " ${words[*]} " =~ $phrase ]] && { AS_ROVO_REASON="approval record has no approved_by"; return 1; }
  for ((i = 0; i < ${#words[@]}; i++)); do
    run=${words[i]}
    if [[ $run =~ ^($ph)$ ]]; then AS_ROVO_REASON="approval record has no approved_by"; return 1; fi
    for ((j = i + 1; j < ${#words[@]} && ${#words[i]} <= 2 && ${#words[j]} <= 2; j++)); do
      run+=${words[j]}
      if [[ $run =~ ^($ph|na)$ ]]; then AS_ROVO_REASON="approval record has no approved_by"; return 1; fi
    done
  done
  [[ $ad =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ && $(date -d "$ad" +%F 2>/dev/null) == "$ad" && ! $ad > $(date +%F) ]] ||
    { AS_ROVO_REASON="approval record approved_date is missing, invalid or in the future"; return 1; }
  [[ $AS_JIRA_SITE =~ $AS_RE_JIRA_SITE ]] ||
    { AS_ROVO_REASON="jira_site is not set or is not a <site>.atlassian.net host name"; return 1; }
  AS_ROVO_ID=$id
  return 0
}

# Ticket key check (data-model.md › Ticket key: ^<PROJECT>-[1-9][0-9]*$).
# Returns 0 if valid, 1 if malformed, 2 if the project is not in ticket_project_keys.
# Loads the configuration first if as_conf_load has not run.
as_key_valid() {
  local key=${1-} project p
  [[ -n $AS_CONF ]] || as_conf_load
  [[ $key =~ $AS_RE_KEY ]] || return 1
  project=${BASH_REMATCH[1]}
  for p in "${AS_PROJECT_KEYS[@]}"; do [[ $p == "$project" ]] && return 0; done
  return 2
}
