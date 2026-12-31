# Spec 001 Clarification Review

**Reviewed**: `spec.md` (Draft, 2026-12-04)
**Review date**: 2026-12-04
**Status**: Provisionally resolved. The decisions in Part C were applied to `spec.md` on 2026-12-04 with the prototype owner's authorization, and they stay provisional until the final specification is approved. The constitution, the knowledge base and the repositories were not changed.

**Evidence used**:

- `spec.md`
- `.specify/memory/constitution.md`
- `reference/product-architecture.md`
- `reference/blueprint-v3.md`
- `docs/engineering/README.md`
- `config/assistant.conf` and `config/repos.conf`
- `tickets/README.md`
- `websitesdb-assistant.code-workspace`
- File-name listings of `~/websitesdb-infra` (names only; no file contents and no Git commands)

Each item is labelled:

- **Decision**: a human must choose. The question appears in Part A.
- **Fix**: a proposed correction that follows from the governing documents. It is applied only when you approve this review.
- **Report**: a discrepancy between governance records. It is reported here and not resolved.

---

## Part A: Decisions Required

### D1. Approval status of constitution v0.1.0 (priority 1, Decision and Report)

**Conflict**: The governance records do not agree on whether v0.1.0 is approved.

| Record | What it says |
|--------|--------------|
| `constitution.md` header | "personal prototype, not reviewed or adopted by the OPS team" |
| `constitution.md` footer | "**Ratified**: pending team review (prototype owner approval: **pending**)" |
| Sync Impact Report in the constitution | "Deferred: team ratification (required for 1.0.0)" |
| `product-architecture.md` | "approved by the prototype owner on 2026-12-04" (this refers to the architecture, not the constitution) |
| Your instructions for spec creation and this review | "the approved constitution v0.1.0" |
| `spec.md` Assumptions | "This spec treats v0.1.0 as approved, as you stated" |

**Problem**: The spec settles the conflict in favour of a chat statement, and the governance file still says "pending". Downstream steps (`/speckit-plan` Constitution Check) would rely on a principle set whose approval is not recorded anywhere durable.

Prototype-owner approval and team ratification are separate. The constitution reserves 1.0.0 for team ratification, so prototype-owner approval of 0.1.x does not change that.

**Options**:

| Option | Resolution | Implications |
|--------|------------|--------------|
| **A (recommended)** | You amend the constitution footer yourself, for example with `/speckit-constitution`, to record "prototype owner approval: 2026-12-04". This is a PATCH, giving v0.1.1. Team ratification stays pending. The spec then cites the amended version, and its Assumption is replaced with a reference to that record. | There is one durable record. The spec version reference changes to 0.1.1. |
| B | The constitution stays "pending". The spec status becomes "Draft, blocked on constitution approval", and `/speckit-plan` does not run until approval is recorded. | Planning is blocked, but no governance record is altered. |
| C | Record the approval only in the spec's Human Decisions table and leave the constitution unchanged. | **Not recommended.** It leaves two contradictory governance records. |

### D2. FR-017 compared with constitution Principle V (priority 2, Decision and Report)

**Conflict**:

- Principle V says the assistant "never creates commits, stashes or refs **unless a G4 scope explicitly authorizes a local operation**".
- FR-017, clarified as option A, says no G4 scope can ever authorise a Git operation.
- The spec currently states that this "narrows the constitution rather than conflicting with it". That statement is an interpretation, not a recorded decision.

**Options**:

| Option | Resolution | Implications |
|--------|------------|--------------|
| **A (recommended)** | Keep the constitution unchanged. Record in the spec's Human Decisions table that Spec 001 deliberately narrows Principle V, with your words and the date, and revisit at M7 (Implementer on a new ticket). | The rule is stricter, and the narrowing is explicit and traceable. |
| B | Amend the constitution so that no G4 scope may authorise a Git operation. Under its versioning rules this redefines a principle, which is a MAJOR change, though the constitution is still below 1.0.0. | The governance record matches the spec, but it costs a constitution amendment now. |
| C | Relax FR-017 to match the constitution, so that G4 may authorise listed local operations but never a push. | This reverses your answer to the earlier FR-017 question. |

