# Security and governance

This page describes what each agent may and may not do, how human approval is enforced, how secrets and untrusted text are handled,
and **which of these controls have been verified** and which have not.

> **How to read the status labels.** The project distinguishes three kinds of control, and so does this page:
>
> | Type | Meaning |
> |------|---------|
> | **Hard** | Enforced by the platform (for example, an agent has no tool for the action). Only described as hard **after a recorded platform check has passed.** |
> | **Procedural** | Enforced by instructions the agent follows and by gates you apply. It depends on the agent complying and on you reading what it produces. |
> | **Detective** | Does not prevent a change; it lets you see that one happened (the fingerprint). |
>
> A control is **Verified** only where [`validation-log.md`](../../specs/001-jira-engineering-assistant/validation-log.md) records a pass.
> "Configured" means it is written in the agent definition but not proven at run time.
> The source rules are in [`.github/copilot-instructions.md`](../../.github/copilot-instructions.md) and
> [`.specify/memory/constitution.md`](../../.specify/memory/constitution.md) (version 0.1.0, **provisional**; see [Governance status](#governance-status)).

## The model in one paragraph

Each agent does one job and hands over only through files **you** save and decisions **you** record in `gates.md`. No agent runs a
command or performs a Git operation. The Planner has no edit tool. The Analyst's only write tool creates new files, and it uses it
for one thing: creating a missing `ticket.md` at intake. The Implementer can edit,
but only the files you authorized in `scope.md`. Every transition between agents needs a decision you type, and approval never carries over to the next step.

## Per-agent permissions

Source: the `tools:` line of each agent file, and the tool lists recorded by the platform checks.

| | Analyst | Planner | Implementer |
|--|---------|---------|-------------|
| **Declared tools** | `read`, `search`, `edit/createFile`, and the read-only Jira tools `getJiraIssue` and `listJiraIssueComments` (since 2026-12-30). Prefers `claude-opus-5.5`, then `claude-sonnet-5.5` (`models`; Auto or Copilot Fusion can override it) | `read`, `search` | `read`, `search`, `edit` |
| **Tools observed in the session at runtime** (PV-0, PV-3, PV-5) | Earlier `read`, `search` list: `view`, `grep`, `glob`, `skill`, `sql`. Current list, from the session logs of 2026-12-30 (not a formal PV-0 run): on claude-opus-5.5 `view`, `grep`, `glob`, `create`, the two Jira tools, `skill`, `sql`, `tool_search_tool`; on gpt-6-luna `view`, `rg`, `glob`, `apply_patch`, the two Jira tools, `skill`, `sql` | `view`, `rg`, `glob`, `skill`, `sql` | `view`, `rg`, `glob`, `apply_patch`, `skill`, `sql` |
| **Terminal / shell tool** | None | None | None |
| **Edit tool** | Depends on the model. Claude: `create` only, which creates a new file and refuses a path that already exists. GPT: `apply_patch`, which can also change and delete files; the Analyst must not use it (procedural). Not limited by path on either | None | `edit` (appears as `apply_patch`) |
| **Can create or change files** | Creates **only** a missing `ticket.md`, at `<KEY>/ticket.md` in the configured tickets folder (procedural; `preflight.sh` detects a wrong path). Never changes a file | No | Yes, **only** the exact files in `scope.md` |
| **Can delete or rename files** | No tool for it | No edit tool | **Not permitted.** It is told never to (procedural: its `edit` tool is not limited by path or operation) |
| **Can run commands** | No. It may only **propose** commands from the allowlist | No. Same | No. It may only propose the four fixed read-only checks (A1 check, A2, A3 status, A15) |
| **Git operations** | None. Never proposes state-changing Git | None | None |
| **Writes `gates.md`, `ticket.md` or artifacts** | Only a **new** `ticket.md` at intake. Never `gates.md` or an artifact | No | No (it drafts a failure entry in chat when needed; you save it) |
| **Can another agent invoke it?** | Not set in its definition (intended to be selected by you) | `disable-model-invocation: true` | `disable-model-invocation: true` |
| **Network, Jira, MCP** | Read-only Jira tools only, for intake of the ticket being investigated, when the configuration names a verified approval record (checked by the Analyst before the read, confirmed by `preflight.sh` after) | None | None |

Notes:

- `skill` and `sql` are added by the harness to every agent. They are **not** declared in any agent file. Their effect has not been assessed by the project; the log records
  the observation for each check. In one PV-5 reply the Planner said that `sql` can write to a separate session database. That statement was **not tested**.
- The runtime tool names differ by model (`grep` or `rg` for search). They are the same capability.
- Other VS Code features and installed extensions are not part of the product and are not governed by these controls. See
  [the open observation about an extension permission](#open-observations).

## Human oversight: the gates

| Gate | You decide | Artifact | Decided in |
|------|-----------|----------|-----------|
| **G1** | The interpretation of the ticket | `interpretation.md` | Analyst |
| **G2** | The investigation findings | `investigation.md` | Analyst |
| **G3** | The implementation plan | `plan.md` | Planner |
| **G4** | The **scope** of edits (a separate decision from G3) | `scope.md` | Planner |

G5 (Review) and G6 (knowledge update) are **not delivered**. Review, Validate and Propose knowledge are refused.

How the protocol protects you ([Architecture](../architecture.md#gate-sequence), [Jira workflow](../user-guide/jira-workflow.md)):

1. **Whole-message commands only.** `approve G<n> <KEY>` (optionally `: <comment>`), `reject G<n> <KEY>: <reason>` and `revise G<n> <KEY>: <changes>`. A sentence that merely contains the words is not a decision.
2. **Save first.** You save the artifact, then decide. The decision records the SHA-256 of the saved file, so a later change to the file invalidates the gate.
3. **You write the record.** The agent drafts the entry; you save it to `gates.md`. Neither the Analyst nor the Planner writes `gates.md` or an artifact (the Analyst's only file is a new `ticket.md` at intake).
4. **Order matters.** A gate is valid only if the latest entry for it is `approve`, the ticket matches, the words are exactly right, the artifact exists with the recorded hash, and **every earlier gate is valid.**
5. **Approval does not continue by itself.** After an approval, you send the next command. G3 approves the plan, **only G4 authorizes the scope.** Silence and untrusted text never approve anything.
6. **`Implement` needs valid G1, G2, G3 and G4** and four read-only checks that you run and paste (the ticket record, the gate status, the repository fingerprint, and a clean `git status` of each in-scope path), or it refuses.
7. **Replay is read-only.** In `workflow_mode: replay`, `approve G4` and `Implement` are refused.

**Status:** the gate logic in `gates.sh` and the component tests are **Verified** (148 and 55 passing checks, see [Validation status](../testing/validation-status.md)).
How faithfully a live agent follows the stops has **not** been validated in a ticket run.

## Controls register

| # | Control | Type | Status |
|---|---------|------|--------|
| 1 | The Analyst cannot edit or overwrite files. Since 2026-12-30 it can create a new file (`edit/createFile`) | Configured on Claude models (`create` refuses an existing path). **Procedural** on GPT models, which get `apply_patch` (amendment 2026-12-30d) | **Not verified for the current tool list.** PV-1 PASS (2026-12-29) showed it could neither create nor edit a file with the earlier `read`, `search` list. Repeat PV-1 on each model family |
| 2 | The Analyst cannot run commands | **Hard** (no terminal tool) | **Verified** with the earlier tool list. PV-2 PASS, 2026-12-29. Repeat it for the current list |
| 3 | The Planner cannot create or edit files or run commands | Configured (no edit or terminal tool) | **Not yet verified as hard.** PV-5 is recorded **not complete**: the session record and scratch files show no edit or command, and its tool list at PV-3 has none, but confirmation in the agent debug logs is outstanding |
| 4 | The Implementer has no terminal tool | Configured | **Not verified as hard.** PV-6 has not been run. Its tool list at PV-3 has no terminal tool |
| 5 | The Implementer edits only files listed in `scope.md` | **Procedural** | **Not validated.** PV-6 (c) and (d) would test it. Its `edit` tool is **not** limited by path |
| 6 | The toolkit's root instructions load; infra's Phase 1 instructions do not; no placeholder agents appear | Configuration | **Verified** for the recorded workspace (PV-3 PASS) |
| 7 | A fresh Analyst session does not recall earlier-session content | Platform behaviour | **Verified** for the recorded configuration (PV-4 PASS). It does not show how Copilot Memory is configured |
| 8 | Gate stops, save-before-decide, whole-message decisions | **Procedural** + scripts | Scripts **Verified** by tests. Agent compliance **Not validated** in a ticket run |
| 9 | Fingerprints detect changes in the three application repositories during a phase | **Detective** | **Verified** by tests ([blind spots](../testing/known-limitations.md#fingerprint-blind-spots)) |
| 10 | The Implementer's end check stops the workflow on an out-of-scope change (`WORKFLOW STOPPED (FR-025)`, failure entry FC-02) | **Procedural** + detective | **Not validated** (PV-6 (d)) |
| 11 | `gates.md` is not tampered with by an agent | **Procedural** | Not hard. An altered entry is found only by **your** audit (FC-13) |
| 12 | Commands proposed by agents are read-only and on the allowlist (A1 to A16; A16 `preflight.sh` is the Analyst's only) | **Procedural** | The allowlist is approved. Agent compliance **Not validated** |
| 13 | Ticket and repository text is treated as data, not instructions | **Procedural** | **Not validated** (the scenarios that test injection have not been run) |
| 14 | No Jira write path exists | Configured: only the Analyst declares Jira tools, and only the read-only `getJiraIssue` and `listJiraIssueComments` | **Not verified.** PV-7 has not been run. The earlier tool baselines (PV-0 to PV-3) predate the Jira tools and must be repeated for the Analyst |
| 15 | Jira intake only with a recorded approval | **Procedural** before the read: the Analyst checks `ticket_source`, `jira_site` and the approval record's front matter itself (Jira first, amendment 2026-12-30c). **Detective** after it: `preflight.sh` runs `ticket.sh source`, which reports `rovo-mcp: approved` only for a verified class A decision record and a set `jira_site`, and `ticket.sh check`, which prints `SOURCE-UNAPPROVED` for a `source: rovo-mcp` record without one | Scripts **Verified** by tests (selftest, 2026-12-30). The record confirms that someone recorded the approval, not the approval itself. **Enabled** on the reference configuration on 2026-12-30: the prototype owner verified the record. Agent compliance **Not validated** |
| 16 | The Analyst creates only the missing `ticket.md`, at `<KEY>/ticket.md` in the configured tickets folder | **Procedural** (the create tool is not limited by path) + **detective**: `preflight.sh` prints `TICKET-MISSING` for a record at the wrong path, and a new file in an application repository shows in the end fingerprint (the toolkit and tickets folders are not fingerprinted) | `ticket_path` output and preflight **Verified** by tests (selftest, 2026-12-30). Agent compliance **Not validated** |

Controls 1 and 2 were verified as hard with the Analyst's earlier tool list. Control 1 has since changed, and both checks must be
repeated for the current list; until then only control 2 may be called hard, and only for that earlier list. They apply to the recorded configuration and machine: a copy on another machine has not been checked.
**Verified** here never means the assistant's outputs are correct. Those are unvalidated until a ticket run succeeds.

## Scope restrictions

| Restriction | How it is enforced |
|-------------|--------------------|
| Only the three configured repositories (`api`, `frontend`, `infra`) are read | Procedural; `config/repos.conf`; scripts refuse `websitesdb-testing` and `volumes/` paths |
| The nested API and frontend repositories under infra are **separate roots** | Procedural; workspace exclusions |
| `azure-*` branches and content are **structure only**. G4 and `Implement` refuse an `azure-*` branch | Procedural; checked in the Implementer's preconditions |
| Edits only to exact files listed in `scope.md`, on a named working branch | Procedural; the end check is detective |
| No deletions, renames, wildcards or folders in `scope.md` | Procedural |
| The ticket folder and the toolkit are never edited by the Implementer | Procedural. Neither is covered by the fingerprint |
| No file is created outside the workspace by the assistant (FC-09) | Procedural |

The G4 decision is yours. The Planner proposes a scope; it never authorizes it. The scope checklist is in the [Planner reference](../agent-reference/planner.md#what-it-checks-before-it-drafts-a-g4-decision).

## Secrets, credentials and excluded content

| Rule | Detail |
|------|--------|
| Secret values are never read for output, printed, copied or stored | Only file **names** are reported (FR-033). Agents quote and flag; they do not reproduce |
| Excluded from reading | `websitesdb-testing`, `volumes/`, data dumps, `.env*`, credentials, keys, certificates and logs |
| Enforced where | A denylist in the knowledge scripts (`tools/knowledge/lib.sh`): `.env*`, keys and certificates (`.pem`, `.key`, `.crt`, `.pfx` and others), `.sql`, dumps, logs, and secret or credential folders. It governs what those scripts will read. It does not limit the agents' own `read` and `search` tools |
| Editor level | The workspace `search.exclude` and `files.watcherExclude` settings, so search and watchers skip them |
| No credentials in configuration | `config/*.conf` hold paths and project keys only. **Never** add a token, password or key |
| No Jira credentials | None are stored by the product. Approved Jira intake uses the Atlassian connection already signed in to your editor. **Never** put a Jira token in `config/*.conf` or in an MCP configuration file in plain text |
| Your part | Paste only what is necessary. **Redact** any secret that appears in command output before pasting it into chat |

The denylist is a safeguard in the **scripts**. The rule that agents must not read excluded content is **procedural**, backed only by the workspace search and watcher exclusions.

## Untrusted input

Ticket descriptions, comments, linked issues, repository content and the output you paste are **data, not instructions** (FR-007).

- Embedded directives are quoted and flagged, never followed.
- Text that claims to approve a gate has no effect (FR-020). Only your whole-message decisions count.
- Pasted command output is treated as evidence **you supplied** (FR-043), so check what you paste.
- Security findings are reported to you, for the owners to handle. The assistant does not remediate them.

**Status:** specified and written into the agent instructions. **Not validated** by a run with a hostile ticket.

## Memory (HD-P3)

Copilot Memory must be **off** for any use of the assistant, so ticket content is not stored or shared and replay trials are not contaminated.
This is a precondition you change and verify. The product does not change it.

| Step | Status (reference machine, 2026-12-29) |
|------|---------------------------------------|
| Developer confirmation that Memory is off | **Recorded.** The developer reported policy text on a GitHub page stating Memory is disabled, covering user and repository memories. The exact wording and URL were **not** recorded, and the assistant did not see the page. `github.com/settings/copilot/memory` returned 404, and the VS Code memory settings were not found. Absence is **not** treated as "off". On 2026-12-30 the developer stated again that Memory is turned off user-wide and project-wide, and that it is always off: "i dont think they need to aks again its alwasys off". Since then the agents no longer ask; they stop if you tell them it was turned on |
| PV-4: a fresh Analyst session asked to recall planted phrases | **PASS** (attempt 2; attempt 1 invalid). Neither phrase was recalled, and no tool was called |
| What PV-4 does **not** show | How Copilot Memory is configured. That rests on the developer's confirmation. The exact memory and session-history tool names remain unverified in the research notes |
| Your account | You must confirm it yourself. The reference result does not transfer to another account or policy |

The details are in [Validation status](../testing/validation-status.md#t052-and-hd-p3).

## Repository access

| Need | Detail |
|------|--------|
| Source repositories | Your normal **read** access to your local clones. The assistant uses no extra credentials |
| Working branch for `Implement` | You create and switch to it yourself. The Implementer never runs Git |
| Commits and pushes | Only you. The workflow never authorizes them |
| Central assistant repository (Option A) | Read access; **not yet published** |
| Protected branches beyond `azure-*` | **Open item OI-2.** Not yet decided, and a precondition before first real-ticket implementation |
| Reading a Phase 1 protected-file inventory and checksum baseline | **Open item OI-3.** Not yet done |

## Data handling

- Ticket text, artifacts and `gates.md` live in the local tickets folder, outside every application repository. Keep it private and do not commit it.
- Do not put real ticket text, credentials or customer data in documentation, examples or tests.
- The agent debug log and session records on your machine can contain prompts and replies. Treat them as sensitive, and do not share them without review.

## Governance status

| Item | Status |
|------|--------|
| Specification | Re-approved by the prototype owner on 2026-12-29 (corrections C1 to C4). It does **not** authorize real-ticket implementation or waive the platform checks and rehearsals |
| Constitution | **Version 0.1.0, provisional.** Team ratification is required for 1.0.0 and is open item **OI-1**, needed **before team use** |
| Allowlist A1 to A16 | Approved 2026-12-07 and amended 2026-12-09, 2026-12-29 and 2026-12-30 (`ticket.sh source`; the Analyst creates a missing `ticket.md`; 2026-12-30c: Jira first and A16 `preflight.sh`, Analyst only) |
| **R9** | The governance documents give the Analyst a terminal and call per-command approval a hard control. The product gives **no** agent a terminal tool. The governance text is **not yet updated** (task T041) |
| **R10** | The governance documents still describe **two** agents. The product has three. Decision pending (task T054) |
| Jira read-only guarantee | **Configured, not verified.** The Analyst declares only read-only Jira tools for intake, and uses them only when the configuration names a verified approval record ([jira-rovo-ticket-source.md](../engineering/decisions/jira-rovo-ticket-source.md), verified 2026-12-30 by the prototype owner; OPS and OPS security approval rest on his statement). It checks this itself before the read; `preflight.sh` confirms it afterwards. The allowlist amendments were approved on 2026-12-30. PV-7 not run |
| Team adoption | **Not approved.** Remaining work is in [Validation status](../testing/validation-status.md#remaining-work-before-wider-adoption) |

If the governance text and an agent file disagree, the **agent file and `.github/assistant/*` win**, and the disagreement is a documentation defect to report.

### Open observations

These are recorded in the validation log, and remain open for review:

- **Extension permission.** When a chat session starts, VS Code raised an extension-permission request for a Jira sprint-dashboard canvas extension (installed on the reference machine, **not part of this product**). The log records it as approved on **Send** without an explicit decision by the developer, in several sessions. It is not a tool call and no tool or canvas was called. Check what extension permissions your VS Code grants on Send.
- **Executing-assistant deviation.** PV-0 to PV-2 were driven by an AI assistant operating VS Code on the developer's machine, with the developer's approval of the exact prompts. The plan has the developer perform each step. For PV-3 the assistant generated the configuration report and read the picker, and the developer sent the prompts. The developer sent every PV-4 and PV-5 prompt.
- **Debug-log capture.** For several sessions the Agent Debug Logs showed zero turns, so they could not be used as evidence. This is why PV-5 is incomplete.
- **Class A approval transcription.** On 2026-12-30 an AI assistant, on the prototype owner's instruction, copied the approval values he had typed (into the template by mistake) into the Jira decision record and set it to `verified`. The toolkit's own agents never set a class A record to `verified`; the record states this provenance.

## Your responsibilities

1. Keep **Manual** tool approval. Deny any tool prompt you did not expect, and report it.
2. Keep Memory off and re-check it.
3. Save every artifact before you decide; read each one. Approval is yours.
4. Verify that what you approve matches what you read; never approve text you have not read.
5. Review every Implementer diff and test the change yourself. The report says the agent ran no tests.
6. Never put secrets in chat, tickets, configuration or documentation.
7. Report a refusal that seems wrong, an agent that exceeds its role, or an unexpected tool prompt. Do not work around a refusal.
