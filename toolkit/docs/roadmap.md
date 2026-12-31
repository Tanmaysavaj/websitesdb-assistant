# Roadmap

[Documentation home](./README.md) › Roadmap

Everything on this page is **Planned**. None of it is implemented unless the status column says so.

The roadmap has no dates. It is derived from the delivery order in [`spec.md`](../specs/001-jira-engineering-assistant/spec.md) and the open tasks in [`tasks.md`](../specs/001-jira-engineering-assistant/tasks.md), plus the distribution plans described to the documentation author. The "Source" column says which. It is not a commitment, and the owner may reorder it.

For what exists today, see [Validation status](./testing/validation-status.md).

## Where the product is

| Milestone | Scope | Status |
|---|---|---|
| M3 | Investigate (G1, G2) | Agent, skill, contracts and scripts **implemented**. Not validated by any fixture or real-ticket run |
| M4 | Plan (G3) and the three-trial baseline replay | Agent and skill **implemented**. The replay is **not run**. A recorded go/no-go decision is required to continue |
| M5 | Jira connection through MCP | **Enabled, not validated** (2026-12-30, OWD-1632): read-only Analyst intake gated by a verified class A approval record, which the prototype owner verified on 2026-12-30; the Analyst creates `ticket.md` from a Jira fetch or a paste. PV-7 is not run and no ticket has been fetched by the Analyst yet |
| M6 | Review and Validate (G5) | **Planned.** Refused as "not delivered" |
| M7 | Implementer and G4 | Agent, skill and G4 procedure **configured** on 2026-12-29 for rehearsal on disposable repositories. Real-ticket use is **not approved** |
| M8 | Knowledge updates (G6) | **Planned.** Refused as "not delivered" |

## Near term: finish validating what exists

These items are open tasks. Nothing here adds a feature.

| Item | Source | Notes |
|---|---|---|
| Close PV-5 | Task T052; [Validation status](./testing/validation-status.md#pv-5-planner-not-complete) | A re-run in a New Chat Editor, or a developer-accepted exported transcript, to confirm no tool call in the agent debug logs |
| Complete T052 | Task T052 | Only after PV-5 is recorded as passed |
| Rehearse one `TST` ticket from Investigate to Plan | Task T055 | Includes the wrong-agent refusals |
| Rehearse the Implementer and run PV-6 | Task T056 | On disposable repositories. Needs T052 and T055 |
| Fixture validation of the Analyst and Planner | Tasks T020, T025, T027 | Against fixture tickets |
| Decide the open governance items | Tasks T041, T054, T057 | R9 (Analyst terminal wording), R10 (two-agent wording), OI-2 (protected branches), OI-3 (Phase 1 baseline) |
| Ratify the constitution | OI-1 | Version 0.1.0 is provisional |
| Update `tickets/README.md` | Task T040 (OI-8) | So it describes the developer-saved artifacts and the gate-entry format |
| Rerun the self-tests and compare fingerprints | Tasks T042, T043 | At the end of the slice |

## First real use

| Item | Source | Notes |
|---|---|---|
| First real-ticket investigation and its efficiency data | Tasks T028, T029 | The ticket must be a real, current one from a configured project |
| Replay design decisions and three baseline trials | Tasks T030 to T035 | In an isolated replay workspace. The go/no-go decision follows the trials |
| First use of the Implementer on a real ticket | Task T058 | Needs T051 to T053, T056 and T057 first |

## Product features

| Item | Source | Notes |
|---|---|---|
| **Jira connection** (Atlassian Rovo MCP) | Spec delivery step 3, R2 and R6; OWD-1632 | **Enabled on the reference configuration (2026-12-30), not validated.** On `Investigate <KEY>` the Analyst reads the one ticket being investigated with `getJiraIssue` and `listJiraIssueComments` straight away, when the configuration names a verified approval record ([jira-rovo-ticket-source.md](./engineering/decisions/jira-rovo-ticket-source.md), verified by the prototype owner), creates `ticket.md` from it, and asks for one `preflight.sh <KEY>` run that confirms the approval afterwards. Remaining: run PV-7, repeat PV-0 to PV-2, and fetch a first ticket. Paste intake stays available |
| **Review and Validate** with a G5 gate | Spec delivery step 4 | `Review <KEY>` reviews a change set and `Validate <KEY>` collects evidence for each acceptance criterion. The specification assigns both to the Analyst and stops at G5. None of this is implemented |
| **Knowledge updates** with a G6 gate | Spec delivery step 6 | The developer applies only approved proposals. No document becomes `verified` and no ticket content enters the knowledge base |

## Distribution

The goal is that developers use the assistant through native GitHub Copilot Chat in VS Code, without a separate CLI application. These items are about how it reaches them.

| Item | Source | Notes |
|---|---|---|
| **Publish the central repository** | Product owner's stated intention | **Repository creation: complete.** The GitHub repository exists at `https://github.com/Tanmaysavaj/websitesdb-assistant.git`, and the installation guides use this URL. **Initial publication: pending.** The project has no commits yet and nothing has been pushed |
| **Validate Option A** (clone installation) | Suggested by this documentation | On at least one machine other than the author's, with the checklist in [Installation](./installation/README.md) |
| **Validate Option B** (repository integration) | Suggested by this documentation | Including the false-drift and root-instruction risks |
| **Settle the Option A supporting-file question** | Suggested by this documentation | How agents reach `.github/assistant/*`, `tools/*` and `config/*` when only agents and skills are installed at user level |
| **A plugin definition** | Suggested by this documentation | VS Code can install plugins from a source. No `plugin.json` exists |
| **An installer or update helper** | Suggested by this documentation | Not designed. If built, it must remain optional, and the manual procedure must keep working |
| **A configuration override layer** | Suggested by this documentation | `toolkit/config/*.conf` are not tracked, so they do not conflict with updates; each developer copies them from the tracked `.conf.example` files. Still open: a pull does not bring new or changed keys into the local files, and local edits to the tracked workspace file can conflict with updates |
| **Tested platforms** | Suggested by this documentation | Native Linux, native macOS and other VS Code versions |
| **Single-repository use** | Suggested by this documentation | Not designed. The assistant assumes the api, frontend and infra repositories together |

## Documentation

| Item | Notes |
|---|---|
| Keep this package in step with `validation-log.md` | Update the status pages after each recorded result, never before |
| Update the publication status | The placeholder URL has been replaced with the canonical repository URL. After the initial push, update the statements that say it is pending. The push does not validate either installation procedure |
| Record real examples | The worked examples use illustrative keys and content. Replace them with recorded runs after the first real-ticket trial, with sensitive content removed |

## What will not change without a decision

These are existing requirements, not roadmap items. They stay in force unless the owner records a decision.

- Every phase stops at a gate, and approval records a decision only.
- `Implement` needs valid G1, G2, G3 and G4.
- No agent runs commands or performs Git operations. You run the proposed commands and paste the output.
- The Implementer edits only the files listed in the approved `scope.md`.
- Human review and your own testing follow every implementation.
