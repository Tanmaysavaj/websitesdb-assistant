# Getting started

This page takes you from a machine that has the toolkit to a point where you can start a ticket. It assumes you
use the **current working layout** (a multi-root VS Code workspace on one machine). To install the product on
another machine, follow [Installation](../installation/README.md) first.

> **Status: prototype.** The product is a personal prototype. It has not been approved for wider team adoption
> and has not completed an agent run on a real ticket. Read [Validation status](../testing/validation-status.md)
> before you use it on anything that matters.

## Prerequisites

| Requirement | Detail | Status |
|-------------|--------|--------|
| VS Code with GitHub Copilot Chat | Custom agents and agent skills must be available. The recorded checks used **VS Code 1.151.1**. | **Verified** on that version only |
| A GitHub Copilot plan that allows custom agents | The agents are loaded from `.github/agents` | Not recorded |
| A bash environment | The checks and scripts were developed and tested on **Windows with WSL (Ubuntu 24.04)**. Linux should behave the same. | WSL **Verified**. Native Linux and macOS: **Not validated** |
| `git` and `awk` | The helper scripts use Git read commands and awk | Verified present on the reference machine |
| Local clones of the three repositories | `websitesdb-api`, `websitesdb-frontend` and `websitesdb-infra` (the API and frontend are nested under infra in the reference layout) | Reference layout only |
| This toolkit | Cloned or copied to a folder that you open in the workspace | See [Installation](../installation/README.md) |
| A tickets folder | An empty local folder for ticket artifacts, outside every application repository | Reference layout only |
| Copilot Memory **off** | The workflow must not be used until you have turned it off and checked (HD-P3) | On the reference machine: developer-confirmed, and PV-4 PASS (2026-12-29). You must confirm it for **your** account |