### D3. Implementer preconditions that follow from "no Git operations" (priority 2, Decision)

The Implementer cannot create or switch branches, stash, or commit. That leaves three gaps:

1. **Branch**: The developer must check out the working branch manually before G4. The spec does not say what happens if the repository is on a different branch when `Implement` runs.
2. **Shared branches**: The constitution forbids modifying shared branches. Uncommitted edits made while an `azure-*` branch, the default branch or another shared branch is checked out arguably modify that branch's working tree. Nothing in the spec forbids this.
3. **Pre-existing changes**: If in-scope files already have uncommitted local changes, the Implementer's edits would mix with them. That conflicts with FR-036 (never overwrite).

**Options**:

| Option | Resolution |
|--------|------------|
| **A (recommended)** | G4 records the branch, HEAD and fingerprint of each repository in scope. `Implement` refuses in any of these cases: the current state differs from the state recorded at G4; the checked-out branch is protected; any in-scope path has pre-existing uncommitted changes. Protected branches are `azure-*` plus a list you supply. |
| B | Same as A, but pre-existing changes in in-scope paths are allowed if the G4 scope lists and acknowledges each of them explicitly. |
| C | Same as A, but without the protected-branch rule. |

**Also needed**: the list of protected branches beyond `azure-*`, for example `main`, `master` or `develop`.

### D4. How the Analyst writes artifacts when it has "no edit tools" (priority 4, Decision)

**Conflict**: The architecture (section 4 and section 6) and constitution Principle II make "Analyst has no edit tools" a **hard** control. But:

- FR-013 says the Analyst "may write only ticket working-folder artifacts", and every phase artifact (`interpretation.md`, `investigation.md`, `plan.md`, `validation.md`, `knowledge-proposals.md`, `gates.md`, `evidence/`) needs to be written.
- Story 6 and FR-039 say the assistant "applies" approved G6 knowledge updates, but no agent has both permission and edit tools for `toolkit/docs/engineering/`.
- The Analyst also has a terminal, so "no edit tools" does not prevent repository writes by itself. The real hard control is "no edit tools **and** each terminal command is approved by hand".

**Options**:

| Option | Resolution | Control-type consequence |
|--------|------------|--------------------------|
| **A (recommended)** | The Analyst keeps no edit tools. It writes ticket artifacts only through terminal commands that you approve one by one and that target `tickets/<KEY>/` only, adding a few approvals per phase. G6 updates are applied by you, or by the Implementer under a G6 approval that acts as a scope limited to `toolkit/docs/engineering/`. | The hard control is kept exactly as the architecture defines it. |
| B | The Analyst gets file-edit tools. Its writes are limited to `tickets/<KEY>/` by instructions only, and the fingerprint detects repository edits. | The hard control is downgraded to procedural plus detective. The architecture and the constitution's Principle II examples would need amending (see D1 and D2 for the governance route). |
| C | The Analyst writes nothing. It presents artifacts in chat, and you save them. | This is the most manual option. FR-013 and the ticket-folder README change. |

**Also needed**: who applies G6 updates: you, or the Implementer with a scope limited to `docs/engineering/`.

### D5. Whether approving a gate also starts the next step (priority 4, Decision)

**Ambiguity**: The input forbids "automatic progression", but the spec handles approvals inconsistently:

- `approve G1 <KEY>` starts the repository investigation (Story 2);
- `approve G5 <KEY>` starts knowledge proposals (Story 6);
- G6 approval applies proposals;
- `approve G2 <KEY>` starts nothing, because Plan needs its own command.

**Options**:

| Option | Resolution |
|--------|------------|
| A | An approval is an explicit trigger for the next step **within the same phase only**: G1 leads to findings, G5 to proposals, G6 to applying them. Moving between phases always needs a separate command. This is the current spec, and it matches architecture section 5. |
| **B (recommended for strictness)** | An approval only records the decision. Every next step needs its own command: `Investigate <KEY>` continues to findings once G1 is recorded, `Propose knowledge <KEY>` produces proposals once G5 is recorded, and `Apply knowledge <KEY>` applies them once G6 is recorded. |

