# Installation and distribution

There are two independent ways to make the three agents available in GitHub Copilot Chat in VS Code.
Neither needs a custom CLI, and **neither installation procedure has been validated by a clean install on a second machine.**

> **Status of this section: NOT VALIDATED.**
>
> - The central repository **exists on GitHub, but the initial project push is still pending.** The canonical URL is
>   `https://github.com/Tanmaysavaj/websitesdb-assistant.git`. Until the push is done, a clone is empty.
> - No installer exists, and none should be assumed. These pages describe manual steps.
> - What **has** been validated is the **working layout on the author's machine** (a multi-root workspace with the toolkit as its first folder), through
>   the platform checks PV-0 to PV-4 (all recorded PASS) and PV-5 (recorded not complete), 2026-12-29. A copy of that layout on another machine is expected to behave the same way, but that has not been tested.

| | Option A: clone the central repository | Option B: add the files to an application repository |
|--|----------------------------------------|-------------------------------------------------------|
| Page | [Clone-based installation](./clone-installation.md) | [Repository integration](./repository-integration.md) |
| Where the agents live | In the `toolkit/` folder of your clone of the central repository, opened by the clone's workspace file | In the application repository |
| Who maintains the files | The central repository's maintainers | The repository owner, from a copy |
| Update | `git pull` in your clone, then re-verify | Copy the new version in and review it |
| Works for | A developer who works across several repositories (API, frontend, infra) from one workspace | A team that wants the assistant to travel with one repository |
| Files added to the application repository | **None** | The agent, skill, instruction, tool and configuration files |
| Status | **Not validated** (the layout it reproduces was validated on one machine) | **Not validated** |

## Which should I choose?

| If… | Choose |
|-----|--------|
| You want the exact layout that was checked (PV-0 to PV-5) | **A** |
| You do not want to change an application repository | **A** |
| You want updates in one place | **A** |
| The team already keeps all Copilot customization in the repository | **B** |
| Everyone must get the assistant just by cloning the application | **B** (but read the risks) |
| You are not sure | **A**, because it leaves the application repository untouched |

### Benefits and trade-offs

| | A: clone | B: in the application repository |
|--|----------|-----------------------------------|
| **Benefits** | Application repositories stay untouched. One source for all repositories. Matches the validated layout. Easy to update. Fixes can reach everyone at once. | Travels with the repository. No separate clone. Version-controlled with the code. Familiar to repository owners. |
| **Trade-offs** | Needs a workspace that includes the toolkit as an open folder. Each developer maintains their own configuration. Needs access to the central repository. | The agents' files live in the application's history, and every change to them goes through that repository's review. Updates are manual copies and drift is likely. The root `.github/copilot-instructions.md` affects every Copilot user in that repository, whether or not they use the assistant. Possible name collisions with existing `.github` content. |
| **Risks** | The configuration files (`toolkit/config/*.conf`) are not tracked, so each developer creates them and an update never changes them. The workspace file is tracked and holds relative paths to the application repositories, so changing them for another layout can conflict with updates. | The scripts, the fingerprint and the scope rules were designed for a toolkit **outside** the application repositories. Inside one, toolkit files appear as changes in that repository's own fingerprint. See [Repository integration](./repository-integration.md#known-risks). |

## What both options need

1. **VS Code with GitHub Copilot Chat**, with custom agents and agent skills available.
2. **A bash environment** (WSL, Linux) with `git` and `awk`, to run the helper scripts.
3. **Local clones** of the application repositories you want to investigate. Reading them needs only the Git access you already have.
4. **A tickets folder** outside every application repository, for `ticket.md`, the artifacts and `gates.md`.
5. **Configuration** pointing at your clones and your project key (`config/repos.conf`, `config/assistant.conf`). See [Configuration](../administration/configuration.md).
   The central repository does not contain these files. You create them.