You do **not** need a Jira API token or an MCP configuration file. Ticket text can be pasted by you. Jira intake, where it is
approved, uses the Atlassian connector already signed in to your editor ([Configuration](../administration/configuration.md#enabling-jira-intake)).
You do not install a separate CLI.

## 1. Open the workspace

The agents, skills and shared instructions use paths relative to the toolkit root (for example
`.github/assistant/gate-protocol.md` and `tools/assistant/ticket.sh`). They resolve only when the toolkit is an open
**workspace folder**. In the reference layout:

1. Open `~/websitesdb-work/websitesdb-assistant.code-workspace` (**File → Open Workspace from File…**).
2. Confirm in the Explorer that the folders are in this order, with `toolkit` first:
   `toolkit`, `tickets`, `reference`, `websitesdb-api`, `websitesdb-frontend`, `websitesdb-infra`.

The workspace file also hides `websitesdb-testing`, `volumes`, `.env*`, key and certificate files and logs from files, search and
watchers. Keep those exclusions.

## 2. Configure it for your machine

Check the two configuration files. Details are in [Configuration](../administration/configuration.md).

```text
config/assistant.conf   ticket_project_keys, ticket_source, tickets_dir
config/repos.conf       api=, frontend=, infra=
```

Make sure that:

- `ticket_project_keys` lists the Jira project of your ticket. A key from any other project is refused.
- `tickets_dir` points to your tickets folder.
- the three repository paths point to your clones.

## 3. Set the VS Code safety settings

These are your own settings. The assistant does not change them.

| Setting | Value | Why |
|---------|-------|-----|
| `chat.tools.global.autoApprove` | `false` (keep the permission level at **Manual**) | You see and decide every tool use |
| `chat.copilot.memory.enabled` | `false` (and keep local memory off) | The workflow must not rely on, or write to, memory (HD-P3) |
| `chat.agentHost.agentDebugLog.enabled` | `true` | Lets you inspect which tools an agent actually used |

Also review your Copilot Memory setting on your GitHub account (`github.com/settings/copilot/memory`; wording
and location may differ for an enterprise account; on the reference machine that page returned 404 and the confirmation rested on policy text the developer reported),
and check it behaves as off with PV-4 (see [Validation status](../testing/validation-status.md)).

## 4. Check that the three agents are available

1. Open Copilot Chat (**View → Chat**, or the Command Palette: **Chat: Open Chat**).
2. Open the agent picker. You should see **`analyst`**, **`planner`** and **`implementer`**, each **once**.
3. Optional: run **Chat: Open Customizations** from the Command Palette and look on the **Agents** tab. The three agents should be listed without a file error.

If an agent is missing or listed twice, see [Troubleshooting](./troubleshooting.md#an-agent-is-missing-from-the-picker-or-appears-twice).

> `Planner` and `Implementer` have `disable-model-invocation: true`. They are **not** callable by other
> agents, but they should still appear in the picker for you to select.

## 5. Try the tools without any ticket

Run these from the toolkit root in a bash terminal. Both are safe to run: they use synthetic fixtures and
temporary repositories, and they do not touch your application repositories.

```bash
cd ~/websitesdb-work/toolkit
bash demo.sh                              # interactive, synthetic walkthrough of the gate flow
bash tools/assistant/component-test.sh    # component test with synthetic fixtures; creates no commits
```

`demo.sh` saves its files in a new `demo-runs/synthetic-workflow.*` folder. It does not use Jira, an agent or the real
repositories. It demonstrates the gate mechanics only. It is **not** an agent trial.

The full self-tests (`tools/assistant/selftest.sh` and `tools/knowledge/selftest.sh`) create commits in **disposable**
repositories. Run them only if that is acceptable on your machine.

Last recorded results (2026-12-29): `selftest.sh` 87 passed, knowledge `selftest.sh` 59 passed, `component-test.sh`
55 passed, 0 failures.

## 6. Work your first ticket

Continue with the [Jira ticket workflow](./jira-workflow.md). In short:

| You | Agent to select | Message |
|-----|-----------------|---------|
| Get the ticket: Jira fetch (when enabled), a paste, or save `ticket.md` yourself | | |
| Understand and investigate | `analyst` | `Investigate <KEY>` (twice: first G1, then G2) |
| Plan | `planner` | `Plan <KEY>` |
| Authorize the scope | `planner` | `approve G4 <KEY>` (after saving `scope.md`) |
| Implement | `implementer` | `Implement <KEY>` |
| Review the diff, test | you | |

## Safe ways to use the product today

| Use | Guidance |
|-----|----------|
| Learning the workflow | Use the demo and the fictional `TST-n` fixtures. |
| **Analyst** on a real ticket | Copilot Memory must be off (on the reference machine: developer-confirmed, restated on 2026-12-30 as always off, PV-4 PASS); the skills no longer ask, so each developer confirms this for their own account before starting. The Analyst's no-edit and no-command limits were **verified** there (PV-1, PV-2) with its earlier tool list; repeat them, because it now also has read-only Jira tools and a create-only file tool for `ticket.md`. Apart from creating a missing `ticket.md` it writes nothing, but its output is still unvalidated, because no agent has completed a ticket run. |
| **Planner** | `tasks.md` says T052 comes before any use of the Planner. T052 is **still open**: PV-5 was run on 2026-12-29 and is recorded **not complete** (debug-log confirmation outstanding). Treat the Planner as rehearsal only until T052 is closed. |
| **Implementer** | **Not approved** for real tickets (T058). Rehearse on disposable repositories first (T056). It edits files. |

These come from `tasks.md` and the skills. They are not restrictions added by this documentation.

## Daily habits

- Always select the agent that **owns** the command. A wrong agent refuses and tells you which one to pick.
- Always **save the artifact** before you decide. A decision records the hash of the saved file.
- Send decisions as **whole messages**: `approve G1 <KEY>`, not a sentence that contains it.
- Paste command output **in full**. The agents do not proceed on a summary.
- After an approval, send the next command yourself. Nothing continues automatically.
- Never paste a secret. If a command output might hold one, redact it first.