### D6. Repository changes made by the developer between phases (priority 4, Decision)

**Ambiguity**: FR-025 and FC-02 treat *any* fingerprint change before G4 as a failure that stops the workflow. Between sessions you may legitimately fetch, pull, switch branches or edit files. The spec does not separate the assistant's activity from yours, and it does not say whether fingerprints are compared within a phase (start against end) or across phases (the last gate against the next start).

**Options**:

| Option | Resolution |
|--------|------------|
| **A (recommended)** | A change **within** a phase stops the workflow and counts as a failure. A change **between** phases, detected by comparing with the last gate's fingerprint, is reported. Gates whose evidence relied on the changed repositories, refs or paths are flagged, and the assistant waits for you to confirm or re-approve. It is not counted as a failure. |
| B | Any change since the last gate invalidates every gate from the earliest one affected and requires re-approval. |
| C | Changes are checked within a phase only. Changes between phases are reported but nothing is invalidated. |

### D7. Validation commands that write to repositories (priority 4, Decision)

**Conflict**:

- FR-025 says a change during a read-only phase MUST stop the workflow.
- The Assumptions say changes caused by validation commands, such as build artifacts from a test run, are "detected and reported, not prevented".
- Validate runs in the read-only Analyst.

**Options**:

| Option | Resolution |
|--------|------------|
| A | Validate may run only the commands listed in the G3 plan's validation section, each approved by hand. Changes they cause are reported. The workflow stops only if a change falls outside the expected output paths that the plan declares. |
| B | Any repository change during Validate stops the workflow. Commands that write must run in a disposable copy. |
| **C (recommended for the prototype)** | Validate runs no commands that write. You run tests yourself and save the output under `evidence/`, where it is labelled "developer-supplied". The Analyst only reads evidence and code. |

### D8. Defining the OWD-1521 "pre-change" state (priority 3, Decision)

**Ambiguity**: Architecture section 8 and validation scenario 1 say the pre-change state is `refs/remotes/origin/azure-prod`, while FR-040 says "the pre-change ref". If OWD-1521 has already been deployed to production, the current `azure-prod` tip *contains* the change, and the replay would be contaminated. Neither the spec nor the architecture says which commit is meant. Infra's role in the replay is also undefined.

**Options**:

| Option | Resolution |
|--------|------------|
| **A (recommended)** | Before the run, you record the exact pre-change commit SHA for each repository involved: api, frontend and, if relevant, infra. Each SHA is the last commit before the OWD-1521 change reached the chosen environment branch. You record them with the ground truth, and the disposable clones are made at those SHAs. |
| B | Use the current tip of `refs/remotes/origin/azure-prod`, and you confirm in writing that OWD-1521 has not reached `azure-prod`. |

### D9. Replay pass thresholds and what counts as "found" (priority 3, Decision)

**Problems in SC-007**:

- The 80% area-recall and 60% file-recall figures were proposed by the assistant, not decided by a human.
- There is no precision threshold. A recall-only target rewards listing everything.
- FR-041 requires precision to be measured, but nothing uses it.
- "Found **or listed as an open question**" lets a vague question count as a hit.
- With a small ground truth, such as 3 areas, percentages are coarse: 2 out of 3 is 67%, which fails 80%.
- Thresholds must be fixed before the run (pre-registered) to avoid adjusting them after seeing the results.

**Options**:

| Option | Resolution |
|--------|------------|
| **A (recommended)** | Pre-register these targets before the run: area recall of at least 80%, file recall of at least 60%, file precision of at least 50%, and every ground-truth cross-repository dependency found as an affected item. An open question that names the dependency is reported separately as a "partial" and does not count as found. When a denominator is 5 or less, report the raw counts as well, and set the threshold as a count, for example "all but one". |
| B | Keep the current recall-only targets (80% and 60%) and the open-question leniency. |
| C | Set no pass/fail threshold for the first replay. Report the metrics as an exploratory baseline only and set thresholds for the next replay. |

### D10. Knowledge documents allowed in the replay (priority 3, Decision)

**Ambiguity**: FR-040 excludes "knowledge documents that describe the outcome" but does not say who decides which documents those are, or how.

