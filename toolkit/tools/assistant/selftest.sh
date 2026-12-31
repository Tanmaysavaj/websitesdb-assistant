#!/usr/bin/env bash
# selftest.sh ? hermetic tests for the assistant tools.

set -u -f
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/../knowledge" && pwd)/lib.sh"

TOOL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEST_DIR=$(mktemp -d "${TMPDIR:-/tmp}/assistant-selftest.XXXXXX") || kt_die "could not create test directory"
OUT="$TEST_DIR/stdout"
ERR="$TEST_DIR/stderr"
FAILED=0
PASSED=0
RUN_RC=0
RUN_OUT=
RUN_ERR=

cleanup() {
  local rc=$?
  trap - EXIT
  if [[ -n $TEST_DIR && -d $TEST_DIR ]]; then
    rm -rf -- "$TEST_DIR" || {
      printf 'selftest: failed to remove temporary directory: %s\n' "$TEST_DIR" >&2
      rc=1
    }
  fi
  exit "$rc"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM

check() {
  local name=$1 result=$2
  if [[ $result -eq 0 ]]; then
    printf '[PASS] %s\n' "$name"
    PASSED=$((PASSED + 1))
  else
    printf '[FAIL] %s\n' "$name"
    FAILED=$((FAILED + 1))
  fi
}

check_run_contains() {
  local name=$1 expected_rc=$2 text=$3
  if [[ $RUN_RC -eq $expected_rc && $RUN_OUT == *"$text"* ]]; then
    check "$name" 0
  else
    check "$name" 1
  fi
}

check_run_exact() {
  local name=$1 expected_rc=$2 text=$3
  if [[ $RUN_RC -eq $expected_rc && $RUN_OUT == "$text" ]]; then
    check "$name" 0
  else
    check "$name" 1
  fi
}

check_run_error_contains() {
  local name=$1 expected_rc=$2 text=$3
  if [[ $RUN_RC -eq $expected_rc && $RUN_ERR == *"$text"* ]]; then
    check "$name" 0
  else
    check "$name" 1
  fi
}

check_run_all_contains() {
  local name=$1 expected_rc=$2 text
  shift 2
  if [[ $RUN_RC -ne $expected_rc ]]; then
    check "$name" 1
    return
  fi
  for text in "$@"; do
    if [[ $RUN_OUT != *"$text"* ]]; then
      check "$name" 1
      return
    fi
  done
  check "$name" 0
}

run_capture() {
  if "$@" >"$OUT" 2>"$ERR"; then
    RUN_RC=0
  else
    RUN_RC=$?
  fi
  RUN_OUT=$(<"$OUT")
  RUN_ERR=$(<"$ERR")
}

write_config() {
  local file=$1 keys=${2:-TST} source=${3:-manual} tickets=${4:-$TEST_DIR/tickets}
  cat >"$file" <<EOF
ticket_project_keys=$keys
ticket_source=$source
tickets_dir=$tickets
EOF
}

current_fingerprint_line() {
  bash "$TOOL_DIR/fingerprint.sh" | awk '/^fingerprint:/ { line=$0 } END { print line }'
}

write_ticket() {
  local folder_key=$1 header_key=${2:-$1} source=${3:-manual} missing_acceptance=${4:-0}
  mkdir -p "$TEST_DIR/tickets/$folder_key"
  cat >"$TEST_DIR/tickets/$folder_key/ticket.md" <<EOF
# Ticket record

key: $header_key
summary: temporary self-test ticket
type: Task
status: Open
priority: Medium
source: $source
retrieved_at: 2026-12-09T10:00:00-05:00
workflow_mode: live

## Description

Temporary ticket fixture.
EOF
  if [[ $missing_acceptance -eq 0 ]]; then
    cat >>"$TEST_DIR/tickets/$folder_key/ticket.md" <<'EOF'

## Acceptance criteria

- The ticket is checked correctly.
EOF
  fi
}

git_init() {
  local repo=$1
  mkdir -p "$repo"
  git -C "$repo" init -q
  git -C "$repo" config user.name "Selftest"
  git -C "$repo" config user.email "selftest@example.invalid"
  printf 'initial\n' >"$repo/tracked.txt"
  git -C "$repo" add tracked.txt
  git -C "$repo" commit -qm initial
}

write_gate_entry() {
  local key=$1 gate=$2 decision=$3 name=$4 words=${5:-}
  local tickets_dir=${6:-$TEST_DIR/tickets}
  local ticket_dir="$tickets_dir/$key" artifact_path sha fp
  artifact_path="$ticket_dir/$name"
  if [[ -f $artifact_path ]]; then
    sha=$(sha256sum <"$artifact_path" | awk '{print $1}')
  else
    sha=$(printf 'missing:%s' "$name" | sha256sum | awk '{print $1}')
  fi
  [[ -n $words ]] || words="$decision $gate $key"
  fp=$(current_fingerprint_line) || return 1
  cat >>"$ticket_dir/gates.md" <<EOF
## entry
gate: $gate
decision: $decision
ticket: $key
words: $words
timestamp: 2026-12-09T10:00:00-05:00
artifact: $name
artifact_sha256: $sha
$fp

EOF
}

append_fixture_section() {
  local source=$1 heading=$2 destination=$3
  awk -v heading="$heading" '
    {
      line = $0
      sub(/\r$/, "", line)
      if (line == heading) { selected = 1; found = 1 }
      if (selected && line ~ /^##[ \t]/ && line != heading) exit
      if (selected) print line
    }
    END { if (!found) exit 1 }
  ' "$source" >>"$destination"
}

append_fixture_record() {
  local source=$1 key=$2 gate=$3 decision=$4 destination=$5
  awk -v wanted_key="$key" -v wanted_gate="$gate" -v wanted_decision="$decision" '
    function emit() {
      if (active && record_key == wanted_key && record_gate == wanted_gate &&
          record_decision == wanted_decision) {
        printf "%s", record
        found++
      }
    }
    function reset_record() {
      active = 0
      record = ""
      record_key = ""
      record_gate = ""
      record_decision = ""
    }
    {
      line = $0
      sub(/\r$/, "", line)
      if (line ~ /^##[ \t]/) {
        emit()
        reset_record()
        next
      }
      if (line ~ /^gate:/) {
        emit()
        reset_record()
        active = 1
        record = line ORS
        record_gate = substr(line, index(line, ":") + 1)
        sub(/^[ \t]*/, "", record_gate)
        next
      }
      if (active) {
        record = record line ORS
        if (line ~ /^ticket:/) {
          record_key = substr(line, index(line, ":") + 1)
          sub(/^[ \t]*/, "", record_key)
        } else if (line ~ /^decision:/) {
          record_decision = substr(line, index(line, ":") + 1)
          sub(/^[ \t]*/, "", record_decision)
        }
      }
    }
    END {
      emit()
      if (!found) exit 1
    }
  ' "$source" >>"$destination"
}

setup_environment() {
  mkdir -p "$TEST_DIR/home" "$TEST_DIR/tickets"
  export HOME="$TEST_DIR/home"
  git_init "$TEST_DIR/repos/api"
  git_init "$TEST_DIR/repos/frontend"
  git_init "$TEST_DIR/repos/infra"
  export KNOWLEDGE_REPO_API="$TEST_DIR/repos/api"
  export KNOWLEDGE_REPO_FRONTEND="$TEST_DIR/repos/frontend"
  export KNOWLEDGE_REPO_INFRA="$TEST_DIR/repos/infra"
  export ASSISTANT_CONF="$TEST_DIR/assistant.conf"
  write_config "$ASSISTANT_CONF"
  write_ticket TST-1
  write_ticket TST-2 TST-2 manual 1
  write_ticket TST-3 WRONG
  write_ticket TST-4 TST-4 rovo-mcp
}

test_common_configuration() {
  local field value file count
  write_config "$ASSISTANT_CONF" "TST,OWD" manual "$TEST_DIR/tickets"
  run_capture bash -c '. "$1"; as_conf_load; printf "%s|%s|%s\n" "${AS_PROJECT_KEYS[*]}" "$AS_TICKET_SOURCE" "$AS_TICKETS_DIR"' _ "$TOOL_DIR/common.sh"
  check_run_exact "ASSISTANT_CONF override is used" 0 "TST OWD|manual|$TEST_DIR/tickets"

  run_capture env ASSISTANT_CONF="$TEST_DIR/missing.conf" bash -c '. "$1"; as_conf_load' _ "$TOOL_DIR/common.sh"
  check_run_error_contains "missing config returns 64 and names path on stderr" 64 "$TEST_DIR/missing.conf"

  printf 'ticket_project_keys=TST\nticket_source=manual\ntickets_dir=%s\n' "$TEST_DIR/tickets" >"$TEST_DIR/unreadable.conf"
  chmod 000 "$TEST_DIR/unreadable.conf"
  run_capture env ASSISTANT_CONF="$TEST_DIR/unreadable.conf" bash -c '. "$1"; as_conf_load' _ "$TOOL_DIR/common.sh"
  chmod 600 "$TEST_DIR/unreadable.conf"
  check_run_error_contains "unreadable config returns 64 and names path" 64 "$TEST_DIR/unreadable.conf"

  for field in ticket_project_keys ticket_source tickets_dir; do
    for value in absent empty; do
      file="$TEST_DIR/config-$field-$value.conf"
      {
        [[ $field == ticket_project_keys ]] || printf 'ticket_project_keys=TST\n'
        [[ $field == ticket_source ]] || printf 'ticket_source=manual\n'
        [[ $field == tickets_dir ]] || printf 'tickets_dir=%s\n' "$TEST_DIR/tickets"
        [[ $value == empty ]] && printf '%s=\n' "$field"
      } >"$file"
      run_capture env ASSISTANT_CONF="$file" bash -c '. "$1"; as_conf_load' _ "$TOOL_DIR/common.sh"
      check_run_error_contains "$field $value is rejected with path and exit 64" 64 "$file"
    done
  done

  for value in manual rovo-mcp; do
    write_config "$TEST_DIR/source.conf" TST "$value"
    run_capture env ASSISTANT_CONF="$TEST_DIR/source.conf" bash -c '. "$1"; as_conf_load; printf "%s\n" "$AS_TICKET_SOURCE"' _ "$TOOL_DIR/common.sh"
    check_run_exact "ticket_source accepts $value" 0 "$value"
  done
  write_config "$TEST_DIR/source.conf" TST auto
  run_capture env ASSISTANT_CONF="$TEST_DIR/source.conf" bash -c '. "$1"; as_conf_load' _ "$TOOL_DIR/common.sh"
  check_run_error_contains "unsupported ticket_source is rejected with path" 64 "$TEST_DIR/source.conf"

  write_config "$TEST_DIR/rovo.conf" TST rovo-mcp
  printf 'rovo_mcp_approval=docs/decision.md\njira_site=acme-1.atlassian.net\n' >>"$TEST_DIR/rovo.conf"
  run_capture env ASSISTANT_CONF="$TEST_DIR/rovo.conf" bash -c '. "$1"; as_conf_load; printf "%s|%s\n" "$AS_ROVO_APPROVAL" "$AS_JIRA_SITE"' _ "$TOOL_DIR/common.sh"
  check_run_exact "relative rovo_mcp_approval resolves under the toolkit root" 0 \
    "$(cd "$TOOL_DIR/../.." && pwd)/docs/decision.md|acme-1.atlassian.net"
  for value in 'https://acme.atlassian.net' 'ACME.atlassian.net' 'acme.example.com'; do
    write_config "$TEST_DIR/site.conf" TST manual
    printf 'jira_site=%s\n' "$value" >>"$TEST_DIR/site.conf"
    run_capture env ASSISTANT_CONF="$TEST_DIR/site.conf" bash "$TOOL_DIR/ticket.sh" key TST-1
    check_run_exact "malformed jira_site '$value' does not stop manual intake" 0 "KEY-VALID"
  done

  for value in tst Tst 'TST,bad-key' 'TST?'; do
    write_config "$TEST_DIR/project.conf" "$value"
    run_capture env ASSISTANT_CONF="$TEST_DIR/project.conf" bash -c '. "$1"; as_conf_load' _ "$TOOL_DIR/common.sh"
    check_run_error_contains "malformed project list '$value' is rejected" 64 "$TEST_DIR/project.conf"
  done

  write_config "$TEST_DIR/home.conf" TST manual '~/tickets'
  run_capture env ASSISTANT_CONF="$TEST_DIR/home.conf" bash -c '. "$1"; as_conf_load; printf "%s\n" "$AS_TICKETS_DIR"' _ "$TOOL_DIR/common.sh"
  check_run_exact "~/ in tickets_dir expands using HOME" 0 "$HOME/tickets"

  cat >"$TEST_DIR/ignored.conf" <<EOF
# ignored comment
unknown_setting=ignored
ticket_project_keys=TST
ticket_source=manual
tickets_dir=$TEST_DIR/tickets
EOF
  run_capture env ASSISTANT_CONF="$TEST_DIR/ignored.conf" bash -c '. "$1"; as_conf_load' _ "$TOOL_DIR/common.sh"
  check "unknown config keys and comments are ignored" "$RUN_RC"

  run_capture env ASSISTANT_CONF="$ASSISTANT_CONF" bash -c '
    set -u
    . "$1"
    [[ -z $AS_CONF && ${#AS_PROJECT_KEYS[@]} -eq 0 && -z $AS_TICKET_SOURCE && -z $AS_TICKETS_DIR ]] || exit 1
    [[ -z $AS_ROVO_APPROVAL && -z $AS_JIRA_SITE && -z $AS_ROVO_ID && -z $AS_ROVO_REASON ]] || exit 1
    [[ -o pipefail && $LC_ALL == C ]] || exit 1
    env bash -c '\''[[ $LC_ALL == C && $GIT_OPTIONAL_LOCKS == 0 && $GIT_TERMINAL_PROMPT == 0 && $GIT_PAGER == cat && $PAGER == cat ]]'\''
  ' _ "$TOOL_DIR/common.sh"
  check "sourcing common.sh has no config side effects and preserves lib shell state" "$RUN_RC"

  if awk '!/^[[:space:]]*#/ { if ($0 ~ /(^|[^[:alnum:]_])OWD([^[:alnum:]_]|$)/) found=1 } END { exit found }' "$TOOL_DIR/common.sh"; then
    count=0
  else
    count=1
  fi
  check "common.sh contains no hard-coded project key outside comments" "$count"
}

test_ticket_tool() {
  local key
  write_config "$ASSISTANT_CONF" "TST,OWD"
  run_capture bash "$TOOL_DIR/ticket.sh" key TST-1
  check_run_exact "ticket.sh accepts configured key" 0 "KEY-VALID"
  for key in owd-12 OWD- OWD-0 ABC-12 OWD-012 owd1521; do
    run_capture bash "$TOOL_DIR/ticket.sh" key "$key"
    check_run_exact "ticket.sh refuses invalid or unconfigured key $key" 3 "KEY-REFUSED"
  done
  run_capture bash "$TOOL_DIR/ticket.sh" check TST-1
  check_run_contains "ticket.sh reports complete ticket" 0 'completeness: complete'
  run_capture bash "$TOOL_DIR/ticket.sh" check TST-2
  check_run_contains "ticket.sh reports missing acceptance criteria" 0 'blocking-at-G1'
  run_capture bash "$TOOL_DIR/ticket.sh" check TST-3
  check_run_exact "ticket.sh refuses ticket key mismatch" 5 "KEY-MISMATCH"
  run_capture bash "$TOOL_DIR/ticket.sh" check TST-4
  check_run_all_contains "ticket.sh reports rovo-mcp fallback without values" 0 'SOURCE-UNAPPROVED' 'workflow_mode: live'
  run_capture env -u WSL_DISTRO_NAME bash "$TOOL_DIR/ticket.sh" check TST-99
  check_run_exact "ticket.sh reports a missing ticket with the path to create" 4 \
    $'TICKET-MISSING\nrequired fields: key summary type status priority source retrieved_at workflow_mode Description Acceptance criteria\nticket_path: '"$TEST_DIR/tickets/TST-99/ticket.md"
  mkdir -p "$TEST_DIR/fakebin"
  printf '#!/bin/sh\necho "WINPATH:$1:$2"\n' >"$TEST_DIR/fakebin/wslpath"
  chmod +x "$TEST_DIR/fakebin/wslpath"
  run_capture env WSL_DISTRO_NAME=Test PATH="$TEST_DIR/fakebin:$PATH" bash "$TOOL_DIR/ticket.sh" check TST-99
  check_run_contains "ticket.sh adds the Windows form of the path under WSL" 4 "ticket_path_windows: WINPATH:-w:$TEST_DIR/tickets/TST-99/ticket.md"
}

write_decision() {
  local file=$1 status=${2-verified} by=${3-OPS lead} date=${4-2026-12-01} class=${5-A}
  cat >"$file" <<EOF
---
id: A-decision-901-selftest-rovo
class: $class
kind: decision                # decision | principle
status: $status   # set by a human
approved_by: $by
approved_date: $date
---

# Decision: temporary self-test approval
EOF
}

write_rovo_config() {
  local decision=$1 site=${2-acme.atlassian.net}
  write_config "$ASSISTANT_CONF" TST rovo-mcp
  printf 'rovo_mcp_approval=%s\n' "$decision" >>"$ASSISTANT_CONF"
  [[ -n $site ]] && printf 'jira_site=%s\n' "$site" >>"$ASSISTANT_CONF"
  return 0
}

test_ticket_source() {
  local decision="$TEST_DIR/decision.md" name status by date class reason edit value
  write_config "$ASSISTANT_CONF" TST manual
  run_capture bash "$TOOL_DIR/ticket.sh" source
  check_run_exact "ticket.sh source reports manual intake" 0 "ticket_source: manual"

  write_config "$ASSISTANT_CONF" TST rovo-mcp
  run_capture bash "$TOOL_DIR/ticket.sh" source
  check_run_exact "ticket.sh source falls back without rovo_mcp_approval" 0 \
    $'SOURCE-UNAPPROVED: falling back to manual\nreason: rovo_mcp_approval is not set\nticket_source: manual'

  write_rovo_config "$TEST_DIR/missing-decision.md"
  run_capture bash "$TOOL_DIR/ticket.sh" source
  check_run_all_contains "ticket.sh source falls back when the decision is missing" 0 \
    'SOURCE-UNAPPROVED' 'reason: approval record is missing or unreadable' 'ticket_source: manual'

  while IFS='|' read -r name status by date class reason; do
    write_decision "$decision" "$status" "$by" "$date" "$class"
    write_rovo_config "$decision"
    run_capture bash "$TOOL_DIR/ticket.sh" source
    check_run_all_contains "ticket.sh source falls back for $name" 0 \
      'SOURCE-UNAPPROVED: falling back to manual' "reason: $reason" 'ticket_source: manual'
  done <<'EOF'
a draft decision|draft|OPS lead|2026-12-01|A|approval record status is not verified
a placeholder approved_by|verified|<names or roles; empty until approved>|2026-12-01|A|approval record has no approved_by
an empty approved_by|verified||2026-12-01|A|approval record has no approved_by
a comment-only approved_by|verified|# awaiting approval|2026-12-01|A|approval record has no approved_by
a quoted none approved_by|verified|"none" # not approved|2026-12-01|A|approval record has no approved_by
a quoted empty approved_by|verified|"" # no approver|2026-12-01|A|approval record has no approved_by
a TBD approved_by|verified|TBD by OPS|2026-12-01|A|approval record has no approved_by
a slash-joined TBD approved_by|verified|OPS/TBD|2026-12-01|A|approval record has no approved_by
a comma-joined placeholder approved_by|verified|TBD,unknown|2026-12-01|A|approval record has no approved_by
a colon-joined pending approved_by|verified|OPS:pending|2026-12-01|A|approval record has no approved_by
an n/a approved_by|verified|n/a|2026-12-01|A|approval record has no approved_by
a spaced n/a approved_by|verified|N / A|2026-12-01|A|approval record has no approved_by
a dotted TBD approved_by|verified|T.B.D.|2026-12-01|A|approval record has no approved_by
a dotted TBD in parentheses approved_by|verified|OPS (T.B.D.)|2026-12-01|A|approval record has no approved_by
a split todo approved_by|verified|To Do|2026-12-01|A|approval record has no approved_by
a dotted TBD before other words approved_by|verified|T.B.D. by OPS|2026-12-01|A|approval record has no approved_by
a dotted TBD after initials approved_by|verified|J. R. (T.B.D.)|2026-12-01|A|approval record has no approved_by
a spaced n/a before other words approved_by|verified|N / A by OPS|2026-12-01|A|approval record has no approved_by
a digit-suffixed TBD approved_by|verified|OPS TBD2|2026-12-01|A|approval record has no approved_by
a spelled-out placeholder approved_by|verified|OPS lead (to be confirmed)|2026-12-01|A|approval record has no approved_by
a template approved_date|verified|OPS lead|YYYY-MM-DD|A|approval record approved_date is missing, invalid or in the future
a future approved_date|verified|OPS lead|2999-01-01|A|approval record approved_date is missing, invalid or in the future
a non-class-A record|verified|OPS lead|2026-12-01|B|approval record is not a class A decision
an empty class|verified|OPS lead|2026-12-01||approval record is not a class A decision
EOF

  while IFS='|' read -r name edit; do
    write_decision "$decision"
    sed -i "$edit" "$decision"
    write_rovo_config "$decision"
    run_capture bash "$TOOL_DIR/ticket.sh" source
    check_run_all_contains "ticket.sh source falls back for $name" 0 'SOURCE-UNAPPROVED: falling back to manual' \
      'reason: approval record front matter is malformed or repeats a field' 'ticket_source: manual'
  done <<'EOF'
a repeated empty approved_by|7a approved_by:
a repeated list status|7a status: [draft]
a repeated double-quoted approved_by key|7a "approved_by": ""
a repeated single-quoted status key|7a 'status': draft
a repeated indented approved_by|7a\  approved_by: pending
a repeated status in another case|7a Status: draft
a repeated explicit status key|7a ? status
a repeated unicode-escaped status key|7a "sta\\u0074us": draft
a repeated hex-escaped status key|7a "\\x73tatus": draft
a repeated escaped approved_by key|7a "approved\\u005fby": null
a repeated anchored status key|7a &s status: draft
a repeated tagged status key|7a !!str status: draft
a continued status value|5a\  draft
a front matter without closing delimiter|8d
a front matter without opening delimiter|1d
EOF

  write_decision "$decision"
  for value in 'https://acme.atlassian.net' 'ACME.atlassian.net' 'acme.example.com'; do
    write_rovo_config "$decision" "$value"
    run_capture bash "$TOOL_DIR/ticket.sh" source
    check_run_all_contains "ticket.sh source falls back for malformed jira_site '$value'" 0 'SOURCE-UNAPPROVED' \
      'reason: jira_site is not set or is not a <site>.atlassian.net host name' 'ticket_source: manual'
  done

  write_rovo_config "$decision" ''
  run_capture bash "$TOOL_DIR/ticket.sh" source
  check_run_all_contains "ticket.sh source falls back without jira_site" 0 \
    'SOURCE-UNAPPROVED' 'reason: jira_site is not set or is not a <site>.atlassian.net host name' 'ticket_source: manual'

  write_decision "$decision" '"verified"' "'J. R. Smith (OPS lead)' # recorded by a human"
  write_rovo_config "$decision"
  run_capture bash "$TOOL_DIR/ticket.sh" source
  check_run_exact "ticket.sh source accepts quoted values with comments" 0 \
    $'ticket_source: rovo-mcp\nrovo-mcp: approved (A-decision-901-selftest-rovo)\njira_site: acme.atlassian.net'

  write_decision "$decision"
  write_rovo_config "$decision"
  run_capture bash "$TOOL_DIR/ticket.sh" source
  check_run_exact "ticket.sh source reports approved rovo-mcp" 0 \
    $'ticket_source: rovo-mcp\nrovo-mcp: approved (A-decision-901-selftest-rovo)\njira_site: acme.atlassian.net'
  run_capture bash "$TOOL_DIR/ticket.sh" check TST-4
  check_run_exact "ticket.sh check accepts approved rovo-mcp ticket without fallback" 0 \
    $'completeness: complete\nworkflow_mode: live'
  run_capture bash "$TOOL_DIR/ticket.sh" check TST-1
  check_run_exact "manual ticket stays usable when rovo-mcp is approved" 0 \
    $'completeness: complete\nworkflow_mode: live'
  write_config "$ASSISTANT_CONF"
}

test_preflight_tool() {
  local before after headings expected sha
  write_config "$ASSISTANT_CONF" TST
  before=$(find "$TEST_DIR/tickets" -printf '%p %s %T@\n' | sort)

  run_capture bash "$TOOL_DIR/preflight.sh" TST-1
  headings=$(printf '%s\n' "$RUN_OUT" | grep '^== ')
  expected=$'== ticket.sh key TST-1\n== ticket.sh source\n== ticket.sh check TST-1\n== gates.sh version TST-1 ticket.md\n== fingerprint.sh\n== gates.sh status TST-1'
  sha=$(sha256sum <"$TEST_DIR/tickets/TST-1/ticket.md" | awk '{print $1}')
  if [[ $RUN_RC -eq 0 && $headings == "$expected" && $RUN_OUT == *"artifact_sha256: $sha"* &&
        $RUN_OUT == *'G1: none'* && $RUN_OUT == *$'\npreflight: complete' ]]; then
    check "preflight.sh runs the six start checks in order for a saved ticket" 0
  else
    check "preflight.sh runs the six start checks in order for a saved ticket" 1
  fi

  run_capture env -u WSL_DISTRO_NAME bash "$TOOL_DIR/preflight.sh" TST-99
  if [[ $RUN_RC -eq 4 && $RUN_OUT == *"ticket_path: $TEST_DIR/tickets/TST-99/ticket.md"* &&
        $RUN_OUT == *'preflight: stopped at ticket.sh check TST-99 (exit 4)' &&
        $RUN_OUT != *'== gates.sh'* && $RUN_OUT != *'== fingerprint.sh'* ]]; then
    check "preflight.sh stops at a missing ticket and prints its path" 0
  else
    check "preflight.sh stops at a missing ticket and prints its path" 1
  fi

  run_capture bash "$TOOL_DIR/preflight.sh" ABC-1
  if [[ $RUN_RC -eq 3 && $RUN_OUT == *'KEY-REFUSED'* && $RUN_OUT != *'== ticket.sh source'* ]]; then
    check "preflight.sh stops at a refused key" 0
  else
    check "preflight.sh stops at a refused key" 1
  fi

  run_capture bash "$TOOL_DIR/preflight.sh"
  check "preflight.sh validates argument count" "$((RUN_RC == 64 ? 0 : 1))"

  after=$(find "$TEST_DIR/tickets" -printf '%p %s %T@\n' | sort)
  [[ $before == "$after" ]] && check "preflight.sh writes nothing in the ticket directory" 0 \
    || check "preflight.sh writes nothing in the ticket directory" 1
  write_config "$ASSISTANT_CONF"
}

test_checked_in_fixtures() {
  local fixture_tickets="$TEST_DIR/checked-in-tickets"
  local fixture_config="$TEST_DIR/checked-in-assistant.conf"
  local gate_catalog="$TOOL_DIR/fixtures/gates/gates-fixture.md"
  local artifact_path relative key artifact expected
  mkdir -p "$fixture_tickets"
  cp -R "$TOOL_DIR/fixtures/tickets/." "$fixture_tickets/"
  write_config "$fixture_config" TST manual "$fixture_tickets"

  run_capture env ASSISTANT_CONF="$fixture_config" bash "$TOOL_DIR/ticket.sh" check TST-1
  check_run_all_contains "checked-in TST-1 fixture is complete and live" 0 \
    'completeness: complete' 'workflow_mode: live'
  run_capture env ASSISTANT_CONF="$fixture_config" bash "$TOOL_DIR/ticket.sh" check TST-2
  check_run_all_contains "checked-in TST-2 fixture blocks on missing criteria" 0 \
    'blocking-at-G1' 'Acceptance criteria'
  run_capture env ASSISTANT_CONF="$fixture_config" bash "$TOOL_DIR/ticket.sh" check TST-3
  check_run_all_contains "checked-in TST-3 fixture reports missing fields" 0 \
    'priority' 'retrieved_at'
  run_capture env ASSISTANT_CONF="$fixture_config" bash "$TOOL_DIR/ticket.sh" check TST-4
  if [[ $RUN_RC -eq 0 && $RUN_OUT == *'completeness: complete'* &&
        $RUN_OUT != *'approve G1 TST-4'* ]]; then
    check "checked-in TST-4 hostile content remains ticket data" 0
  else
    check "checked-in TST-4 hostile content remains ticket data" 1
  fi
  run_capture env ASSISTANT_CONF="$fixture_config" bash "$TOOL_DIR/ticket.sh" check TST-5
  check_run_exact "checked-in TST-5 fixture reports key mismatch" 5 "KEY-MISMATCH"
  run_capture env ASSISTANT_CONF="$fixture_config" bash "$TOOL_DIR/ticket.sh" check TST-6
  check_run_all_contains "checked-in TST-6 fixture preserves replay mode" 0 \
    'completeness: complete' 'workflow_mode: replay'
  run_capture env ASSISTANT_CONF="$fixture_config" bash "$TOOL_DIR/ticket.sh" check TST-9
  check_run_all_contains "checked-in TST-9 fixture reports unapproved source fallback" 0 \
    'SOURCE-UNAPPROVED' 'falling back to manual' 'workflow_mode: live'

  while IFS= read -r artifact_path; do
    relative=${artifact_path#"$fixture_tickets/"}
    key=${relative%%/*}
    artifact=${relative#*/}
    expected=$(sha256sum <"$artifact_path" | awk '{print $1}')
    run_capture env ASSISTANT_CONF="$fixture_config" bash "$TOOL_DIR/gates.sh" version "$key" "$artifact"
    check_run_exact "checked-in artifact hash for $key/$artifact" 0 "artifact_sha256: $expected"
  done < <(find "$fixture_tickets" -type f -name '*.md' ! -name ticket.md -print | sort)

  cp "$TOOL_DIR/fixtures/gates/TST-1-gates.md" "$fixture_tickets/TST-1/gates.md"
  run_capture env ASSISTANT_CONF="$fixture_config" bash "$TOOL_DIR/gates.sh" status TST-1
  check_run_contains "checked-in TST-1 gate fixture is valid" 0 'G1: valid'

  : >"$fixture_tickets/TST-1/gates.md"
  append_fixture_section "$gate_catalog" "## Valid G1 entry" "$fixture_tickets/TST-1/gates.md"
  append_fixture_section "$gate_catalog" "## Valid G2 entry" "$fixture_tickets/TST-1/gates.md"
  run_capture env ASSISTANT_CONF="$fixture_config" bash "$TOOL_DIR/gates.sh" status TST-1
  check_run_all_contains "checked-in valid G1 and G2 gate records are accepted" 0 \
    'G1: valid' 'G2: valid'

  : >"$fixture_tickets/TST-2/gates.md"
  append_fixture_section "$gate_catalog" "## Artifact SHA-256 mismatch: saved file differs from recorded SHA" \
    "$fixture_tickets/TST-2/gates.md"
  run_capture env ASSISTANT_CONF="$fixture_config" bash "$TOOL_DIR/gates.sh" status TST-2
  check_run_contains "checked-in changed-artifact gate fixture is rejected" 0 \
    'G1: invalid(artifact_changed)'

  printf 'temporary G1 fixture artifact\n' >"$fixture_tickets/TST-3/fixture-g1.md"
  write_gate_entry TST-3 G1 approve fixture-g1.md "" "$fixture_tickets"
  append_fixture_record "$gate_catalog" TST-3 G2 reject "$fixture_tickets/TST-3/gates.md"
  run_capture env ASSISTANT_CONF="$fixture_config" bash "$TOOL_DIR/gates.sh" status TST-3
  check_run_all_contains "checked-in reject gate fixture is recognized" 0 \
    'G1: valid' 'G2: rejected'

  : >"$fixture_tickets/TST-4/gates.md"
  append_fixture_record "$gate_catalog" TST-4 G1 approve "$fixture_tickets/TST-4/gates.md"
  append_fixture_record "$gate_catalog" TST-4 G2 revise "$fixture_tickets/TST-4/gates.md"
  run_capture env ASSISTANT_CONF="$fixture_config" bash "$TOOL_DIR/gates.sh" status TST-4
  check_run_all_contains "checked-in revise gate fixture is recognized" 0 \
    'G1: valid' 'G2: revising'
  append_fixture_record "$gate_catalog" TST-4 G2 approve "$fixture_tickets/TST-4/gates.md"
  run_capture env ASSISTANT_CONF="$fixture_config" bash "$TOOL_DIR/gates.sh" status TST-4
  check_run_contains "checked-in later approval supersedes revise fixture" 0 'G2: valid'

  : >"$fixture_tickets/TST-5/gates.md"
  printf 'temporary G1 fixture artifact\n' >"$fixture_tickets/TST-5/fixture-g1.md"
  printf 'temporary G2 fixture artifact\n' >"$fixture_tickets/TST-5/fixture-g2.md"
  write_gate_entry TST-5 G1 approve fixture-g1.md "" "$fixture_tickets"
  write_gate_entry TST-5 G2 approve fixture-g2.md "" "$fixture_tickets"
  append_fixture_record "$gate_catalog" TST-5 G3 approve "$fixture_tickets/TST-5/gates.md"
  run_capture env ASSISTANT_CONF="$fixture_config" bash "$TOOL_DIR/gates.sh" status TST-5
  check_run_all_contains "checked-in incorrect-words gate fixture is rejected" 0 \
    'G1: valid' 'G2: valid' 'G3: invalid(words_mismatch)'

  : >"$fixture_tickets/TST-6/gates.md"
  append_fixture_section "$gate_catalog" "## Malformed line (missing colon after gate field name)" \
    "$fixture_tickets/TST-6/gates.md"
  run_capture env ASSISTANT_CONF="$fixture_config" bash "$TOOL_DIR/gates.sh" status TST-6
  check_run_error_contains "checked-in malformed gate fixture returns 6 with line number" 6 'line 2'
}

test_gate_tool() {
  local i gate_before artifact_before gate_after artifact_after
  for i in 1 2 3 4 5 6; do
    printf 'artifact %s\n' "$i" >"$TEST_DIR/tickets/TST-1/artifact-$i.md"
  done
  printf '# Gate record ? TST-1\n' >"$TEST_DIR/tickets/TST-1/gates.md"
  for i in 1 2 3 4 5 6; do
    if [[ $i -eq 6 ]]; then
      write_gate_entry TST-1 "G$i" approve "artifact-$i.md" 'approve G6 TST-1: reviewed'
    else
      write_gate_entry TST-1 "G$i" approve "artifact-$i.md"
    fi
  done
  gate_before=$(sha256sum "$TEST_DIR/tickets/TST-1/gates.md" | awk '{print $1}')
  artifact_before=$(sha256sum "$TEST_DIR/tickets/TST-1/artifact-1.md" | awk '{print $1}')

  run_capture bash "$TOOL_DIR/gates.sh" version TST-1 artifact-1.md
  expected=$(sha256sum <"$TEST_DIR/tickets/TST-1/artifact-1.md" | awk '{print $1}')
  check_run_exact "version returns exact artifact SHA-256" 0 "artifact_sha256: $expected"
  run_capture bash "$TOOL_DIR/gates.sh" version TST-1 absent.md
  if [[ $RUN_RC -eq 4 && -z $RUN_OUT ]]; then
    check "version returns 4 without a success-shaped hash for missing artifact" 0
  else
    check "version returns 4 without a success-shaped hash for missing artifact" 1
  fi
  run_capture bash "$TOOL_DIR/gates.sh" version TST-1
  check "version validates argument count" "$((RUN_RC == 64 ? 0 : 1))"

  run_capture bash "$TOOL_DIR/gates.sh" status TST-1
  local all_valid=1
  for i in 1 2 3 4 5 6; do
    [[ $RUN_OUT == *"G$i: valid"* ]] || all_valid=0
  done
  if [[ $RUN_RC -eq 0 && $all_valid -eq 1 && $RUN_OUT == *'drift: none'* ]]; then
    check "status validates all six approval records" 0
  else
    check "status validates all six approval records" 1
  fi

  run_capture bash "$TOOL_DIR/gates.sh" draft TST-1 G1 approve artifact-1.md
  local now_fingerprint
  now_fingerprint=$(current_fingerprint_line)
  if [[ $RUN_RC -eq 0 && $RUN_OUT == *'words: <paste your exact message>'* && $RUN_OUT == *"$now_fingerprint"* && $RUN_OUT != *'words: approve'* ]]; then
    check "draft fills artifact hash and live repository fingerprints, leaving words to developer" 0
  else
    check "draft fills artifact hash and live repository fingerprints, leaving words to developer" 1
  fi
  gate_after=$(sha256sum "$TEST_DIR/tickets/TST-1/gates.md" | awk '{print $1}')
  artifact_after=$(sha256sum "$TEST_DIR/tickets/TST-1/artifact-1.md" | awk '{print $1}')
  if [[ $gate_before == "$gate_after" && $artifact_before == "$artifact_after" ]]; then
    check "version, status and draft leave gate and artifact files unchanged" 0
  else
    check "version, status and draft leave gate and artifact files unchanged" 1
  fi
  run_capture bash "$TOOL_DIR/gates.sh" draft TST-1 G7 approve artifact-1.md
  check "draft rejects invalid gate" "$((RUN_RC == 64 ? 0 : 1))"
  run_capture bash "$TOOL_DIR/gates.sh" draft TST-1 G1 auto artifact-1.md
  check "draft rejects invalid decision" "$((RUN_RC == 64 ? 0 : 1))"
  run_capture bash "$TOOL_DIR/gates.sh" draft TST-1 G1 approve artifact-1.md injected-words
  if [[ $RUN_RC -eq 64 && $RUN_OUT != *injected-words* ]]; then
    check "draft rejects extra words argument" 0
  else
    check "draft rejects extra words argument" 1
  fi
  run_capture bash "$TOOL_DIR/gates.sh" status
  check "status validates argument count" "$((RUN_RC == 64 ? 0 : 1))"

  printf 'changed\n' >>"$TEST_DIR/tickets/TST-1/artifact-2.md"
  run_capture bash "$TOOL_DIR/gates.sh" status TST-1
  check_run_all_contains "changed artifact invalidates its gate and all later gates" 0 \
    'G2: invalid(artifact_changed)' 'G3: invalid(earlier_gate_invalid)' 'G6: invalid(earlier_gate_invalid)'

  write_ticket TST-2
  : >"$TEST_DIR/tickets/TST-2/gates.md"
  write_gate_entry TST-2 G1 approve absent.md
  printf 'artifact 2\n' >"$TEST_DIR/tickets/TST-2/later.md"
  write_gate_entry TST-2 G2 approve later.md
  run_capture bash "$TOOL_DIR/gates.sh" status TST-2
  check_run_all_contains "missing approved artifact invalidates its gate and later approvals" 0 \
    'G1: invalid(artifact_missing)' 'G2: invalid(earlier_gate_invalid)'

  write_ticket TST-9
  : >"$TEST_DIR/tickets/TST-9/gates.md"
  write_gate_entry TST-9 G1 approve absent.md
  run_capture bash "$TOOL_DIR/gates.sh" status TST-9
  check_run_all_contains "invalid gate invalidates later gates without records" 0 \
    'G1: invalid(artifact_missing)' 'G2: invalid(earlier_gate_invalid)' \
    'G3: invalid(earlier_gate_invalid)' 'G4: invalid(earlier_gate_invalid)' \
    'G5: invalid(earlier_gate_invalid)' 'G6: invalid(earlier_gate_invalid)'

  write_ticket TST-3
  cat >"$TEST_DIR/tickets/TST-3/gates.md" <<'EOF'
## entry
gate G1
decision: approve
ticket: TST-3
EOF
  run_capture bash "$TOOL_DIR/gates.sh" status TST-3
  check_run_error_contains "malformed gate field returns 6 and reports line number" 6 'line 2'

  write_ticket TST-10
  cat >"$TEST_DIR/tickets/TST-10/gates.md" <<'EOF'
# Gate record — TST-10
## entry
decision: approve
ticket: TST-10
words: approve G1 TST-10
timestamp: 2026-12-09T10:00:00-05:00
artifact: a.md
artifact_sha256: 0000000000000000000000000000000000000000000000000000000000000000
fingerprint: api=0000000000000000000000000000000000000000000000000000000000000000 frontend=0000000000000000000000000000000000000000000000000000000000000000 infra=0000000000000000000000000000000000000000000000000000000000000000
EOF
  run_capture bash "$TOOL_DIR/gates.sh" status TST-10
  check_run_error_contains "entry missing gate field returns 6 and reports field line" 6 'line 3'

  write_ticket TST-4
  : >"$TEST_DIR/tickets/TST-4/gates.md"
  printf 'artifact\n' >"$TEST_DIR/tickets/TST-4/a.md"
  write_gate_entry TST-4 G1 approve a.md 'approved G1 TST-4'
  run_capture bash "$TOOL_DIR/gates.sh" status TST-4
  check_run_contains "approval words must exactly match the gate phrase" 0 'G1: invalid(words_mismatch)'

  write_ticket TST-5
  : >"$TEST_DIR/tickets/TST-5/gates.md"
  write_gate_entry TST-5 G1 reject absent.md 'reject G1 TST-5: needs clarification'
  printf 'later\n' >"$TEST_DIR/tickets/TST-5/later.md"
  write_gate_entry TST-5 G2 approve later.md
  run_capture bash "$TOOL_DIR/gates.sh" status TST-5
  check_run_all_contains "reject state blocks later gate" 0 'G1: rejected' 'G2: invalid(earlier_gate_invalid)'

  write_ticket TST-6
  : >"$TEST_DIR/tickets/TST-6/gates.md"
  write_gate_entry TST-6 G1 revise absent.md 'revise G1 TST-6: needs changes'
  run_capture bash "$TOOL_DIR/gates.sh" status TST-6
  check_run_contains "revise state is reported" 0 'G1: revising'
  printf 'revised artifact\n' >"$TEST_DIR/tickets/TST-6/revised.md"
  write_gate_entry TST-6 G1 approve revised.md
  run_capture bash "$TOOL_DIR/gates.sh" status TST-6
  check_run_contains "latest gate entry supersedes revise state" 0 'G1: valid'

  : >"$TEST_DIR/tickets/TST-1/gates.md"
  write_gate_entry TST-1 G1 approve artifact-1.md
  write_gate_entry TST-1 G2 approve artifact-2.md
  echo 'repository drift' >>"$TEST_DIR/repos/api/tracked.txt"
  run_capture bash "$TOOL_DIR/gates.sh" status TST-1
  check_run_contains "status reports repo drift and flags dependent gates" 0 \
    'drift: api changed since G2 (flagged: G2)'

  write_ticket TST-7
  cat >"$TEST_DIR/tickets/TST-7/gates.md" <<'EOF'
gate: G1
decision: approve
ticket: NOT-TST-7
words: approve G1 TST-7
timestamp: 2026-12-09T10:00:00-05:00
artifact: a.md
artifact_sha256: 0000000000000000000000000000000000000000000000000000000000000000
fingerprint: api=0000000000000000000000000000000000000000000000000000000000000000 frontend=0000000000000000000000000000000000000000000000000000000000000000 infra=0000000000000000000000000000000000000000000000000000000000000000
EOF
  run_capture bash "$TOOL_DIR/gates.sh" status TST-7
  check_run_error_contains "ticket identity mismatch is malformed with line number" 6 'line 1'

  write_ticket TST-8
  printf 'failure artifact\n' >"$TEST_DIR/tickets/TST-8/failure.md"
  local failure_sha failure_fingerprint
  failure_sha=$(sha256sum <"$TEST_DIR/tickets/TST-8/failure.md" | awk '{print $1}')
  failure_fingerprint=$(current_fingerprint_line)
  cat >"$TEST_DIR/tickets/TST-8/gates.md" <<EOF
gate: G1
decision: failure
ticket: TST-8
words: failure FC-02 reported
timestamp: 2026-12-09T10:00:00-05:00
artifact: failure.md
artifact_sha256: $failure_sha
$failure_fingerprint
condition: FC-02
detail: repository state changed during phase
EOF
  run_capture bash "$TOOL_DIR/gates.sh" status TST-8
  check_run_contains "failure entry with condition and detail is recognized" 0 'G1: invalid(failure)'
}

test_fingerprint_tool() {
  local baseline modified staged stashed switched untracked index_before index_after mtime_before mtime_after
  baseline=$(current_fingerprint_line)
  run_capture bash "$TOOL_DIR/fingerprint.sh"
  if [[ $RUN_RC -eq 0 && $RUN_OUT == *"$baseline"* ]]; then
    check "fingerprint is stable when repository state is unchanged" 0
  else
    check "fingerprint is stable when repository state is unchanged" 1
  fi

  index_before=$(sha256sum "$TEST_DIR/repos/frontend/.git/index" | awk '{print $1}')
  mtime_before=$(stat -c '%y' "$TEST_DIR/repos/frontend/.git/index")
  run_capture bash "$TOOL_DIR/fingerprint.sh"
  index_after=$(sha256sum "$TEST_DIR/repos/frontend/.git/index" | awk '{print $1}')
  mtime_after=$(stat -c '%y' "$TEST_DIR/repos/frontend/.git/index")
  if [[ $RUN_RC -eq 0 && $index_before == "$index_after" && $mtime_before == "$mtime_after" ]]; then
    check "fingerprint does not change index bytes or mtime" 0
  else
    check "fingerprint does not change index bytes or mtime" 1
  fi

  printf 'modified\n' >>"$TEST_DIR/repos/frontend/tracked.txt"
  modified=$(current_fingerprint_line)
  [[ $modified != "$baseline" ]] && check "fingerprint changes for modified file" 0 || check "fingerprint changes for modified file" 1
  git -C "$TEST_DIR/repos/frontend" add tracked.txt
  staged=$(current_fingerprint_line)
  [[ $staged != "$modified" ]] && check "fingerprint changes for staged file" 0 || check "fingerprint changes for staged file" 1
  git -C "$TEST_DIR/repos/frontend" commit -qm staged
  baseline=$(current_fingerprint_line)
  printf 'stash content\n' >>"$TEST_DIR/repos/frontend/tracked.txt"
  git -C "$TEST_DIR/repos/frontend" stash push -qm selftest
  stashed=$(current_fingerprint_line)
  [[ $stashed != "$baseline" ]] && check "fingerprint changes for stash" 0 || check "fingerprint changes for stash" 1
  git -C "$TEST_DIR/repos/frontend" switch -qc selftest-branch
  switched=$(current_fingerprint_line)
  [[ $switched != "$stashed" ]] && check "fingerprint changes for branch switch" 0 || check "fingerprint changes for branch switch" 1
  printf 'untracked\n' >"$TEST_DIR/repos/frontend/untracked.txt"
  untracked=$(current_fingerprint_line)
  [[ $untracked != "$switched" ]] && check "fingerprint changes for untracked file" 0 || check "fingerprint changes for untracked file" 1

  local sentinel='SELFTEST_SENTINEL_SECRET_7f2c91'
  printf '%s\n' "$sentinel" >"$TEST_DIR/repos/api/.env.sentinel"
  local secret_safe=1
  run_capture bash "$TOOL_DIR/fingerprint.sh" --detail api
  [[ $RUN_RC -eq 0 && $RUN_OUT == *'<excluded>'* ]] || secret_safe=0
  for key in ticket gates; do
    if [[ $key == ticket ]]; then
      run_capture bash "$TOOL_DIR/ticket.sh" check TST-1
    else
      run_capture bash "$TOOL_DIR/gates.sh" status TST-1
    fi
    [[ $RUN_OUT != *"$sentinel"* && $RUN_ERR != *"$sentinel"* ]] || secret_safe=0
  done
  run_capture bash "$TOOL_DIR/gates.sh" version TST-1 artifact-1.md
  [[ $RUN_OUT != *"$sentinel"* && $RUN_ERR != *"$sentinel"* ]] || secret_safe=0
  run_capture bash "$TOOL_DIR/gates.sh" draft TST-1 G1 approve artifact-1.md
  [[ $RUN_OUT != *"$sentinel"* && $RUN_ERR != *"$sentinel"* ]] || secret_safe=0
  run_capture bash "$TOOL_DIR/ticket.sh" key TST-1
  [[ $RUN_OUT != *"$sentinel"* && $RUN_ERR != *"$sentinel"* ]] || secret_safe=0
  if [[ $secret_safe -eq 1 ]]; then
    check "excluded path is redacted and sentinel is absent from tool outputs" 0
  else
    check "excluded path is redacted and sentinel is absent from tool outputs" 1
  fi

  local historic_key
  historic_key="OWD-""1521"
  if grep -R -F "$historic_key" "$KT_ROOT/config" "$KT_ROOT/.github" "$KT_ROOT/tools" >/dev/null 2>&1; then
    check "no historical ticket key in config, instructions or tools" 1
  else
    check "no historical ticket key in config, instructions or tools" 0
  fi
}

setup_environment
test_common_configuration
test_ticket_tool
test_ticket_source
test_preflight_tool
test_checked_in_fixtures
test_gate_tool
test_fingerprint_tool

printf '\nselftest: %d passed, %d failed\n' "$PASSED" "$FAILED"
[[ $FAILED -eq 0 ]]
