#!/usr/bin/env bash
# Interactive component demonstration; all tickets, decisions and evidence are synthetic.
set -euo pipefail
umask 077

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HERE="$ROOT/tools/assistant"
DEMO_PARENT="$ROOT/demo-runs"
[[ ! -L $DEMO_PARENT ]] || { echo 'Demo directory must not be a symlink.' >&2; exit 1; }
mkdir -p "$DEMO_PARENT"
RUN_DIR=$(mktemp -d "$DEMO_PARENT/synthetic-workflow.XXXXXX")
trap 'rc=$?; if [[ $rc -ne 0 ]]; then printf "\nDemo stopped; partial synthetic files: %s\n" "$RUN_DIR" >&2; fi' EXIT
KEY=TST-41
TICKET_DIR="$RUN_DIR/tickets/$KEY"
mkdir -p "$TICKET_DIR" "$RUN_DIR/versions" "$RUN_DIR/repos/api" \
  "$RUN_DIR/repos/frontend" "$RUN_DIR/repos/infra"
for repo in api frontend infra; do git -C "$RUN_DIR/repos/$repo" init -q; done

export ASSISTANT_CONF="$RUN_DIR/assistant.conf"
export KNOWLEDGE_REPO_API="$RUN_DIR/repos/api"
export KNOWLEDGE_REPO_FRONTEND="$RUN_DIR/repos/frontend"
export KNOWLEDGE_REPO_INFRA="$RUN_DIR/repos/infra"
printf 'ticket_project_keys=TST\nticket_source=manual\ntickets_dir=%s\n' \
  "$RUN_DIR/tickets" >"$ASSISTANT_CONF"
cat >"$RUN_DIR/README.md" <<'EOF'
# SYNTHETIC COMPONENT DEMO ONLY

No Jira issue, Analyst, real repository, implementation or real approval is used.
The TST ticket, artifacts, evidence, and decision entries are fictional demo data.
The repositories are empty and contain no commits. This is not a platform-security
verification or an end-to-end Analyst trial.
EOF
printf '# SYNTHETIC demo gate record — not real approvals\n\n' >"$TICKET_DIR/gates.md"

step() { printf '\n========== %s ==========\n' "$1"; }
show() { printf '\n--- SYNTHETIC %s ---\n' "$1"; cat "$TICKET_DIR/$1"; }
status() {
  local output expected
  output=$(bash "$HERE/gates.sh" status "$KEY")
  printf '\nSynthetic gate status:\n%s\n' "$output"
  for expected in "$@" 'drift: none'; do
    if ! grep -Fxq -- "$expected" <<<"$output"; then
      printf 'Unexpected gate status: expected %s\n' "$expected" >&2
      return 1
    fi
  done
}
decision() {
  local gate=$1 action=$2 artifact=$3 expected=$4 response draft line
  printf '\nThis is a fictional demo decision, not a real ticket approval.\n'
  while :; do
    printf 'Type exactly "%s": ' "$expected"
    if ! IFS= read -r response; then
      printf '\nNo decision received; stopping without advancing.\n' >&2
      return 1
    fi
    response=${response%$'\r'}
    [[ $response == "$expected" ]] && break
    printf 'Decision not recorded; exact phrase%s required.\n' \
      "$([[ $action == approve ]] && printf '' || printf ' with a reason')"
  done
  draft=$(bash "$HERE/gates.sh" draft "$KEY" "$gate" "$action" "$artifact")
  printf '## entry\n' >>"$TICKET_DIR/gates.md"
  while IFS= read -r line; do
    if [[ $line == 'words: <paste your exact message>' ]]; then
      printf 'words: %s\n' "$response" >>"$TICKET_DIR/gates.md"
    else
      printf '%s\n' "$line" >>"$TICKET_DIR/gates.md"
    fi
  done <<<"$draft"
  printf '\n' >>"$TICKET_DIR/gates.md"
  printf 'Recorded synthetic decision: %s\n' "$response"
}