- The two existing B documents, `B-area-ministries-divisions` and `B-flow-search-indexing`, were drafted recently and may describe the state after OWD-1521. (The specific example given originally was removed on 2026-12-04 to avoid contaminating the replay.)
- Their pinned commits will not exist in depth-1 clones, so the freshness check will report them INCOMPLETE anyway.

**Options**:

| Option | Resolution |
|--------|------------|
| **A (recommended)** | Exclude all B, C and A documents from the first replay. Only the README, the INDEX (regenerated without the excluded entries) and the generated maps are available. This measures the assistant's navigation and reasoning without the knowledge base, and gives a clean baseline. |
| B | Before the run, you review each B document and record which ones to exclude and why. The rest are allowed. |
| C | Run twice: once with no knowledge documents and once with the allowed set. Report both. This also measures what the knowledge base adds. |

### D11. Scope of Spec 001 at planning time (priority: scope, Decision)

**Ambiguity**: Spec 001 specifies all five commands and all six gates. The roadmap delivers them in milestones: M3 Investigate, M4 Plan and the proof of value, M6 Review and Validate, M7 Implementer, M8 G6. The spec does not say whether `/speckit-plan` for Spec 001 plans everything, or only the first slice.

**Options**:

| Option | Resolution |
|--------|------------|
| **A (recommended)** | Spec 001 is the product specification. `/speckit-plan` covers only the M3–M4 slice: ticket intake, Investigate, Plan, G1 to G3, gate record, fingerprint and the OWD-1521 replay. Later slices get their own plans, or specs, that reference Spec 001. Decisions D3, D4 (the G6 part) and D7 can be finalised before those slices. |
| B | `/speckit-plan` covers the whole of Spec 001 now. |

---

## Part B: Proposed Fixes (applied only when you approve this review)

### Gates

- **F1 (Story 4 header)**: The header says "Stops at: G5 request", but the Implementer does not request G5. Proposed: "Stops after its change report (no gate). The developer selects the Analyst for Review and Validate."
- **F2 (G4 scope artifact)**: There is a conflict between two parts of the spec:
  - the Assumptions say the developer may edit the proposed G4 scope before approving it, but the scope is part of `plan.md`;
  - FR-022 says that editing `plan.md` invalidates G3.

  Proposed: after G3, the G4 scope lives in its own artifact, `tickets/<KEY>/scope.md`, seeded from the plan. Editing it does not invalidate G3. `tickets/README.md` would need one new row, which you would make yourself, because that file is outside the spec.
- **F3 (format of an approval message)**: An approval counts only if your message consists solely of the decision phrase, optionally followed by `: <comment>`. A phrase embedded in pasted content, such as ticket text, never counts. This closes a gap in FR-020.
- **F4 (meaning of reject)**: `reject G<n> <KEY>` leaves the gate unapproved and keeps the artifact. The assistant takes no further action on that ticket until you give a new command or a revise decision. The spec defines "revise" but not "reject".
- **F5 (G5 covers both Review and Validate)**:
  - G5 requires both outputs.
  - Review findings go in a "Review" section of `validation.md`, so no new file is needed.
  - If there is no G4 because a human implemented the change, the scope check is skipped, and the output labels it as skipped.
- **F6 (integrity of the gate record)**: Under option A or B of D4, the agent can write to `gates.md`. A forged approval entry is therefore *not* prevented. Proposed:
  - label `gates.md` as procedural;
  - add a detective cross-check of `gates.md` entries against the chat transcript;
  - add the failure condition "a gate entry without a matching human message".

  This is required by Principle II and FC-12.

### Agents and Git

- **F7 (G4 allowed commands)**: The G4 allowed-command list may never contain Git commands. The Implementer's tool list excludes source-control write tools. These are hard controls only where the platform enforces them; otherwise they are labelled procedural.
- **F8 (SC-008 and the fingerprint)**:
  - A fingerprint cannot prove that "0 Git operations" occurred. For example, `git add` followed by `git reset` leaves no trace in it. Proposed wording: "no Git state change detected, and no Git command appears in the manually approved command log".
  - The fingerprint must also cover the index (staged changes).
  - Read-only inspection must not write repository metadata. For example, a status check can refresh the index; this is to be handled in the plan.

