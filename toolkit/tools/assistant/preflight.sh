#!/usr/bin/env bash
# preflight.sh — read-only start-of-Investigate checks for one ticket, in one output.
#
# Usage: tools/assistant/preflight.sh <KEY>
#
# Runs these read-only commands in order and prints each one's output under a heading:
#   ticket.sh key <KEY>, ticket.sh source, ticket.sh check <KEY>,
#   gates.sh version <KEY> ticket.md, fingerprint.sh, gates.sh status <KEY>.
# Stops after the first command that exits non-zero. Writes nothing.
# Exit codes: 0 when every command exited 0; otherwise the exit code of the command that
# stopped it; 64 (usage error).
# Contract: specs/001-jira-engineering-assistant/contracts/ticket-record.md

set -u -f

HERE=$(cd "$(dirname "$0")" && pwd)

if [[ $# -ne 1 || -z $1 ]]; then
  printf 'usage: preflight.sh <KEY>\n' >&2
  exit 64
fi
key=$1

run_step() {
  local label=$1 rc
  shift
  printf '== %s\n' "$label"
  if bash "$@" 2>&1; then
    rc=0
  else
    rc=$?
  fi
  printf -- '-- exit %d\n\n' "$rc"
  if [[ $rc -ne 0 ]]; then
    printf 'preflight: stopped at %s (exit %d)\n' "$label" "$rc"
    exit "$rc"
  fi
}

run_step "ticket.sh key $key" "$HERE/ticket.sh" key "$key"
run_step "ticket.sh source" "$HERE/ticket.sh" source
run_step "ticket.sh check $key" "$HERE/ticket.sh" check "$key"
run_step "gates.sh version $key ticket.md" "$HERE/gates.sh" version "$key" ticket.md
run_step "fingerprint.sh" "$HERE/fingerprint.sh"
run_step "gates.sh status $key" "$HERE/gates.sh" status "$key"
printf 'preflight: complete\n'
