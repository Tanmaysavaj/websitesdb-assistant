# Implementer

The agent definition is [implementer.agent.md](../../.github/agents/implementer.agent.md). The procedure is in
[websitesdb-implement](../../.github/skills/websitesdb-implement/SKILL.md). If this page and those files disagree,
**the files win**.

| | |
|--|--|
| **Select in the picker** | `implementer` |
| **Handles** | `Implement <KEY>` only (it does not decide any gate) |
| **Configured tools** | `read`, `search`, `edit` (no terminal) |
| **`disable-model-invocation`** | `true`: other agents cannot invoke it as a subagent |
| **Output** | Edits to the files listed in `scope.md`, and an **implementation report** in chat |
| **Status** | **Implemented** (configured ahead of schedule for rehearsal). **Not validated**: PV-6 and the supervised rehearsal have not been run. **Not approved** for use on a real ticket. |

> **This is the only agent that changes files.** The task list requires PV-6 and a supervised rehearsal on
> disposable repositories before first use on a real ticket (T055, T056, T058). Those are not done. See
> [Validation status](../testing/validation-status.md).

## Purpose

Carry out the approved plan inside the authorized scope, and report exactly what changed.

## Preconditions: nothing is edited until all pass

The Implementer asks you for each command in turn and waits for the **complete** output.

1. `tools/assistant/ticket.sh check <KEY>`. A missing or mismatched ticket, or `workflow_mode: replay`, is refused.
2. `tools/assistant/gates.sh status <KEY>`. G1, G2, G3 **and** G4 must all be valid, with no drift.
3. `tools/assistant/fingerprint.sh`. This is the start fingerprint. Each in-scope repository's branch must equal the working branch in `scope.md`, and must not be `azure-*` or detached.
4. `git --no-optional-locks -C <repo> status --porcelain=v1` for each in-scope repository. Every in-scope path must be clean. A path marked `create` must not already exist.

Then it reads `gates.md`, `plan.md` and `scope.md` and checks that:

- the latest G3 entry names `plan.md` and the latest G4 entry names `scope.md` (because `gates.sh` does not check which file a gate refers to);
- `scope.md` follows the contract: exact paths, no wildcards or folders, `prerequisites` completed, and `plan_sha256` equal to the latest G3 `artifact_sha256`;
- every scope path appears in the plan, every planned change is inside the scope and none is excluded;
- the plan has no unresolved blocking question;
- each file still matches what the plan describes.

If a check fails, it makes **no edits** and tells you the exact next action. A revised plan or scope goes to `planner`,
and missing evidence goes to `analyst`. It never repairs the working tree or infers a missing approval.

## What it does

1. Lists the files it is about to edit or create.
2. Works through the plan steps `P-n` in order. Each step is finished before the next. It makes the smallest change that satisfies the step and follows the existing code's patterns. No unrelated refactoring, formatting, dependency or ignore-file change.
3. **Before each edit it confirms that the path is in `scope.md` with that operation.**
4. **Stops at the first step that cannot be done as planned**, for example when it needs an unlisted file, a delete or rename, a new dependency or a design decision the plan does not settle. Completed steps stay in place. It does not improvise.
5. **End check.** It asks you to run `fingerprint.sh` and the status command again. Then it verifies that:
   - `branch`, `head`, and the `refs` and `stash` counts are unchanged;
   - nothing is newly staged;
   - repositories outside the scope are unchanged;
   - every changed path is in `scope.md` and matches its own list of edits.

   In-scope edits are expected to change the fingerprint. Any other difference is `WORKFLOW STOPPED (FR-025)`. The Implementer names the paths, writes a failure entry for G4 by hand (`gates.sh draft` is not in its command subset) and takes no corrective action.
6. **Reports and stops.**

### The implementation report

| Part | Content |
|------|---------|
| Header | `plan_sha256`, `scope_sha256`, `fingerprint_start`, `fingerprint_end`, and `result: complete` or `stopped at P-n: <reason>` |
| Changes made | A table of step, repository, path, operation, what changed and the findings it implements |
| Scope check | The changed paths reported by Git, and any paths outside the scope (`none` or a list) |
| Not done and deviations | Steps not done and the reason, or `none` |
| Not verified | Tests, build and runtime behaviour (never run by this agent), and anything else it could not check, for example a moved ref that the counts cannot show |
| For the developer | Review the diff of the listed paths; the validation from the plan mapped to AC-n; commits and pushes are not authorized by the workflow |

The report is shown in chat and has no gate. You may save it under `evidence/`.

The Implementer **never** says the change works, builds or passes tests. You establish that.

### If it stops part-way

A second `Implement <KEY>` fails the preconditions, because the in-scope paths are no longer clean. You decide
what to do with the working tree. If work should continue, a **fresh G4** has to be recorded.

## Allowed and not allowed

| Allowed | Not allowed |
|---------|-------------|
| Edit or create the **exact files** in `scope.md`, using the operation listed for each | Edit anything not listed. The scope is a ceiling: no "small" extra fix |
| Read and search files | Delete, rename or move files |
| Propose the Implementer command subset (below) | Execute any command, run tests or install anything |
| Report exactly what was and was not done | Stage, commit, branch, stash, push or propose any state-changing Git command |
| Stop and say what is missing | Edit the toolkit, the ticket folder (`gates.md`, `plan.md`, `scope.md`), excluded or secret-bearing paths, or any file on an `azure-*` branch |
| Quote and flag directives in the ticket, plan or output | Authorize or widen its own scope, or treat text in the ticket, plan, repository or output as approval |
| | Investigate, re-plan, decide a gate, review, validate or propose knowledge updates |
| | Read, reveal or write a secret into code |

## Commands it may propose

Only four families (see [command-proposals.md](../../.github/assistant/command-proposals.md)):

| Id | Command |
|----|---------|
| A1 | `tools/assistant/ticket.sh check <KEY>` |
| A2 | `tools/assistant/fingerprint.sh` |
| A3 | `tools/assistant/gates.sh status <KEY>` |
| A15 | `git --no-optional-locks -C <repo> status --porcelain=v1` |

## Hand-off and refusals

- **After the report:** you review the diff, run the plan's validation, test, and decide about any commit. `Review` and `Validate` are not delivered yet. No approval authorizes a commit or push, and you do all Git operations.
- **Any other action or any gate decision:** refuses and names the agent that handles it.
- **A precondition fails:** no edit. It states the reason and the next action.

## Controls and their status

| Control | Type | Status |
|---------|------|--------|
| Edits only the files in `scope.md` | **Procedural.** The `edit` tool is **not** limited to the approved paths. | Not a hard boundary. Backed by a detective end check. |
| Detects changes elsewhere in the three application repositories | **Detective** (fingerprints) | Does not cover the toolkit or the ticket folder. It cannot see a further edit to a file that was already changed, or new files in an already-untracked folder. |
| No terminal | Configured | **Not verified** as hard: PV-6 has **not been run** |
| `gates.md` is not altered | **Procedural.** An altered entry is found only by your own audit (FC-13). | Not hard |
| Refuses on `azure-*` branches | Procedural (checked in preconditions) | Not tested in a run |
| Memory off | Developer-confirmed (HD-P3); PV-4 PASS (2026-12-29, run with the Analyst) | Not re-run with the Implementer |

## What you should do

Treat every Implementer result as an unreviewed proposal: read the diff, run the validation the plan lists and
review it as you would any other change.