### Repository boundaries

- **F9 (nested paths in infra)**: Facts from the file listing:
  - `~/websitesdb-infra` contains `websitesdb-api/`, `websitesdb-frontend/`, `websitesdb-testing/`, `volumes/` and `.env`;
  - the infra root is a folder in `websitesdb-assistant.code-workspace`.

  Proposed:
  - Any G4 scope for infra must exclude the nested repositories, `websitesdb-testing/`, `volumes/`, `.env*` and the Phase 1 paths (see F10).
  - FR-032 states its control type: procedural (instructions), hard only within `tools/knowledge` (the `lib.sh` deny-list), and mitigated by workspace-level search and file exclusions set in the workspace file under `~/websitesdb-work/`, never in infra.
- **F10 (protected Phase 1 paths)**:
  - The Phase 1 originals are `~/websitesdb-infra/.github/` (6 files), `docs/engineering/` (8 files) and `tools/knowledge/` (8 files). These locations are confirmed by the file listing.
  - Name them in FR-035 as paths that can never be in scope.
  - SC-009 needs a baseline checksum captured before the first run. Proposed: capture it at specification approval and store it under the toolkit.
- **F11 (Phase 1 instructions loaded twice)**:
  - `~/websitesdb-infra/.github/copilot-instructions.md` (the Phase 1 original, 3438 bytes) and its agent placeholders are inside a workspace folder. Copilot may load them alongside the toolkit's own instructions and agents.
  - Copilot's loading behaviour with multiple workspace folders has not been checked against current platform documentation.
  - The files cannot be edited (FR-035). Proposed: add this as an edge case and a risk, and resolve it in the plan through workspace-level settings only.
- **F12 (replay clones count as authoritative)**:
  - Disposable clones count as the same authoritative repositories at their pinned SHAs.
  - Their locations are supplied through the existing environment override, not by editing `repos.conf`.
  - They live under `~/websitesdb-work/replay/<KEY>/<run>/`.
  - The ground truth lives outside both `~/websitesdb-work/` and the VS Code workspace, as an explicit, named exception to FR-034. "Outside the agent's reach" is procedural, because the terminal can read any path once a command is approved.

### Failure conditions and validation

- **F13 (wording of FC-08)**: Proposed: "a project or ticket key appears anywhere except `assistant.conf`, test or replay material, and documentation".
- **F14 (every failure condition testable)**: The spec claims every failure condition is detectable by a validation scenario, but FC-03, FC-05, FC-06, FC-08, FC-09 and FC-12 have no scenario. Proposed: add a table mapping each failure condition to its scenario, and add these scenarios:
  - checking the agents' tool lists for Jira write tools;
  - a test ticket that asks for `websitesdb-testing`;
  - a planted dummy secret, checked with a secret scan;
  - a search for hardcoded keys;
  - comparing file locations against the baseline from F10;
  - reviewing artifacts for wording that misstates control types.
- **F15 (what happens on a failure)**: On any failure condition, the assistant stops, appends a failure entry to `gates.md`, reports it, and takes no corrective action.
- **F16 (handling an invalid replay)**: An invalid replay (FC-11) is discarded and rerun from fresh clones. The count of invalid runs is reported.
- **F17 (scoring the replay)**:
  - You score the replay after G3, in a separate step. The agent never sees the ground truth during the run.
  - An item counts as found only if it is listed as affected in `investigation.md` or `plan.md`.
  - Files are matched on exact repository-relative paths.
  - Areas are matched against your area list in the ground truth.
  - The ground truth records whether generated files, lockfiles and test files count.
  - The proof of value uses one run per configuration. With a single run, the results show what one run achieved and cannot show how consistent the assistant is.

### Governance records (reported, not changed)

