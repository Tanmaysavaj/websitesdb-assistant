#!/usr/bin/env bash
# ticket.sh — read-only ticket record checks (key, check and source subcommands).
#
# Usage:
#   tools/assistant/ticket.sh key <KEY>        - validate key grammar and project
#   tools/assistant/ticket.sh check <KEY>      - validate ticket record completeness
#   tools/assistant/ticket.sh source           - report the usable ticket source (manual or approved rovo-mcp)
#
# Spec: FR-006 to FR-012, FR-042
# Contract: contracts/ticket-record.md
# Writes nothing. Exit codes: 0 (usable), 3 (key refused), 4 (ticket missing),
# 5 (key mismatch), 64 (usage error).

set -u -f
. "$(cd "$(dirname "$0")/../knowledge" && pwd)/lib.sh"
. "$(cd "$(dirname "$0")" && pwd)/common.sh"

cmd_key() {
  [[ $# -eq 1 ]] || kt_die "usage: ticket.sh key <KEY>"
  local key=$1
  as_conf_load
  as_key_valid "$key" || case $? in
    1) printf 'KEY-REFUSED\n'; exit 3 ;;
    2) printf 'KEY-REFUSED\n'; exit 3 ;;
  esac
  printf 'KEY-VALID\n'
  exit 0
}

cmd_check() {
  [[ $# -eq 1 ]] || kt_die "usage: ticket.sh check <KEY>"
  local key=$1
  as_conf_load
  as_key_valid "$key" || case $? in
    1) printf 'KEY-REFUSED\n'; exit 3 ;;
    2) printf 'KEY-REFUSED\n'; exit 3 ;;
  esac

  local ticket_path="${AS_TICKETS_DIR}/${key}/ticket.md"
  [[ -f $ticket_path && -r $ticket_path ]] || {
    printf 'TICKET-MISSING\n'
    printf 'required fields: key summary type status priority source retrieved_at workflow_mode Description Acceptance criteria\n'
    printf 'ticket_path: %s\n' "$ticket_path"
    local windows_path
    if [[ -n ${WSL_DISTRO_NAME:-} && $ticket_path == /* ]] && command -v wslpath >/dev/null 2>&1 \
      && windows_path=$(wslpath -w "$ticket_path" 2>/dev/null) && [[ -n $windows_path ]]; then
      printf 'ticket_path_windows: %s\n' "$windows_path"
    fi
    exit 4
  }

  local header_key header_summary header_type header_status header_priority header_source header_retrieved_at header_workflow_mode
  local has_description has_acceptance_criteria line in_header in_description in_acceptance
  local incomplete_fields=() blocking_flags=()

  header_key= header_summary= header_type= header_status= header_priority= header_source= header_retrieved_at= header_workflow_mode=
  has_description=0 has_acceptance_criteria=0 in_header=1 in_description=0 in_acceptance=0

  while IFS= read -r line; do
    line=${line%$'\r'}
    if [[ $line =~ ^##[[:space:]] ]]; then
      in_header=0
      in_description=0
      in_acceptance=0
      if [[ $line == '## Description' ]]; then
        in_description=1
      elif [[ $line == '## Acceptance criteria' ]]; then
        in_acceptance=1
      fi
      continue
    fi

    if [[ $in_header -eq 1 ]] && [[ $line =~ ^([a-z_]+):[[:space:]]*(.*) ]]; then
      local k="${BASH_REMATCH[1]}" v="${BASH_REMATCH[2]}"
      v=$(kt_trim "$v")
      case "$k" in
        key) header_key="$v" ;;
        summary) header_summary="$v" ;;
        type) header_type="$v" ;;
        status) header_status="$v" ;;
        priority) header_priority="$v" ;;
        source) header_source="$v" ;;
        retrieved_at) header_retrieved_at="$v" ;;
        workflow_mode) header_workflow_mode="$v" ;;
      esac
    fi

    if [[ $in_description -eq 1 || $in_acceptance -eq 1 ]]; then
      if [[ -n $(kt_trim "$line") ]]; then
        [[ $in_description -eq 1 ]] && has_description=1
        [[ $in_acceptance -eq 1 ]] && has_acceptance_criteria=1
      fi
    fi
  done < "$ticket_path"

  [[ $header_key == "$key" ]] || { printf 'KEY-MISMATCH\n'; exit 5; }

  [[ -n $header_summary ]] || incomplete_fields+=(summary)
  [[ -n $header_type ]] || incomplete_fields+=(type)
  [[ -n $header_status ]] || incomplete_fields+=(status)
  [[ -n $header_priority ]] || incomplete_fields+=(priority)
  [[ -n $header_retrieved_at ]] || incomplete_fields+=(retrieved_at)
  [[ -n $header_workflow_mode ]] || incomplete_fields+=(workflow_mode)
  [[ $has_description -eq 1 ]] || incomplete_fields+=(Description)
  [[ $has_acceptance_criteria -eq 1 ]] || incomplete_fields+=(Acceptance\ criteria)

  if [[ -n $header_workflow_mode ]] && [[ ! $header_workflow_mode =~ ^(live|replay)$ ]]; then
    incomplete_fields+=(workflow_mode)
  fi

  case $header_source in
    manual) ;;
    rovo-mcp)
      if ! as_rovo_approved; then
        printf 'SOURCE-UNAPPROVED: falling back to manual\n'
        header_source=manual
      fi
      ;;
    *) incomplete_fields+=(source) ;;
  esac

  [[ $has_acceptance_criteria -eq 0 ]] && blocking_flags+=(blocking-at-G1)

  if [[ ${#incomplete_fields[@]} -gt 0 ]]; then
    local fields_str=$(printf '%s ' "${incomplete_fields[@]}")
    printf 'completeness: incomplete: %s\n' "${fields_str% }"
  else
    printf 'completeness: complete\n'
  fi

  for flag in "${blocking_flags[@]}"; do printf '%s\n' "$flag"; done
  printf 'workflow_mode: %s\n' "$header_workflow_mode"
  exit 0
}

# Which intake the Analyst may use. Manual intake is always available; rovo-mcp only with a
# verified class A decision (FR-010 to FR-012). Prints no ticket data. Exits 0 for any loadable
# configuration, including every fallback; an invalid configuration exits 64, as for key and check.
cmd_source() {
  [[ $# -eq 0 ]] || kt_die "usage: ticket.sh source"
  as_conf_load
  if [[ $AS_TICKET_SOURCE == manual ]]; then
    printf 'ticket_source: manual\n'
  elif as_rovo_approved; then
    printf 'ticket_source: rovo-mcp\n'
    printf 'rovo-mcp: approved (%s)\n' "$AS_ROVO_ID"
    printf 'jira_site: %s\n' "$AS_JIRA_SITE"
  else
    printf 'SOURCE-UNAPPROVED: falling back to manual\n'
    printf 'reason: %s\n' "$AS_ROVO_REASON"
    printf 'ticket_source: manual\n'
  fi
  exit 0
}

subcmd=${1-}
case "$subcmd" in
  key) shift; cmd_key "$@" ;;
  check) shift; cmd_check "$@" ;;
  source) shift; cmd_source "$@" ;;
  -h|--help) sed -n '2,7p' "$0"; exit 0 ;;
  "") echo "usage: ticket.sh key KEY, ticket.sh check KEY or ticket.sh source" >&2; exit 64 ;;
  *) kt_die "unknown subcommand: $subcmd" ;;
esac
