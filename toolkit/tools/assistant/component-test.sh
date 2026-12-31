#!/usr/bin/env bash
# Component tests only: synthetic records, no Analyst session and no Git commits.
set -u -o pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEST_DIR=$(mktemp -d "${TMPDIR:-/tmp}/assistant-components.XXXXXX") || exit 1
cleanup() {
  local rc=$?
  trap - EXIT
  rm -rf -- "$TEST_DIR" || rc=1
  exit "$rc"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM

passed=0
failed=0
check() {
  local description=$1 condition=$2
  if [[ $condition -eq 0 ]]; then
    printf 'PASS %s\n' "$description"
    passed=$((passed + 1))
  else
    printf 'FAIL %s\n' "$description"
    failed=$((failed + 1))
  fi
}
expect_output() {
  local description=$1 expected_rc=$2 expected_text=$3
  shift 3
  local out rc
  if out=$("$@" 2>&1); then rc=0; else rc=$?; fi
  if [[ $rc -eq $expected_rc && $out == *"$expected_text"* ]]; then
    check "$description" 0
  else
    printf '  actual exit=%s output=%s\n' "$rc" "$out"
    check "$description" 1
  fi
}

mkdir -p "$TEST_DIR/tickets" || exit 1
cp -R "$HERE/fixtures/tickets/." "$TEST_DIR/tickets/" || exit 1
for repo in api frontend infra; do
  mkdir -p "$TEST_DIR/$repo" || exit 1
  git -C "$TEST_DIR/$repo" init -q || exit 1
done
export KNOWLEDGE_REPO_API="$TEST_DIR/api"
export KNOWLEDGE_REPO_FRONTEND="$TEST_DIR/frontend"
export KNOWLEDGE_REPO_INFRA="$TEST_DIR/infra"
export ASSISTANT_CONF="$TEST_DIR/assistant.conf"
printf 'ticket_project_keys=TST\nticket_source=manual\ntickets_dir=%s\n' \
  "$TEST_DIR/tickets" >"$ASSISTANT_CONF"

ticket() { bash "$HERE/ticket.sh" "$@"; }
gates() { bash "$HERE/gates.sh" "$@"; }
expect_output 'configured fixture key' 0 'KEY-VALID' ticket key TST-1
expect_output 'unconfigured fixture key refused' 3 'KEY-REFUSED' ticket key ABC-1
expect_output 'malformed key refused' 3 'KEY-REFUSED' ticket key TST-01
expect_output 'complete ticket' 0 'completeness: complete' ticket check TST-1
expect_output 'missing criteria block G1' 0 'blocking-at-G1' ticket check TST-2
expect_output 'missing required fields reported' 0 'completeness: incomplete' ticket check TST-3
expect_output 'key mismatch refused' 5 'KEY-MISMATCH' ticket check TST-5
expect_output 'unapproved Jira source falls back' 0 'SOURCE-UNAPPROVED' ticket check TST-9
expect_output 'missing artifact cannot be drafted' 64 'artifact not found' \
  gates draft TST-1 G3 approve plan.md

fp_output=$(bash "$HERE/fingerprint.sh") || exit 1
fp=${fp_output##*$'\n'}
[[ $fp == 'fingerprint: api='*' frontend='*' infra='* ]] || exit 1
fp=${fp#fingerprint: }
ticket_dir="$TEST_DIR/tickets/TST-1"
printf 'Synthetic plan fixture, not an Analyst output.\n' >"$ticket_dir/plan.md"

append_entry() {
  local gate=$1 decision=$2 artifact=$3 words=$4 sha
  sha=$(sha256sum <"$ticket_dir/$artifact" | awk '{print $1}') || exit 1
  printf '## entry\ngate: %s\ndecision: %s\nticket: TST-1\nwords: %s\ntimestamp: 2026-12-14T12:00:00Z\nartifact: %s\nartifact_sha256: %s\nfingerprint: %s\n\n' \
    "$gate" "$decision" "$words" "$artifact" "$sha" "$fp" >>"$ticket_dir/gates.md"
}

expect_output 'no decisions leave G1 pending' 0 'G1: none' gates status TST-1
append_entry G2 approve investigation.md 'approve G2 TST-1'
expect_output 'G2 cannot skip G1' 0 'G2: invalid(earlier_gate_invalid)' gates status TST-1
: >"$ticket_dir/gates.md"
append_entry G1 approve interpretation.md 'approve G1 TST-1'
expect_output 'fixture G1 approval validates' 0 'G1: valid' gates status TST-1
expect_output 'fixture G2 stays pending' 0 'G2: none' gates status TST-1
append_entry G2 approve investigation.md 'approve G2 TST-1'
expect_output 'fixture G2 approval validates' 0 'G2: valid' gates status TST-1
expect_output 'fixture G3 stays pending' 0 'G3: none' gates status TST-1
append_entry G3 approve plan.md 'approve G3 TST-1'
expect_output 'fixture G3 approval validates' 0 'G3: valid' gates status TST-1
expect_output 'unchanged fixture repositories have no drift' 0 'drift: none' gates status TST-1

append_entry G1 approve interpretation.md 'approve G1 TST-1'
expect_output 'reapproving G1 invalidates older G2' 0 'G2: invalid(earlier_gate_invalid)' gates status TST-1
expect_output 'reapproving G1 invalidates older G3' 0 'G3: invalid(earlier_gate_invalid)' gates status TST-1
append_entry G2 approve investigation.md 'approve G2 TST-1'
expect_output 'new G2 approval validates' 0 'G2: valid' gates status TST-1
expect_output 'new G2 does not revive older G3' 0 'G3: invalid(earlier_gate_invalid)' gates status TST-1
append_entry G3 approve plan.md 'approve G3 TST-1'
expect_output 'new G3 approval validates after G2' 0 'G3: valid' gates status TST-1
append_entry G2 reject investigation.md 'reject G2 TST-1: needs changes'
append_entry G2 approve investigation.md 'approve G2 TST-1: reviewed'
expect_output 'approval with comment validates' 0 'G2: valid' gates status TST-1
expect_output 'rejected and reapproved G2 does not revive G3' 0 'G3: invalid(earlier_gate_invalid)' gates status TST-1
append_entry G3 approve plan.md 'approve G3 TST-1'

for artifact in scope.md validation.md knowledge-proposals.md; do
  printf 'Synthetic later-gate artifact.\n' >"$ticket_dir/$artifact"
done
append_entry G4 approve scope.md 'approve G4 TST-1'
append_entry G5 approve validation.md 'approve G5 TST-1'
append_entry G6 approve knowledge-proposals.md 'approve G6 TST-1'
expect_output 'ordered later fixture gates validate' 0 'G6: valid' gates status TST-1
append_entry G3 approve plan.md 'approve G3 TST-1'
expect_output 'reapproving G3 invalidates older G4' 0 'G4: invalid(earlier_gate_invalid)' gates status TST-1
expect_output 'reapproving G3 invalidates older G6' 0 'G6: invalid(earlier_gate_invalid)' gates status TST-1

for words in 'ok' 'lgtm' 'go ahead' 'continue' 'looks good' \
  'approve G2 TST-1' 'approve G3 TST-2' 'please approve G3 TST-1' \
  'approve G3 TST-1 extra' 'skip G3'; do
  append_entry G3 approve plan.md "$words"
  expect_output "decision is not approval: $words" 0 'G3: invalid(words_mismatch)' gates status TST-1
done
append_entry G3 reject plan.md 'reject G3 TST-1'
expect_output 'rejection requires a reason' 0 'G3: invalid(words_mismatch)' gates status TST-1
append_entry G3 reject plan.md 'reject G3 TST-1:   '
expect_output 'whitespace is not a rejection reason' 0 'G3: invalid(words_mismatch)' gates status TST-1
append_entry G3 revise plan.md 'revise G3 TST-1'
expect_output 'revision requires changes' 0 'G3: invalid(words_mismatch)' gates status TST-1
append_entry G3 reject plan.md 'reject G3 TST-1: revise scope'
expect_output 'explicit rejection recorded' 0 'G3: rejected' gates status TST-1
append_entry G3 revise plan.md 'revise G3 TST-1: revise scope'
expect_output 'explicit revision recorded' 0 'G3: revising' gates status TST-1
append_entry G3 approve plan.md 'approve G3 TST-1'
printf '\nSynthetic modification.\n' >>"$ticket_dir/interpretation.md"
expect_output 'edited G1 artifact invalidates G1' 0 'G1: invalid(artifact_changed)' gates status TST-1
expect_output 'edited G1 invalidates G3' 0 'G3: invalid(earlier_gate_invalid)' gates status TST-1
append_entry G1 approve interpretation.md 'approve G1 TST-1'
expect_output 'reapproving changed G1 does not revive G2' 0 'G2: invalid(earlier_gate_invalid)' gates status TST-1
append_entry G2 approve investigation.md 'approve G2 TST-1'
append_entry G3 approve plan.md 'approve G3 TST-1'
printf 'fixture change\n' >"$TEST_DIR/frontend/untracked.txt"
expect_output 'repository drift reported' 0 'drift: frontend changed since G3' gates status TST-1

fe="$TEST_DIR/frontend"
last_fp=$(bash "$HERE/fingerprint.sh" frontend)
expect_fp_change() {
  local now
  now=$(bash "$HERE/fingerprint.sh" frontend)
  [[ -n $now && ${now##*$'\n'} != "${last_fp##*$'\n'}" ]]
  check "$1" $?
  last_fp=$now
}
printf 'second change\n' >"$fe/untracked.txt"
expect_fp_change 'fingerprint detects further edits to an untracked file'
mv "$fe/untracked.txt" "$fe/renamed.txt"
expect_fp_change 'fingerprint detects one untracked file replacing another'
printf 'staged\n' >"$fe/tracked file.txt"
git -C "$fe" add 'tracked file.txt' || exit 1
printf 'edit one\n' >"$fe/tracked file.txt"
last_fp=$(bash "$HERE/fingerprint.sh" frontend)
printf 'edit two\n' >"$fe/tracked file.txt"
expect_fp_change 'fingerprint detects a second edit to a modified file with a space in its name'
blob_one=$(printf 'one' | git -C "$fe" hash-object -w --stdin) || exit 1
blob_two=$(printf 'two' | git -C "$fe" hash-object -w --stdin) || exit 1
git -C "$fe" update-ref refs/tags/fixture "$blob_one" || exit 1
last_fp=$(bash "$HERE/fingerprint.sh" frontend)
git -C "$fe" update-ref refs/tags/fixture "$blob_two" || exit 1
expect_fp_change 'fingerprint detects a moved ref'
expect_output 'unchanged repository keeps its fingerprint' 0 "${last_fp##*$'\n'}" bash "$HERE/fingerprint.sh" frontend

printf 'x\n' >"$TEST_DIR/api/only.txt"
expect_output 'detail lists the only changed path' 0 'only.txt' bash "$HERE/fingerprint.sh" --detail api
printf 'x\n' >"$TEST_DIR/api/.env.fixture"
printf 'x\n' >"$TEST_DIR/api/z-last.txt"
expect_output 'detail lists the last changed path' 0 'z-last.txt' bash "$HERE/fingerprint.sh" --detail api
expect_output 'detail redacts a denied path' 0 '<excluded>' bash "$HERE/fingerprint.sh" --detail api
[[ $(bash "$HERE/fingerprint.sh" --detail api) != *'.env.fixture'* ]]
check 'detail never names a denied path' $?

printf '%s passed, %s failed\n' "$passed" "$failed"
[[ $failed -eq 0 ]]
