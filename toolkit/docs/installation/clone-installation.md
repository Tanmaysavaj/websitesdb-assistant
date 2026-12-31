# Option A: clone-based installation

> **Status: NOT VALIDATED.**
>
> - The central repository **exists on GitHub** at `https://github.com/Tanmaysavaj/websitesdb-assistant.git`, but the **initial project push is still pending.**
>   Until the push is done, a clone is empty and the steps below cannot be completed.
> - This procedure has **not** been run from a fresh clone on another machine. It reproduces the layout that was verified
>   on the author's machine (PV-0 to PV-4 PASS and PV-5 not complete, 2026-12-29), so it is **expected** to work, not **known** to work.
> - There is no installer. Everything below is manual.
> - The project has **no commits yet.** The steps below follow the repository's current structure and `.gitignore`. If the published contents differ, the steps must be rechecked. See the [roadmap](../roadmap.md).

## The principle: cloning alone does not make the agents appear

VS Code loads custom agents, skills and instructions from two kinds of place:

1. the `.github/` folder (and related folders) of a folder that is **open in the current workspace**; and
2. **user-level** folders such as `~/.copilot/agents` and `~/.copilot/skills`.

A repository that is merely cloned somewhere on disk is in neither place, so its agents do **not** show up in a different workspace.
There are therefore three ways to use a clone. Only the first is recommended.

