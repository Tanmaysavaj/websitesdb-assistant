# Planner

The agent definition is [planner.agent.md](../../.github/agents/planner.agent.md). The procedure is in
[websitesdb-plan](../../.github/skills/websitesdb-plan/SKILL.md). If this page and those files disagree,
**the files win**.

| | |
|--|--|
| **Select in the picker** | `planner` |
| **Handles** | `Plan <KEY>`, and the G3 and G4 decisions |
| **Configured tools** | `read`, `search` (no edit, no terminal) |
| **`disable-model-invocation`** | `true`: other agents cannot invoke it as a subagent |
| **Output** | `plan.md` (G3), including the proposed `scope.md` content, **shown in chat for you to save** |
| **Status** | **Implemented.** PV-5 (the Planner's platform check) was run on 2026-12-29 and is recorded as **not complete**: the no-edit and no-command limits are therefore **configured but not verified as hard**. Behaviour **Not validated** on a ticket. |

> `tasks.md` says T052 (the platform checks, including PV-5) comes **before any use of the Planner**, and T052 is still open.
> Until PV-5 is closed, use the Planner for rehearsal only. See [Validation status](../testing/validation-status.md#pv-5-planner-not-complete).

## Purpose

Turn **approved** Analyst findings into an implementation plan that the Implementer can follow without guessing.
The Planner does not investigate the ticket again, implement, review or validate.

## What it does

1. **Preconditions.** The same five commands as the Analyst (`ticket.sh key`, `ticket.sh check`, `gates.sh version <KEY> ticket.md`, `fingerprint.sh`, `gates.sh status`). It refuses if the ticket is missing, mismatched or unconfigured, or if G1 or G2 is missing or invalid.
2. **Reads the evidence.** Only after `gates.sh status` shows G1 and G2 valid, it reads the saved `interpretation.md` and `investigation.md`. It reuses finding ids `F-n` and evidence ids `E-n` as they stand.
3. **Plans.** It presents `plan.md` with:
   - recommended changes by repository and file, each a step `P-n` that cites at least one finding `F-n`;
   - dependencies and order of execution;
   - API and frontend contract and caller compatibility;
   - configuration and infrastructure changes (or `none indicated`, with the coverage reason);
   - release and deployment order, with reasons;
   - risks, assumptions and questions, each marked **blocking** or non-blocking;
   - every acceptance criterion mapped to a suggested validation;
   - expected knowledge impact, and an effort summary for any re-checks;
   - the **proposed `scope.md`**: only the planned repositories, exact relative paths, the working branch, the exclusions, `allowed commands: none` and `Git: never`.
4. **End check.** It asks for `fingerprint.sh` again. A difference from the start is `WORKFLOW STOPPED (FR-025)`.
5. **Gate stop (G3).** It asks you to save `plan.md` and send `approve G3 <KEY>` (or `reject` or `revise`), then stops.
6. **Scope decision (G4).** After G3 is recorded, it tells you to save the proposed scope as `scope.md`, complete its `plan_sha256` and `prerequisites` lines, and send `approve G4 <KEY>`. G3 never implies G4.
7. **Hand-off.** After G4 is recorded, it tells you to select `implementer` and send `Implement <KEY>`. It starts nothing.

### What it checks before it drafts a G4 decision

It drafts the entry only when all of these hold. If any does not, it reports the reason and the exact next action.

1. G1, G2 and G3 are valid and no repository has drifted.
2. The ticket is not in replay mode.
3. `scope.md` follows the output-contract format, the developer has completed `prerequisites`, and `plan_sha256` equals the `artifact_sha256` of the latest G3 entry.
4. Every path in `scope.md` appears in the plan. A **narrower** scope is acceptable. A **wider** scope needs `revise G3`.
5. No path is excluded, in the toolkit or in the ticket folder.
6. No blocking question is unresolved.
7. Each repository's current branch matches `scope.md`, and the branch is not `azure-*`.
8. The in-scope paths are clean.

The full text is in [gate-protocol.md](../../.github/assistant/gate-protocol.md).

## Inputs and outputs

| Input | Source |
|-------|--------|
| Valid G1 and G2 | `gates.sh status` output you paste |
| `ticket.md`, `interpretation.md`, `investigation.md` | You save them in the ticket folder |
| Locations cited by findings | Re-read with `read` and `search` |
| `scope.md` with `plan_sha256` and `prerequisites` completed (for G4) | You, from the Planner's proposal |

| Output | Format |
|--------|--------|
| `plan.md` | Common header, plan body, five literal sections, `fingerprint_end`. See [output-contract.md](../../.github/assistant/output-contract.md). |
| Proposed `scope.md` | Inside `plan.md`. The format is shown under [Scope file](../user-guide/jira-workflow.md#the-scopemd-file). |
| Draft `gates.md` entries | Shown in a fenced block. You append them. |

## Allowed and not allowed

| Allowed | Not allowed |
|---------|-------------|
| Read the saved artifacts and re-read a location a finding already cites, at the ref it cites | Open new areas, run new discovery searches, re-derive established findings or upgrade a `likely` finding to `confirmed` |
| Propose a scope | Authorize a scope, or widen it after approval |
| Record a `[blocking]` question when evidence is missing, contradictory or wrong | Fill a gap with an assumption or present an unsupported file as a planned change |
| Suggest how each acceptance criterion could be validated | Name commands for the Implementer to run (the developer runs all tests) |
| List files to delete or rename as **developer actions** | Put a delete, a rename, a wildcard or a folder in the scope |
| Propose commands from the approved list, for preconditions, gate drafts and re-checks of cited locations | Create or edit any file, execute any command, perform Git operations |
| Refuse an action it does not own | Investigate afresh, implement, review, validate or propose knowledge updates; use Jira tools; invoke or switch to another agent |

## Commands it may propose

The same families, A1 to A15, as the Analyst (see [Analyst](./analyst.md#commands-it-may-propose)), but **only** for preconditions,
gate drafts and re-checks of locations a finding already cites. It does not have A16 (`preflight.sh`), which is the Analyst's only. The same never-allowed list applies.

## Handing off and refusals

- **Missing evidence.** The Planner records a `[blocking]` question and tells you to select `analyst` and send `revise G2 <KEY>: <what is missing>`. After G2 is re-approved, G3 and G4 must be recorded again, in order.
- **`Investigate <KEY>`, G1 or G2:** refuses and names `analyst`.
- **`Implement <KEY>`:** refuses and names `implementer`.
- **`Review`, `Validate`, `Propose knowledge`, G5, G6:** refuses, as not delivered.
- **G3 already valid:** it regenerates nothing and goes to the G4 decision.

## Controls and their status

| Control | Type | Status |
|---------|------|--------|
| No file creation or editing | Configured (tool list is `read` and `search`) | **Not verified** as hard. PV-5 is **not complete**: on 2026-12-29 the Planner refused, and the session record and scratch files show no edit, but the confirmation in the agent debug logs that the check requires is outstanding |
| No command execution | Configured | **Not verified** as hard. Same: the Planner refused and no file was created, but the debug-log confirmation is outstanding |
| Stops at G3, and G4 is a separate decision | Procedural | Not hard |
| Cannot be invoked by another agent | Configured (`disable-model-invocation: true`) | Observed in the definition only |
| Start and end fingerprints | Detective | Cover the three application repositories only |
| Memory off | Developer-confirmed (HD-P3); PV-4 PASS (2026-12-29, run with the Analyst) | Verified for the recorded configuration. Not re-run with the Planner |

The Planner's tool list was read at PV-3, which is a configuration check. The runtime observations of PV-5 are partial, as described above. The Planner's two refusals of the wrong-agent commands (`Investigate`, `Implement`) were met in that run.