6. **Safety settings**: `chat.tools.global.autoApprove` `false`, Copilot Memory **off**, and agent debug logging on ([Getting started](../user-guide/getting-started.md#3-set-the-vs-code-safety-settings)).
7. **Verification** after installation, using the shared checklist below.

You need **no** administrator rights, no Jira credentials, no tokens and no network service. Option A needs read access to the central
repository. Option B needs permission to change the application repository.

## How VS Code finds agents, skills and instructions

These locations come from the VS Code documentation (retrieved while preparing this package). They are the basis for both options.

| Item | Workspace location | User location (all workspaces) |
|------|--------------------|-------------------------------|
| Custom agents | `.github/agents/*.agent.md` (also `*.md`) | `~/.copilot/agents/` |
| Agent skills | `.github/skills/<name>/SKILL.md` | `~/.copilot/skills/` |
| Always-on instructions | `.github/copilot-instructions.md` (or `AGENTS.md`) | `~/.copilot/copilot-instructions.md` |
| File-based instructions | `.github/instructions/**/*.instructions.md` | `~/.copilot/instructions/` |
| Plugins (bundles of agents, skills, hooks, MCP) | Installed from the Agent Customizations editor or **Chat: Install Plugin from Source** | |

Notes:

- A skill's `name` must match its folder name, and a skill is its **whole folder**.
- The user folders live on the machine where the selected harness runs. They are **not** synchronised by Settings Sync.
- Other folders (for example `.claude/agents`, `.agents/skills`) are also read. The product uses the `.github` locations.
- **None of this moves the files the agents refer to** (`.github/assistant/*`, `tools/*`, `config/*`). See [the gap in Option A](./clone-installation.md#the-supporting-file-gap).

VS Code behaviour can change between versions. If a path here does not work, check the current VS Code documentation for *custom agents*, *agent skills* and *custom instructions*.

## Verification checklist (both options)

Use this after any installation or update.

| # | Check | How | Expected |
|---|-------|-----|----------|
| 1 | The toolkit's files are visible to VS Code | Explorer: confirm `.github/agents/` shows three `.agent.md` files | analyst, planner, implementer |
| 2 | The three agents are listed | Chat agent picker | `analyst`, `planner` and `implementer`, **once each**, with the product descriptions |
| 3 | No file errors | Command Palette → **Chat: Open Customizations** → **Agents** tab | No error on the three agents |
| 4 | The root instructions loaded | Command Palette → **Developer: Generate Customization Debug Report** | `.github/copilot-instructions.md` of the toolkit is listed as loaded, and no unexpected instruction file is |
| 5 | No duplicates or unrelated agents with the same names | The same report | One entry per agent name |
| 6 | The scripts run | `cd <TOOLKIT>` then `tools/assistant/ticket.sh key <KEY>` | `KEY-VALID` for a configured project |
| 7 | The component test passes | `bash tools/assistant/component-test.sh` | All checks pass, no failures |
| 8 | Tool lists are as documented | See below | Analyst and Planner: read, search. Implementer: read, search, edit. No terminal tool. |
| 9 | Memory is off | Your settings and account policy; then PV-4 | Developer-confirmed, then behaviourally checked |

Checks 1 to 3, 6 and 7 are simple. Checks 4, 5, 8 and 9 follow the recorded platform checks (PV-0 to PV-4; see the plan's
[Platform verification](../../specs/001-jira-engineering-assistant/plan.md#platform-verification) and [Validation status](../testing/validation-status.md)).
Check 8 can be made by reading the `tools:` line of each agent file, or by asking each agent, in a new chat and without allowing any tool call, which tools it has.
Do not treat a self-description as proof of a restriction. The recorded checks inspect the session's tool list and the debug log.

If any check fails, do not use the assistant on a ticket until you know why.

## Uninstalling

- **Option A:** close the workspace or remove the toolkit folder from it, then delete the clone if you no longer need it.
  In Option A the ticket folder is the clone's `tickets/` folder. Git does not track its contents, so move or back up any ticket folders you want to keep
  **before** you delete the clone.
- **Option B:** remove the copied files in a normal reviewed change. Do not leave a partial set (an agent without its skill and contracts will fail).