write_interpretation() {
  local version=$1 detail
  detail='Confirm successful saves display a message.'
  [[ $version == 2 ]] && detail='Confirm the message remains visible after a successful save.'
  cat >"$TICKET_DIR/interpretation.md" <<EOF
# SYNTHETIC Interpretation — $KEY (version $version)
ticket_sha256: $TICKET_SHA
refs_used: none
fingerprint_start: $FP

## Intent
Show feedback after a fictional bookmark is saved (ticket.md Description).
## In scope
The success message in the fictional browser interface.
## Out of scope
No other behavior is specified (ticket.md Acceptance criteria).
## Acceptance criteria
- AC-1: After a successful save, display "Bookmark saved".
## Ambiguities
$detail This is a sample interpretation, not an Analyst response.
## Ticket completeness
complete (checked by ticket.sh).
## Confirmed
- The sample criterion is quoted from ticket.md Acceptance criteria.
## Assumptions
- Browser rendering is part of the example — reason: the fictional ticket says so.
## Open questions
- [non-blocking] How long should the message remain visible?
## Branch and environment variants
- Not compared in this component demo.
## Recommended next command and gate request
Synthetic artifact saved; simulated decision: approve G1 $KEY.
fingerprint_end: $FP
EOF
  cp "$TICKET_DIR/interpretation.md" "$RUN_DIR/versions/interpretation-v$version.md"
}

write_investigation() {
  local version=$1 extra_evidence='' extra_finding='' coverage='F-1 / E-1'
  if [[ $version == 2 ]]; then
    coverage='F-1 / E-1 and F-2 / E-2'
    extra_evidence='- E-2: FICTIONAL example of the confirmation remaining visible after save. This observation was invented, not inspected.'
    extra_finding='| F-2 | Example confirmation remains visible after save | frontend | components/BookmarkForm.ts / save | E-2 | unknown |'
  fi
  cat >"$TICKET_DIR/investigation.md" <<EOF
# SYNTHETIC Investigation — $KEY (version $version)
ticket_sha256: $TICKET_SHA
refs_used: none (the sample evidence and ref below are fictional)
fingerprint_start: $FP

## Affected areas
- Fictional browser save confirmation; no actual source was inspected.
## Repository coverage
| Repository | Coverage | Support |
|---|---|---|
| websitesdb-frontend | Fictional example: Investigated | $coverage |
| websitesdb-api | Not investigated | No evidence in this synthetic example |
| websitesdb-infra | Not investigated | No infrastructure change in this example |
## Evidence
- E-1: FICTIONAL frontend@refs/heads/demo:components/BookmarkForm.ts#save
  (invented SHA 0000000000000000000000000000000000000000): save returns success.
  This ref, file and excerpt were invented; they were not inspected.
$extra_evidence
## Findings
| Id | Finding | Repository | Path / symbol | Evidence | Confidence |
|---|---|---|---|---|---|
| F-1 | Example save handler is the proposed UI touchpoint | frontend | components/BookmarkForm.ts / save | E-1 | unknown |
$extra_finding
## Cross-repository dependencies
- Frontend to API, API to data/search, and infra: not evidenced.
## Risks
- Evidence is invented; it cannot support a real implementation.
## Evidence sufficiency
- Insufficient for a real G2; fictional sample only.
## Effort summary
- No repository reads, searches or developer-run evidence commands.
## Confirmed
- None about real code. F-1 is a fictional illustration only.
## Assumptions
- The fictional handler is a suitable example — reason: this is a staged demo.
## Open questions
- [blocking] Real evidence would be required before a real plan.
## Branch and environment variants
- Not compared; the sample ref and SHA are invented.
## Recommended next command and gate request
Synthetic artifact saved; simulated decision: approve G2 $KEY.
fingerprint_end: $FP
EOF
  cp "$TICKET_DIR/investigation.md" "$RUN_DIR/versions/investigation-v$version.md"
}

write_plan() {
  local version=$1 revision=''
  if [[ $version == 2 ]]; then
    revision='- Fictional follow-up: check that the confirmation remains visible (F-2 / E-2).'
  fi
  cat >"$TICKET_DIR/plan.md" <<EOF
# SYNTHETIC Plan — $KEY (version $version)
ticket_sha256: $TICKET_SHA
refs_used: none; F-1 and E-1 are fictional
fingerprint_start: $FP

## Recommended changes
- Fictional frontend components/BookmarkForm.ts: display the message (F-1).
$revision
## Dependencies and execution order
1. Review the fictional handler. 2. Add the message. 3. Check AC-1.
## API and frontend compatibility
- No API change indicated by the fictional example.
## Configuration and infrastructure changes
- None indicated; neither repository was investigated.
## Release and deployment order
- Not determined; this demo does not deploy.
## Risks, assumptions and unresolved questions
- [blocking] F-1 is invented and does not establish a real file or behavior.
## Acceptance criteria and suggested validation
- AC-1: manually check the fictional success message after saving.
## Expected knowledge impact
- None in this fictional example.
## Proposed scope (for scope.md)
- Fictional frontend path only; branch not selected.
- Exclude prohibited paths; allowed commands: none; Git: never.
## Effort summary
- No additional investigation performed.
## Confirmed
- None about real code; F-1 is fictional.
## Assumptions
- A success message would be useful — reason: fictional ticket.
## Open questions
- [blocking] Real source evidence and a developer-approved scope are required.
## Branch and environment variants
- Not compared.
## Recommended next command and gate request
Synthetic artifact saved; simulated decision: approve G3 $KEY.
fingerprint_end: $FP
EOF
  cp "$TICKET_DIR/plan.md" "$RUN_DIR/versions/plan-v$version.md"
}

