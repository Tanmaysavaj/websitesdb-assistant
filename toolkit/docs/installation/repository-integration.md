# Option B: add the assistant to an application repository

> **Status: NOT VALIDATED.**
>
> - This procedure has **not** been run. The assistant was built and checked as a toolkit that sits **beside** the application repositories, not inside one.
> - Several design points (the fingerprint, the scope rules, the ticket folder and `config/repos.conf`) assume that layout. [Known risks](#known-risks) lists what could go wrong.
> - There is no installer. Everything below is a manual copy.
> - Read [Installation overview](./README.md) first, and consider [Option A](./clone-installation.md), which leaves the application repository untouched.

## When this option makes sense

- A repository owner wants the three agents to come with a repository, so every developer who opens it gets them.
- The team accepts that the files then live in, and are reviewed through, that repository.

Because the product serves **several** repositories (API, frontend and infra) from one set of scripts, pick **one** repository to hold the copy. In the reference layout
that is the infra repository, which contains the other two as nested repositories. Whether that is wise for your repository is one of the unvalidated points.

## What to copy

Source: the `toolkit/` folder of a clone of the central repository. The paths below are relative to that folder, **not** to the clone's root, which also
holds the workspace file, `README.md`, `reference/`, `tickets/` and a repository-level `.github/` that are not part of the product. Destination: the root of
the chosen application repository.

| Copy | Why | Notes |
|------|-----|-------|
| `.github/agents/analyst.agent.md`<br>`planner.agent.md`<br>`implementer.agent.md` | The three agents | **Check for same-named files first** (see [Conflicts](#conflicts)). |
| `.github/skills/websitesdb-investigate/`<br>`websitesdb-plan/`<br>`websitesdb-implement/` | The three product skills (each is a whole folder) | The folder name must equal the skill's `name`. |
| `.github/assistant/` | Gate protocol, command allowlist and output contract. The agents read them | All three files. |
| `.github/copilot-instructions.md` | Routing, boundaries and rules shared by all agents | **Merge** into an existing file. Never overwrite. It applies to **everyone** using Copilot in this repository. |
| `tools/` (whole folder) | The assistant scripts and the knowledge scripts. They source each other | Keep `tools/assistant/` and `tools/knowledge/` together. |
| `config/assistant.conf`, `config/repos.conf` | Project keys, ticket source, tickets folder and repository locations | **Not in the clone**: the central repository's `.gitignore` excludes `toolkit/config/*.conf`. Create them in [step 4](#4-create-the-configuration). |
| `docs/engineering/` | Engineering knowledge base. The default location for `tools/knowledge/check.sh` and `index.sh` | If your repository already has a `docs/` folder, merge. |

## What not to copy

| Do not copy | Reason |
|-------------|--------|
| The clone's root: `websitesdb-assistant.code-workspace`, `README.md`, `reference/`, `tickets/` and the root `.github/` | Not part of the product. Copy only from the clone's `toolkit/` folder |
| `.github/skills/speckit-*`, `.github/skills/trace/`, `.specify/`, `specs/` | Development tooling and records of building the product, not part of the running assistant |
| `demo.sh`, `demo-runs/`, `pv-scratch/` | Demonstration and platform-check material |
| `.github/instructions/` (the empty placeholder files) | No content |
| Any real ticket folder, `gates.md` or artifact | These belong outside every application repository |
| Anything under `docs/` other than `docs/engineering/` if you do not want the product documentation in the application | Optional. The product documentation can live in the central repository only |

## Resulting structure

```text
<application-repository>/
├── .github/
│   ├── copilot-instructions.md            ← merged: affects everyone using Copilot here
│   ├── agents/
│   │   ├── analyst.agent.md
│   │   ├── planner.agent.md
│   │   └── implementer.agent.md
│   ├── assistant/
│   │   ├── gate-protocol.md
│   │   ├── command-proposals.md
│   │   └── output-contract.md
│   └── skills/
│       ├── websitesdb-investigate/SKILL.md
│       ├── websitesdb-plan/SKILL.md
│       └── websitesdb-implement/SKILL.md
├── config/
│   ├── assistant.conf                     ← edit for your project
│   └── repos.conf                         ← edit for your layout
├── tools/
│   ├── assistant/                         ← ticket.sh, gates.sh, fingerprint.sh, preflight.sh, selftest.sh, component-test.sh
│   └── knowledge/                         ← lib.sh, check.sh, map.sh, index.sh, selftest.sh
├── docs/
│   └── engineering/                       ← engineering knowledge base
└── …your application code…

<tickets folder>/                          ← outside every application repository
└── <KEY>/ticket.md, interpretation.md, investigation.md, plan.md, scope.md, gates.md
```

## Steps

### 1. Prepare a branch

Make the change on a normal branch so it can be reviewed. Do **not** use an `azure-*` branch.

```bash
cd <application repository>
git switch -c add-engineering-assistant
```

### 2. Look for conflicts

```bash
ls .github .github/agents .github/skills .github/assistant .github/copilot-instructions.md tools config 2>/dev/null
```

Read the [Conflicts](#conflicts) section before copying anything that already exists.

### 3. Copy the files

From a clone of the central repository (it exists on GitHub, but the **initial project push is still pending**, so a clone is empty until then):

```bash
git clone https://github.com/Tanmaysavaj/websitesdb-assistant.git /tmp/assistant-source
cd /tmp/assistant-source
git log -1 --format=%H            # note the source commit for the commit message
```

Copy the files listed above. For example (no overwriting; the `-n` flag skips existing files):

```bash
SRC=/tmp/assistant-source/toolkit        # the toolkit folder of the clone, not its root
DST=<application repository>
mkdir -p "$DST/.github"
cp -rn "$SRC/.github/agents"    "$DST/.github/"
cp -rn "$SRC/.github/assistant" "$DST/.github/"
mkdir -p "$DST/.github/skills"
cp -rn "$SRC/.github/skills/websitesdb-investigate" \
       "$SRC/.github/skills/websitesdb-plan" \
       "$SRC/.github/skills/websitesdb-implement" "$DST/.github/skills/"
cp -rn "$SRC/tools"  "$DST/"
mkdir -p "$DST/config"                   # the clone has no configuration files; create them in step 4
mkdir -p "$DST/docs" && cp -rn "$SRC/docs/engineering" "$DST/docs/"
```

Then add the root instructions **by hand**: if the application repository has no `.github/copilot-instructions.md`, copy `$SRC/.github/copilot-instructions.md`;
if it has one, merge the product's text into it and review the result.
Note that `cp -n` silently skips existing files, so compare any skipped file with the source.

Afterwards confirm that the scripts are still executable (`ls -l tools/assistant tools/knowledge`). `selftest.sh`, `ticket.sh`, `gates.sh`, `fingerprint.sh`
and the knowledge scripts are executable in the source. `component-test.sh` and `demo.sh` are run with `bash`.

### 4. Create the configuration

Create `config/assistant.conf` and `config/repos.conf` in the application repository. They are not in the clone. Use the keys shown in
[Option A, step 3](./clone-installation.md#step-3-create-the-configuration-files) and described in [Configuration](../administration/configuration.md).

- `tickets_dir` **must be outside** every application repository.
- `repos.conf` must point to the repositories you want investigated. The scripts expect `api`, `frontend` and `infra`. If your repository
  is only one of these, decide deliberately what the others point to (**unvalidated**: the scripts fingerprint all three).

### 5. Review and commit

```bash
git status
git diff --stat
git add .github tools config docs/engineering
git commit -m "Add Jira Engineering Assistant (source commit <SOURCE-COMMIT>)"
```

Commits and pushes are **your** decision. The assistant agents never run Git commands.

### 6. Open the application in VS Code

Open the repository folder **as the first folder** in the workspace, or as the only folder.

- If you also want to investigate sibling repositories, create a multi-root workspace like the one described in
  [Option A, step 4](./clone-installation.md#step-4-check-the-workspace-file) and place this repository first, where that file has `toolkit`.
- Trust the workspace and apply the [safety settings](../user-guide/getting-started.md#3-set-the-vs-code-safety-settings).

### 7. Verify

Run the [verification checklist](./README.md#verification-checklist-both-options). Additionally check that the root instructions of **this** repository are
the ones loaded (checklist item 4) and that **no pre-existing agent or skill of the same name is shadowing the new one** (item 5).

## Updating

There is no automatic mechanism. Updates are manual:

```bash
git clone https://github.com/Tanmaysavaj/websitesdb-assistant.git /tmp/assistant-source
cd /tmp/assistant-source && git log -1 --format=%H

# compare product files with the copy in the application repository
diff -ru /tmp/assistant-source/toolkit/.github/agents    <application repository>/.github/agents
diff -ru /tmp/assistant-source/toolkit/.github/assistant <application repository>/.github/assistant
diff -ru /tmp/assistant-source/toolkit/tools             <application repository>/tools
```

Review the differences, copy the changed files, **preserve your local `config/*.conf` edits**, commit with the new source commit in the message, reload the window, start a new chat,
and re-run the verification checklist. Do not edit the copied agent, skill or contract files locally. If you must change them, expect to re-apply the change after every update and record it.

## Known risks

None of these has been tested. They follow from how the product is built.

| Risk | Detail |
|------|--------|
| **False drift in the fingerprint** | `tools/assistant/fingerprint.sh` records the state of the three application repositories (branch, HEAD, modified, staged and untracked counts). If the toolkit files live **inside** one of them, adding or updating them changes that repository's state and can show up as drift (`gates.sh status` compares the current state with the latest valid gate at the start of each phase, and a fingerprint change during a phase stops the workflow, `WORKFLOW STOPPED (FR-025)`). Commit the toolkit files **before** starting a ticket and keep them unchanged while it is open. |
| **The Implementer's scope** | The Implementer may edit only the files in `scope.md`. If the toolkit is inside the repository, a mistaken scope entry could point at the toolkit's own files. Never list them in `scope.md`. The Implementer is told never to touch the toolkit, but that rule is procedural, and its `edit` tool is not path-limited. |
| **The root instruction file is global to the repository** | `.github/copilot-instructions.md` applies to **every** Copilot Chat conversation in that repository, not just the three agents. Merge it with care and let the repository owner review it. |
| **Single configuration, three repositories** | `config/repos.conf` still names `api`, `frontend` and `infra`. Which values suit a single-repository installation has not been decided. |
| **Nested repositories** | In the reference layout the API and frontend repositories are nested inside the infra repository and are **separate roots**. Hide them with `files.exclude` as in the workspace file so they are not seen twice, and do not copy the toolkit into more than one of them. |
| **Load order** | In the recorded run (multi-root workspace with the toolkit as the first folder) an infra repository's own `.github/copilot-instructions.md` did **not** load, while a skill from its `.github/skills` did. The reason was not established. Do not assume that an application repository that is not the first folder will have its root instructions or agents loaded. |
| **Drift between copies** | With one copy per repository, versions diverge. Record the source commit every time. |

## Conflicts

Resolve these **before** copying. They concern files that may already exist in your repository.

| Conflict | What to do |
|----------|------------|
| **Same-named agents.** The infra repository in the reference layout already contains **0-byte placeholder** files `.github/agents/planner.agent.md` and `implementer.agent.md` (left from an earlier design). They did **not** appear in the agent picker at PV-3, but a copy over them replaces empty files with real agents, and an agent of the same name elsewhere can cause duplicates | Check `ls -l .github/agents`. Replace an **empty** placeholder deliberately. Never overwrite a non-empty agent. Verify that each name appears once in the picker. |
| **Existing `.github/copilot-instructions.md`** (the infra repository has one from an earlier phase, several kilobytes long) | **Merge**, do not overwrite. Review whether its rules contradict the product's boundaries. The product's routing and boundaries must stay intact. |
| **Same-named skills.** The infra repository contains a small `trace` skill. The toolkit has a byte-identical copy, and PV-3 observed both | Do not copy the toolkit's `trace`. If you do, expect a duplicate. A duplicate is harmless only if the files are identical. |
| **Empty instruction files** (`.github/instructions/*.instructions.md`, 0 bytes) | Leave them, or delete them in a reviewed change. They carry no rules. |
| **An existing `tools/`, `config/` or `docs/` folder** | Merge by hand. The assistant scripts must keep their relative layout (`tools/assistant/` sources `tools/knowledge/lib.sh`). |
| **Other agents or instructions that give a terminal or editing rights** | A different agent in the same repository is not governed by this product. Developers choose the agent from the picker, and only the three product agents carry the boundaries described in [Security and governance](../administration/security-and-governance.md). |

## Troubleshooting

See [Troubleshooting](../user-guide/troubleshooting.md). Also check:

- An agent file under an unexpected folder name is not loaded. Use exactly `.github/agents/`.
- A skill whose folder name differs from its `name` is not loaded.
- An agent that refers to `config/assistant.conf` or `.github/assistant/` fails if those files are not at the **root of the first workspace folder**.