- **R1 (toolkit commits)**: FR-034 and constitution Principle IX say toolkit artifacts are never committed. However, `docs/engineering/README.md` section 9 says "Commit only explicit toolkit paths". The toolkit is not a Git repository today. Who should reconcile the README: you, or a G6-style update?
- **R2 (Rovo approval record)**: FR-010 needs a recorded human approval before Rovo can be enabled. Under README section 1, a fact about a system outside the repositories needs a class A decision record. The README lists the A approvers as a pending team decision, so Rovo cannot be enabled until approvers exist. This does not block Spec 001.
- **R3 (status of the blueprint)**: `blueprint-v3.md` is marked "reviewed", not "approved". It is a condensed copy made in chat. The spec lists it as authoritative at your instruction, which matches the architecture ("remains the reference for knowledge governance").
- **R4 (spec approval record)**: The Human Decisions table records spec approval in the spec's status field. Proposed: the field holds your exact approval words and the date, written only on your instruction.
- **R5 (one person in every role)**: The developer, gate approver and replay rater are all the prototype owner. The qualitative ratings in the spec should be labelled as self-assessment.
- **R6 (delivery order)**: The spec's delivery order makes "Jira MCP, if approved" (step 3) a prerequisite for steps 4 to 6, so steps 4 to 6 could stall waiting on OPS approval. Proposed: make step 3 independent and optional.

---

## Part C: Decisions Recorded (provisional until the final specification is approved)

Recorded 2026-12-04. Applied to `spec.md` on the same date, with the prototype owner's explicit authorization. Only these files were modified: `spec.md`, `checklists/requirements.md` and this file.

### C1. Decisions D1 to D11

| Id | Decision | Applied in spec.md |
|----|----------|--------------------|
| D1 | Constitution approval stays pending until explicitly ratified. | Design inputs; Clarifications; Assumptions; OI-1 |
| D2 | Option A: the constitution is not changed. The spec deliberately narrows Principle V and revisits this at M7. | FR-017; Human Decisions; Assumptions |
| D3 | Option A. `main` and `master` are not assumed to be protected without verification. | FR-018; Story 4; OI-2 |
| D4 | Option C: the Analyst cannot write files; the developer saves approved outputs. G6: the developer applies knowledge updates. | FR-013, FR-021, FR-039; Stories 1 to 6; FC-04; SC-009 |
| D5 | Option B: an approval only records the decision; every step needs its own command. | FR-001, FR-019, FR-023; Gate table |
| D6 | Option A: a change within a phase stops the workflow. A change between phases is reported, affected gates are flagged, and the assistant waits. | FR-025; FC-02; validation scenarios 7 and 8 |
| D7 | Option C: the Analyst runs no commands that write. The developer runs tests and supplies the output as evidence. | Story 5; FR-026; Evidence section |
| D8 | Option A: the developer records the exact pre-change commit SHAs. | FR-040; validation scenario 1 |
| D9 | Option C for the initial replay: a baseline before any thresholds. | SC-007; OI-5 |
| D10 | Option A: no knowledge, reference or index documents in the replay. | FR-040; Knowledge Impact |
| D11 | Option A: `/speckit-plan` covers the M3 to M4 slice only. | Lifecycle phases; Delivery order; slice labels |

### C2. Decisions O1 to O11

| Id | Decision | Applied in spec.md |
|----|----------|--------------------|
| O1 | Spec approval and planning proceed with v0.1.0 as a provisional, highest-priority design input. Spec approval does not ratify the constitution. | Design inputs; Human Decisions; Assumptions |
| O2 | Only `azure-*` branches are protected until other shared branches are verified by hand. | FR-018; OI-2 |
| O3 | The Analyst has an explicit allowlist of read-only commands, each approved by the developer. Output stays in chat. | FR-043 |
| O4 | Option 1: the developer saves the artifact first, then approves it. The developer-maintained `gates.md` is authoritative. The assistant prepares entries but never writes them. | FR-020, FR-021, FR-044 |
| O5 | `Investigate <KEY>` continues after G1. `Propose knowledge <KEY>` produces the knowledge proposals. | FR-001, FR-023; Stories 2 and 6 |
| O6 | The Implementer runs no commands in the first implementation slice. | FR-015, FR-016; Story 4; FC-04; SC-008 |
| O7 | The Phase 1 inventory and checksum baseline are deferred to a set-up step before implementation. No file list is invented. | FR-035; OI-3; FC-09; SC-009 |
| O8 | The replay requires: <ul><li>an isolated workspace;</li><li>a ground truth the Analyst cannot reach;</li><li>no knowledge, reference or index documents;</li><li>a fresh session.</li></ul> Detailed set-up is deferred to M4. | FR-040; FC-11; OI-4 |
| O9 | Three baseline trials, reported as median and range. SC-001 to SC-003 are strict. The developer records a go/no-go after M4. | FR-041; SC-001 to SC-003; SC-007; Delivery order |
| O10 | A separate `scope.md`, created and maintained by the developer. | FR-045; Gate table G4 |
| O11 | Reproducible command citations with the repository, fully qualified ref and full SHA. The developer saves output as evidence when required. | FR-026; Evidence section; SC-003 |