| Variant | How | Supporting files resolve? | Status |
|---------|-----|---------------------------|--------|
| **A1: clone and add it to your workspace** (recommended) | Open the workspace file at the root of the clone. It opens the clone's `toolkit/` folder **first** in a multi-root workspace, next to your application repositories | **Yes**, because the toolkit root is an open workspace root | Layout verified on one machine; procedure **not validated** |
| **A2: copy into the user-level folders** | Copy the agents and skills to `~/.copilot/...` | **No** (see [the gap](#the-supporting-file-gap)) | **Experimental. Not recommended.** |
| **A3: install as an agent plugin** | Package the files as a VS Code agent plugin | Unknown | **Planned.** Nothing exists. |

## Prerequisites and permissions

| Need | Detail |
|------|--------|
| VS Code with GitHub Copilot Chat | Custom agents and skills available. The recorded checks used VS Code 1.151.1. |
| Access to the central repository | **Read** access is enough. The repository starts under the maintainer's personal GitHub account, so ask the maintainer for access. Use your normal Git authentication. **Never** put a token in a configuration file, a ticket or a chat message. |
| `git`, `bash`, `awk` | In WSL, Linux or another bash environment. Only WSL was tested. |
| Local clones of your application repositories | You must already have Git access to them. They stay separate repositories, outside the central repository. [Step 1](#step-1-choose-where-to-clone) shows where the workspace file expects them. |
| Rights to change your own VS Code settings and workspace | No administrator rights. No organization admin rights (organization-level agents are not used). |

## What the clone contains

The toolkit is **not** the repository root. It is the `toolkit/` folder inside the clone:

```text
websitesdb-assistant/                     the clone: root of the central repository
├── websitesdb-assistant.code-workspace   the workspace file; opens toolkit/ as the first workspace folder
├── README.md
├── .github/                              repository-level files only; no agents or skills
├── reference/                            reference material, opened as a workspace folder
├── tickets/                              your ticket folders; Git tracks only tickets/README.md
└── toolkit/                              <TOOLKIT>: the product
    ├── .github/                          agents, skills, shared contracts and copilot-instructions.md
    ├── config/                           assistant.conf.example and repos.conf.example; you copy them to the .conf files (step 3)
    ├── docs/                             this documentation and the engineering knowledge base
    ├── tools/                            the helper scripts you run
    └── …                                 .specify/, specs/, demo.sh, README.md
```

In this documentation `<TOOLKIT>` means `toolkit/` inside your clone, and commands that start with `tools/` are run from there.
The application repositories (`websitesdb-api`, `websitesdb-frontend` and `websitesdb-infra`) are **not** part of the central repository. They stay
separate clones, next to it.

## A1: clone and add to your workspace

### Step 1: Choose where to clone

The workspace file refers to the application repositories by paths **relative to itself** (`../websitesdb-infra`,
`../websitesdb-infra/websitesdb-api` and `../websitesdb-infra/websitesdb-frontend`). Clone the central repository into the folder that holds your
`websitesdb-infra` clone, so that the two sit side by side. In the reference layout that folder is your home folder:

```text
~/
├── websitesdb-assistant/          central repository (this procedure)
└── websitesdb-infra/              application repository
    ├── websitesdb-api/            application repository, nested
    └── websitesdb-frontend/       application repository, nested
```

If your application repositories are elsewhere, you can still clone into your home folder. [Step 4](#step-4-check-the-workspace-file) explains which
paths to change. The rest of this page assumes the clone is `~/websitesdb-assistant`.

### Step 2: Clone the central repository

```bash
cd ~
git clone https://github.com/Tanmaysavaj/websitesdb-assistant.git websitesdb-assistant
```

Clone into a folder named `websitesdb-assistant`. Do **not** clone into a folder named `toolkit`: the repository already contains `toolkit/`, so the
product would end up in `toolkit/toolkit/`. On the reference machine the same repository is checked out as `~/websitesdb-work`; only the name of the
outer folder differs.

Check the result:

```bash
cd ~/websitesdb-assistant
ls                          # README.md  reference  tickets  toolkit  websitesdb-assistant.code-workspace
ls toolkit/.github/agents   # analyst.agent.md  implementer.agent.md  planner.agent.md
```

### Step 3: Create the configuration files

`toolkit/config/assistant.conf` and `toolkit/config/repos.conf` are **not in the repository**: its `.gitignore` excludes `toolkit/config/*.conf`, so your
values stay on your machine and are never committed. The repository has an example of each in the same folder, `assistant.conf.example` and
`repos.conf.example`. Copy them to the `.conf` files, then check the values below. Full details are in [Configuration](../administration/configuration.md).

```bash
cd ~/websitesdb-assistant/toolkit
cp -i config/assistant.conf.example config/assistant.conf
cp -i config/repos.conf.example config/repos.conf
```

`-i` asks before replacing a file you already have.

`toolkit/config/assistant.conf` then sets:

```text
ticket_project_keys=OWD
ticket_source=manual
tickets_dir=~/websitesdb-assistant/tickets
```

`tickets_dir` is the clone's `tickets/` folder, which the workspace file opens as a workspace folder. The tickets folder must be **outside** every application
repository. This one is, and Git ignores everything in it except `tickets/README.md`. If you cloned somewhere other than `~/websitesdb-assistant`, change it.

Keep `ticket_source=manual`. Jira intake (`ticket_source=rovo-mcp` with the optional `rovo_mcp_approval` and `jira_site` keys) is switched on only by
following [Enabling Jira intake](../administration/configuration.md#enabling-jira-intake). The example has both optional keys commented out, with the
placeholder `jira_site=<name>.atlassian.net`; leave them as they are. Do not copy the Jira settings from another machine's file: the approval record they
point to is part of the repository, so the copied settings would switch Jira intake on without those steps.

`toolkit/config/repos.conf` then sets the paths of your application repository clones:

```text
api=~/websitesdb-infra/websitesdb-api
frontend=~/websitesdb-infra/websitesdb-frontend
infra=~/websitesdb-infra
```

These are the folders the workspace file opens with the layout in [step 1](#step-1-choose-where-to-clone). If your clones are elsewhere, change the three paths
here and in the workspace file ([step 4](#step-4-check-the-workspace-file)). `websitesdb-testing` and `volumes/` are refused as repository paths.

If you edit either file, write `key=value` with no spaces around `=` and nothing after the value: the scripts take the rest of the line as the value. Only a
leading `~/` is expanded (to `$HOME`); `$HOME`, `~user` and a bare `~` are read literally. Keep LF line endings: a carriage return at the end of a
`repos.conf` path makes the scripts treat that repository as missing.

Check the result:

```bash
tools/assistant/ticket.sh source    # prints: ticket_source: manual
```

### Step 4: Check the workspace file

You do not create a workspace file. The clone contains one at its root: `~/websitesdb-assistant/websitesdb-assistant.code-workspace`.
Its paths are relative to the workspace file, and it opens these folders in this order:

| Order | Folder | Path in the file | With the clone at `~/websitesdb-assistant` |
|-------|--------|------------------|--------------------------------------------|
| 1 | `toolkit` | `toolkit` | `~/websitesdb-assistant/toolkit` |
| 2 | `tickets` | `tickets` | `~/websitesdb-assistant/tickets` |
| 3 | `reference` | `reference` | `~/websitesdb-assistant/reference` |
| 4 | `websitesdb-api` | `../websitesdb-infra/websitesdb-api` | `~/websitesdb-infra/websitesdb-api` |
| 5 | `websitesdb-frontend` | `../websitesdb-infra/websitesdb-frontend` | `~/websitesdb-infra/websitesdb-frontend` |
| 6 | `websitesdb-infra` | `../websitesdb-infra` | `~/websitesdb-infra` |

**The toolkit must be the first workspace folder, and the workspace file makes it so.** VS Code reads the agents, skills and instructions from
`toolkit/.github/`, and the paths the agents use (`.github/assistant/...`, `config/...`, `tools/...`) resolve against the toolkit folder. The repository
root is **not** a workspace folder. Do not open the clone with **File → Open Folder…** instead: VS Code would then look for agents in the root's
`.github/`, which has none.

If your application repositories are not under `~/websitesdb-infra`, change the three `../websitesdb-infra` paths in the workspace file and keep `toolkit`
first. The workspace file is tracked by Git, so this is a local change to watch when you [update](#updating-an-a1-installation).

The workspace file also keeps `volumes/`, `websitesdb-testing/`, `.env*`, key, certificate and log files out of search (`search.exclude`), and `volumes/`
and `websitesdb-testing/` out of the file watcher (`files.watcherExclude`). In the reference layout the API and frontend repositories are **nested inside**
the infra repository, so it also hides `websitesdb-api`, `websitesdb-frontend` and `websitesdb-testing` inside the infra folder with `files.exclude`, so that
each repository appears once. Keep these settings.

### Step 5: Open the workspace

On Windows with WSL, the reference machine ran VS Code on Windows and opened folders from the WSL file system (recorded paths look like
`\\wsl.localhost\Ubuntu-24.04\home\...`), with a WSL bash terminal for the scripts. Using Remote-WSL was not part of the recorded checks.

In VS Code: **File → Open Workspace from File…** and choose `websitesdb-assistant.code-workspace` at the root of your clone. Trust the workspace when
asked. In the Explorer, confirm that `toolkit` is the first folder.

### Step 6: Set the safety settings

In your **User** settings (see [Getting started](../user-guide/getting-started.md#3-set-the-vs-code-safety-settings)):

```jsonc
{
  "chat.tools.global.autoApprove": false,
  "chat.copilot.memory.enabled": false,
  "chat.agentHost.agentDebugLog.enabled": true
}
```

Confirm that Copilot Memory is off for your account (HD-P3), and repeat the recall check PV-4 as defined in the plan's [Platform verification](../../specs/001-jira-engineering-assistant/plan.md#platform-verification) table before you use the workflow on a ticket. The recorded PV-4 PASS applies to the author's account and machine only.

### Step 7: Verify

Run the [verification checklist](./README.md#verification-checklist-both-options). Minimum:

1. The agent picker lists `analyst`, `planner` and `implementer`, once each.
2. **Chat: Open Customizations → Agents** shows no errors.
3. `cd ~/websitesdb-assistant/toolkit && bash tools/assistant/component-test.sh` passes.
4. `tools/assistant/ticket.sh key <KEY>` prints `KEY-VALID` for your project.

Then continue with [Getting started](../user-guide/getting-started.md). Its examples use the reference machine's paths (`~/websitesdb-work/...`).
In your clone, read them as `~/websitesdb-assistant/...`.

## Updating an A1 installation

There are no releases, version numbers or change notes yet, so **read the changes before you take them**. Run these in your clone:

```bash
cd ~/websitesdb-assistant
git status                                    # normally clean: toolkit/config/*.conf and ticket data are ignored
git fetch origin
git log --oneline HEAD..origin/<default-branch>
git diff HEAD..origin/<default-branch> -- toolkit/.github toolkit/tools toolkit/config websitesdb-assistant.code-workspace
git pull --ff-only
```

Then:

1. Reload the window (**Developer: Reload Window**) and start a **new** chat.
2. Re-run the verification checklist.
3. If an agent file, a skill or a shared contract changed, recheck the tool lists (checks 2, 3 and 8). The recorded platform results (PV-0 to PV-5) apply to the
   configuration that was tested. This re-check is a **recommendation of this documentation**, not a recorded project rule.
4. `toolkit/config/*.conf` are not tracked, so a pull never changes them. If the pull changed `toolkit/config/*.conf.example`, or
   [Configuration](../administration/configuration.md) describes a new or changed key, update your files by hand.

**Local changes.** Because `.gitignore` excludes `toolkit/config/*.conf`, your configuration is never committed and does not block `git pull`. The workspace
file **is** tracked: if you changed its repository paths and it also changed upstream, `git pull` stops. Ordinary Git practice (commit or stash, pull,
reapply) works, but no better mechanism is provided yet. The scripts accept environment overrides
(`KNOWLEDGE_REPO_API`, `KNOWLEDGE_REPO_FRONTEND`, `KNOWLEDGE_REPO_INFRA` and `ASSISTANT_CONF`), **but the agents read the configuration files directly**, so the
files must be correct. A local-override mechanism is a [roadmap](../roadmap.md) item.

## The supporting-file gap

This is why A2 is not recommended, and why "Does it work in any workspace?" is currently answered **no**.

The agents and skills refer to supporting files by paths **relative to the workspace root**:

| Referenced from the agents and skills | Example |
|----------------------------------------|---------|
| Shared contracts | `.github/assistant/gate-protocol.md`, `command-proposals.md`, `output-contract.md` |
| Skills | `.github/skills/websitesdb-investigate/SKILL.md` |
| Configuration | `config/assistant.conf` |
| Scripts, which the agents ask you to run | `tools/assistant/ticket.sh`, `gates.sh`, `fingerprint.sh` |

The scripts find their own root from their location. If you copy only the agent and skill files to `~/.copilot/agents` and `~/.copilot/skills`:

- the agents and skills are discoverable in every workspace, **but**
- `.github/assistant/*` and `config/*` do **not** exist in an unrelated workspace, so an agent cannot read the contract it is told to read, and
- `tools/...` does not exist in that workspace, so the commands the agents ask you to run have nothing to run.

A user-level agent therefore only works if the toolkit is **also** an open workspace folder. In that case A1 already gives you the same result without copying.
In addition, a user-level `copilot-instructions.md` would apply to **every** workspace you open, which is not wanted.

### A2 (experimental): what the copy would look like

For reference only. Do not use it on a real ticket. It was **not run** while preparing this documentation.

```bash
# Check first: do not overwrite anything you already have.
ls ~/.copilot/agents ~/.copilot/skills 2>/dev/null

mkdir -p ~/.copilot/agents ~/.copilot/skills
cp ~/websitesdb-assistant/toolkit/.github/agents/*.agent.md ~/.copilot/agents/
cp -r ~/websitesdb-assistant/toolkit/.github/skills/websitesdb-investigate \
      ~/websitesdb-assistant/toolkit/.github/skills/websitesdb-plan \
      ~/websitesdb-assistant/toolkit/.github/skills/websitesdb-implement ~/.copilot/skills/
```

Open questions for A2, none of which has been answered:

1. Where `~/.copilot` is when VS Code runs on Windows and the files are in WSL (VS Code says user-level files must be on the machine where the selected harness runs).
2. How the agents would find `.github/assistant/*`, `config/*` and `tools/*` outside the toolkit workspace.
3. How user-level copies would be updated and kept in step with the clone.
4. What happens when a workspace folder and the user folder define an agent of the same name.

### A3 (planned): an agent plugin

VS Code can install *agent plugins* from a Git URL or a local folder (**Chat: Install Plugin from Source**, or the Agent Customizations editor → Plugins). A plugin can bundle
agents, skills, hooks and MCP servers. The toolkit has **no `plugin.json`** and no packaging. A plugin is a possible future route, listed in the [roadmap](../roadmap.md). Plugins can
also run hooks and MCP servers, so any future plugin would need a security review before installation.

## Troubleshooting

See [Troubleshooting](../user-guide/troubleshooting.md). The most common problems are the toolkit not being the first workspace folder, `config/*.conf` missing (a fresh clone has
only the `.example` files) or pointing at the wrong paths, and an agent appearing twice because of a same-named file in another open folder.
