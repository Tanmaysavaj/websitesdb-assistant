# Known limitations

[Documentation home](../README.md) › Testing › Known limitations

This page lists the limits, gaps and open questions that are recorded in the project today. Each item says whether it is a **limit of the design**, a **gap in validation**, or a **documentation or governance discrepancy**.

It does not list every possible failure. It lists what the project's own records identify. Absence from this list is not evidence that something works. See [Validation status](validation-status.md) for what has been tested.

## Product status

| Limitation | Type | Detail |
|---|---|---|
| **No agent has completed a workflow** | Validation gap | No fixture, rehearsal or real-ticket run is recorded. The quality of an Analyst finding, a Planner plan or an Implementer change is unmeasured |
| **Not ready for team use** | Validation gap | See [Remaining work before wider adoption](validation-status.md#remaining-work-before-wider-adoption) |
| **The constitution is provisional** | Governance | Version 0.1.0 needs ratification (OI-1) before team use |
| **The spec approval is narrow** | Governance | It does not authorize real-ticket implementation and does not waive the platform checks |
| **Human review is always required** | Design | The assistant produces drafts. The developer saves artifacts, records decisions, runs commands, reviews the diff and runs the tests |

## Features that do not exist yet

| Not available | Detail |
|---|---|
| **An end-to-end Jira run** | Read-only Jira intake is **enabled** on the reference configuration (2026-12-30), but no ticket has been fetched by the Analyst yet and PV-7 is not run. Paste intake and writing `ticket.md` yourself always work ([Configuration](../administration/configuration.md#enabling-jira-intake)) |
| **Review and Validate (G5)** | Refused as "not delivered" |
| **Propose knowledge (G6)** | Refused as "not delivered" |
| **Automatic commits, pushes or pull requests** | No agent does Git operations. No approval authorizes a commit or push |
| **An installer, a plugin or a published central repository** | The installer and the plugin are planned. The central repository exists on GitHub at `https://github.com/Tanmaysavaj/websitesdb-assistant.git`, but the initial project push is still pending, so a clone is empty. See the [roadmap](../roadmap.md) |
| **A configuration override layer** | In Option A, `toolkit/config/*.conf` are not tracked (`.gitignore`), so a pull neither conflicts with them nor updates them. New or changed keys in the tracked `.conf.example` files must be merged by hand. The workspace file is tracked, so local edits to its repository paths can conflict with a pull |
| **A single-repository install** | The design assumes the api, frontend and infra repositories together |

## Controls that are not verified hard

The full list is in the [controls register](../administration/security-and-governance.md#controls-register). The limits that matter most:

| Limit | Status |
|---|---|
| The Planner has no edit or terminal tool | **Configured.** PV-5 is not complete (a debug-log confirmation is outstanding) |
| The Implementer has no terminal tool | **Configured.** PV-6 is not run |
| No agent writes to Jira; the Analyst reads only the ticket under investigation | **Configured.** PV-7 is not run. The connector itself also offers write tools; only the tool list keeps them from the agents |
| Jira intake is used only with a recorded approval | **Procedural.** Since 2026-12-30 (Jira first) the Analyst checks the configuration and the record's front matter itself before the read; the full script check runs afterwards in `preflight.sh`, which **detects** a `source: rovo-mcp` record without approval (`SOURCE-UNAPPROVED`) but cannot undo the read. `ticket.sh source` checks the form of the class A record (structure, `status: verified`, approver, date). It cannot tell whether the approval was really given, and its `approved_by` placeholder check is a heuristic (a made-up value such as `XXX` passes). Only a human sets `status: verified`. On the reference configuration, OPS and OPS security approval rest on the prototype owner's statement; no separate approval ticket is recorded |
| The Analyst creates only the missing `ticket.md` | **Procedural.** On Claude models `edit/createFile` provides `create`, which refuses a path that already exists. On GPT models it provides `apply_patch`, which can change and delete any file; the Analyst must not use it, and the agent file's Claude preference can be overridden by Auto or Copilot Fusion (amendment 2026-12-30d). Neither tool is limited by path. `preflight.sh` reports `TICKET-MISSING` when the record is not at `<tickets_dir>/<KEY>/ticket.md`. A stray or changed file in an application repository shows in the end fingerprint; one in the toolkit or tickets folders does not. PV-1 must be repeated on each model family |
| The Implementer edits only the files in `scope.md` | **Procedural.** Its `edit` tool is not limited by path or operation. A change outside scope is found by the end fingerprint (application repositories only) and by your diff review |
| Gate stops, refusals and "do not start the next phase" | **Procedural.** They are instructions to the model |
| The agents' `read` and `search` tools are not limited to non-secret files | **Procedural.** The excluded-content rule is an instruction. The denylist protects only what the scripts read |
| `skill` and `sql` are available to every agent | The harness adds them. They are not declared in any agent file. A Planner reply remarked that `sql` can write to a separate session database. This was **not tested** |
| Memory is off | Confirmed by the developer for their own account, and restated on 2026-12-30 as always off; since then the agents no longer ask. The exact wording and URL were not recorded, and the debug-log reading is incomplete. Each developer must confirm their own account |
| A hard claim for the Analyst | Applies only to the recorded configuration and machine (PV-1, PV-2), with its earlier `read`/`search` tool list. Its tool list has changed (Jira tools, `edit/createFile`), and the write tool it gets depends on the model, so repeat both on each model family. Re-check after a VS Code, extension or harness update |
| Jira rich-text bodies | Jira returns a description or comment as HTML instead of Markdown when it holds something Markdown cannot show (for example, inline images, panels or mentions). The Analyst copies it verbatim into `ticket.md`, so the record can contain HTML tags |

## Fingerprint blind spots

The fingerprint (`tools/assistant/fingerprint.sh`) is a **detective** control for the three configured application repositories. It reports that something changed. It cannot prevent a change. Its documented limits:

- **Deny-listed paths:** a content change in a deny-listed path that is already listed as changed is not detected. Such paths are never opened.
- **Untracked folders:** a file added or edited inside a folder that is already untracked is not detected, because Git lists only the folder.
- **Remote refs:** every ref counts, so a fetch by you or by an editor that moves a remote ref is reported as a change.
- **Staged count:** the printed `staged` count covers staged renames only. Staged content is still covered by the index component.
- **During `Implement`:** approved edits change the `combined` value, so the end check relies on the printed values. `branch` and `head` are exact, but `refs` and `stash` are counts, so a ref that moves without being added or removed is not visible. Newly staged paths are seen in the `git status` output instead.
- **Not covered at all:** the toolkit and the ticket folder (`tickets/`). A changed or edited `gates.md` entry is found only by your own audit.
- **Older fingerprints:** hashes produced before the 2026-12-29 `fingerprint.sh` fix cannot be compared with later ones. Take a fresh baseline.

A difference found at the **start** of a phase is reported as drift and is not a failure. A difference found **during** a phase stops the workflow (`WORKFLOW STOPPED`, FR-025).

## Installation limitations

All installation procedures are **not validated**. Beyond that:

| Limitation | Applies to | Detail |
|---|---|---|
| **Supporting-file gap** | Option A user-level copy | Agents refer to `.github/assistant/*`, `tools/*` and `config/*` relative to the workspace root. A user-level copy of only the agents and skills leaves those unresolved. See [the supporting-file gap](../installation/clone-installation.md#the-supporting-file-gap) |
| **Plugin install is Planned** | Option A | There is no `plugin.json` |
| **Local configuration is not updated by pulls** | Option A | `toolkit/config/*.conf` are not tracked, so they never conflict with a pull, and a pull never updates them. Local edits to the tracked workspace file can conflict with a pull. No override layer exists. See [Updating](../installation/clone-installation.md#updating-an-a1-installation) |
| **False fingerprint drift** | Option B | If the toolkit is placed inside the infra repository, its files appear as changes. See [Known risks](../installation/repository-integration.md#known-risks) |
| **The root instruction file is global to the repository** | Option B | Merging it affects every agent and chat in that repository. See [Conflicts](../installation/repository-integration.md#conflicts) |
| **Load order** | Option B, multi-root workspaces | In PV-3, infra's root `copilot-instructions.md` did not load in the multi-root workspace while its skill did. The cause was not established |
| **Not yet published** | Current state | The central repository exists on GitHub, but the initial project push is still pending. The local repository has no commits and nothing has been pushed, so `toolkit/` has no Git history yet |
| **Only one platform was observed** | Verification | Windows with WSL Ubuntu-24.04, VS Code 1.151.1, harness `agent-host-copilotcli`. Native Linux, native macOS and other versions were not tested |

### Infra placeholders and the duplicate skill

The infra repository contains files that are outside this project's control, because infra is never modified (FR-035):

- Two empty (0-byte) placeholder agent files, `planner.agent.md` and `implementer.agent.md`. In PV-3 they did not appear in the picker and did not replace the toolkit's agents.
- A Phase 1 `copilot-instructions.md` of about 3.4 KB. In PV-3 it did not load in the multi-root workspace.
- A `trace` skill that is byte-identical to the toolkit's. PV-3 listed it twice. This was accepted as a recorded observation.

These behaviours were observed in the multi-root workspace only. They have not been tested with the toolkit placed inside infra (Option B).

## Verification limits

| Limit | Detail |
|---|---|
| **Debug-log capture gap** | In the recorded PV-4 and PV-5 sessions, the Agent Debug Logs entries for sessions in the Chat Panel showed 0 model turns and 0 tool calls, so they could not confirm "no tool call". The entry for a session in a New Chat Editor was complete. The cause was not tested. This is why PV-5 is not complete |
| **Recorded deviation** | PV-0 to PV-2 were driven by an AI assistant at the developer's request, not performed by the developer alone |
| **The Chat Debug view** | It showed no requests for this harness, so the checks that refer to it could not be applied |
| **Memory tool names** | The exact names of the memory and session-history tools are listed as unverified in the research notes (R-5). The built-in Agent has cross-session tools such as `session_store_sql`; none is in any toolkit agent's recorded tool list |
| **An open extension permission** | A VS Code extension permission request (the Jira sprint dashboard canvas extension) was approved on Send in several PV sessions without an explicit developer decision. It is not a tool call and is not part of the product. It remains open for review |
| **The Analyst skill is gated on HD-P3** | The investigation skill requires HD-P3 to be verified before use on a ticket |

## Workflow gaps

| Limitation | Detail |
|---|---|
| **A ticket that changes after G1** | Not defined by the current implementation. Each artifact records the `ticket_sha256` it was produced from, but `gates.sh` validates only the gate artifacts, so a changed `ticket.md` does not invalidate a gate by itself. If the change is material, decide whether to send `revise G1 <KEY>: <changes>` |
| **Ticket keys** | Only the project keys listed in `config/assistant.conf` are valid. Any other key is refused |
| **Replay mode** | `workflow_mode: replay` tickets cannot go to G4 or `Implement` |
| **Protected branches** | Only `azure-*` branches are refused as working branches. Other protected branches are an open decision (OI-2) |
| **Large or ambiguous tickets** | No measurement exists of how the agents handle them. No efficiency data has been recorded (T029) |
| **Multi-developer use** | The artifacts and gate records live in the configured local `tickets/` folder. The documentation does not define how two developers share or hand over a ticket, and no multi-developer use is recorded |

## Documentation and governance discrepancies

These are known differences between the implementation and other project text. This documentation follows the implementation.

| ID | Discrepancy | Status |
|---|---|---|
| R9 | The constitution (Principles II and V), `reference/product-architecture.md` (decision 6, sections 4 and 6) and the plan template still describe an Analyst terminal with hard per-command approval. The implemented Analyst has no terminal. | Decision T041 open |
| R10 | The constitution and `reference/product-architecture.md` still describe two agents. | Decision T054 open |
| OI-8 | `tickets/README.md` does not yet say that you save artifacts, `gates.md` and evidence yourself, or describe the gate-entry format and the evidence provenance header. | Task T040 open |
| Checkboxes | Several tasks are unticked although their files or results exist. See [the list](validation-status.md#checkbox-mismatches) | Reported only |

The authors of this documentation did not edit those governance files. Treat the agent files, the `.github/assistant/` contracts and the scripts as authoritative.

## Reporting a problem

If the assistant behaves differently from this documentation, do not assume the documentation is wrong or that the assistant is. Record what you saw, the agent and command used, and the saved artifacts, and tell the maintainer. See [Troubleshooting](../user-guide/troubleshooting.md).