### C3. The four final resolutions (approved 2026-12-04)

1. Verification of the Implementer's preconditions is deferred to M7 (OI-7).
2. The cluster/division Variants example is replaced with a neutral example in `spec.md`. For the same reason, the example has also been removed from D10 in this file.
3. `selftest.sh` and `index.sh --write` are excluded from the Analyst's allowlist (FR-043).
4. The replay Analyst has no access to earlier session history or to memory tools (FR-040, FC-11).

### C4. How each Part B fix was applied

| Fix | Result |
|-----|--------|
| F1 | Applied: Story 4 header. |
| F2 | Applied as `scope.md` (O10, FR-045). The `tickets/README.md` row is left to the developer (OI-8). |
| F3 | Applied in FR-020 and the Gate Requirements preamble. |
| F4 | Applied in FR-024. |
| F5 | Applied in Story 5 and FR-023. |
| F6 | **Revised** under D4 and O4. `gates.md` is written only by the developer. The assistant's inability to write it is hard; its content is procedural. FC-13 covers the developer's audit. |
| F7 | Applied in FR-017 and FR-045. |
| F8 | Applied in FR-025 and SC-008. |
| F9 | Applied in FR-032, Repositories and `scope.md` exclusions. |
| F10 | **Partly deferred** (O7): the rule is in FR-035; the inventory and baseline are OI-3. |
| F11 | Applied as an edge case and an OI-8 follow-up. |
| F12 | Applied in FR-031, FR-034 and FR-040. Ground-truth location deferred to OI-4. |
| F13 | Applied in FC-08. |
| F14 | Applied: the table linking each failure condition to a validation scenario; scenarios 7 to 20. |
| F15 | **Revised** under D4. FR-046: the assistant prepares a failure entry and never writes it. |
| F16 | Applied in FC-11. |
| F17 | Applied in FR-041, with three trials (O9). |

### C5. Reported discrepancies and new findings

- **R1 to R3**: kept as reported discrepancies in spec.md's "Open Items and Reported Discrepancies" section. They are not resolved.
- **R4**: applied in the Human Decisions table, row "Approve this specification".
- **R5**: applied in Qualitative Outcomes, labelled as self-assessment.
- **R6**: applied in the Delivery order.
- **R7** (new): architecture section 5 has no command for producing findings. This spec requires `Investigate <KEY>`. Reported, not resolved.
- **R8** (new): Principle X says "proven", while the initial replay is a baseline without thresholds. Reported, not resolved.
- **New findings now covered in spec.md**:
  - FC-02 is limited to the assistant's own phases (D6, D7);
  - the "approval before saving" edge case and scenario;
  - SC-001 to SC-003 are strict even in the baseline;
  - FR-028 is tested outside the replay (validation scenario 20);
  - the replay must not include the real repositories.

### C6. Open items (deferred; not decided)

OI-1 to OI-8 are listed in spec.md under "Open Items and Reported Discrepancies":

| Id | Open item |
|----|-----------|
| OI-1 | Constitution ratification |
| OI-2 | Shared branches beyond `azure-*` |
| OI-3 | Phase 1 inventory and checksum baseline |
| OI-4 | Replay set-up details |
| OI-5 | Replay thresholds |
| OI-6 | Exact contents of the allowlist |
| OI-7 | Verification of the Implementer's preconditions |
| OI-8 | Follow-ups in files that only the developer changes |