printf 'SYNTHETIC COMPONENT DEMO — no Jira, Analyst, real approvals or implementation.\n'
printf 'Artifacts are isolated in: %s\n' "$RUN_DIR"
printf 'Sample findings and refs are invented. Runtime security is not verified.\n'

step '1. Fictional Jira intake'
cat >"$TICKET_DIR/ticket.md" <<'EOF'
# SYNTHETIC ticket record — fictional, not retrieved from Jira
key: TST-41
summary: Show a confirmation after saving a bookmark
type: Story
status: Fictional
priority: Fictional
source: manual
retrieved_at: 2026-12-14T00:00:00Z
workflow_mode: live

## Description
In this fictional browser application, show feedback after a bookmark is saved.

## Acceptance criteria
- After a successful save, display "Bookmark saved".
EOF
show ticket.md
bash "$HERE/ticket.sh" check "$KEY"
TICKET_SHA=$(bash "$HERE/gates.sh" version "$KEY" ticket.md)
TICKET_SHA=${TICKET_SHA#artifact_sha256: }
FP=$(bash "$HERE/fingerprint.sh")
FP=${FP##*$'\n'}
FP=${FP#fingerprint: }

step '2. G1 — interpretation and explicit fictional approval'
if output=$(bash "$HERE/gates.sh" draft "$KEY" G1 approve interpretation.md 2>&1); then
  printf 'ERROR: a missing artifact unexpectedly accepted a draft.\n' >&2; exit 1
else
  [[ $output == *'artifact not found'* ]] || { printf '%s\n' "$output" >&2; exit 1; }
  printf 'Save-first check: a missing interpretation cannot be drafted.\n'
fi
write_interpretation 1
show interpretation.md
decision G1 approve interpretation.md "approve G1 $KEY"
status 'G1: valid' 'G2: none' 'G3: none'

step '3. G2 — fictional investigation and explicit approval'
write_investigation 1
show investigation.md
decision G2 approve investigation.md "approve G2 $KEY"
status 'G1: valid' 'G2: valid' 'G3: none'

step '4. G3 — fictional plan and explicit approval'
write_plan 1
show plan.md
decision G3 approve plan.md "approve G3 $KEY"
status 'G1: valid' 'G2: valid' 'G3: valid'

step '5. Revision, invalidation and fresh downstream approvals'
decision G1 revise interpretation.md "revise G1 $KEY: clarify browser behavior"
status 'G1: revising' 'G2: invalid(earlier_gate_invalid)' 'G3: invalid(earlier_gate_invalid)'
write_interpretation 2
show interpretation.md
decision G1 approve interpretation.md "approve G1 $KEY"
status 'G1: valid' 'G2: invalid(earlier_gate_invalid)' 'G3: invalid(earlier_gate_invalid)'
printf '\nThe previous G2 and G3 decisions did not revive; fresh sample work follows.\n'
write_investigation 2
show investigation.md
decision G2 approve investigation.md "approve G2 $KEY"
status 'G1: valid' 'G2: valid' 'G3: invalid(earlier_gate_invalid)'
write_plan 2
show plan.md
decision G3 approve plan.md "approve G3 $KEY"
status 'G1: valid' 'G2: valid' 'G3: valid'

step '6. Simulated developer handoff'
cat >"$RUN_DIR/handoff.md" <<'EOF'
# SYNTHETIC developer handoff — demonstration only

The fictional plan proposes a browser confirmation and an acceptance check.
No actual source, implementation command, test, deployment or Jira action was run.
This is not authorization to implement a real change.
EOF
cat "$RUN_DIR/handoff.md"
printf '\nSaved synthetic artifacts: %s\n' "$TICKET_DIR"
printf 'Original and revised samples: %s\n' "$RUN_DIR/versions"
printf 'Synthetic handoff: %s\n' "$RUN_DIR/handoff.md"
