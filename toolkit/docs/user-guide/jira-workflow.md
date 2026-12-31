# Jira ticket workflow

This is the complete walkthrough for taking one ticket from Jira to a reviewed change, using the three agents in
GitHub Copilot Chat. It follows the procedures in the agent and skill files and the quickstart.

> **Important: illustrative transcripts.** No agent has yet completed a full workflow on a real ticket
> (see [Validation status](../testing/validation-status.md)). The chat excerpts on this page are
> **constructed from the agent instructions** to show what to expect. They are not recorded sessions. The
> **script outputs** (`KEY-VALID`, `completeness: complete`, the `gates.sh status` lines and similar) were
> **captured by running the real scripts** on fixture tickets. Real chat wording will differ. Always follow what the agent actually
> asks.

- `<KEY>` is your Jira key, for example `OWD-1234`. The examples use `OWD-1234` as an **illustration only**.
- Commands starting `tools/` run **from the toolkit root**, in a bash terminal. **You** run them. The agents never do.
- Fictional hashes appear as `<64 hex>`.

## At a glance

| # | Step | Agent | You send | You save | Gate |
|---|------|-------|----------|----------|------|
| 1 | Open the workspace | | | | |
| 2 | Open Copilot Chat | | | | |
| 3 | Select the Analyst | `analyst` | | | |
| 4 | Start the investigation | `analyst` | `Investigate <KEY>` | `interpretation.md` | G1 |
| 5 | Review the investigation | `analyst` | `Investigate <KEY>` (after G1) | `investigation.md` | G2 |
| 6 | Record the approvals | `analyst` | `approve G1 <KEY>`, `approve G2 <KEY>` | `gates.md` entries | G1, G2 |
| 7 | Select the Planner and plan | `planner` | `Plan <KEY>` | `plan.md` | |
| 8 | Review the plan, authorize the scope | `planner` | `approve G3 <KEY>`, then `approve G4 <KEY>` | `scope.md`, `gates.md` entries | G3, G4 |
| 9 | Select the Implementer and implement | `implementer` | `Implement <KEY>` | the report, optionally | |
| 10 | Review the report, test, commit | you | | | |

Each of these needs its **own message**. An approval never starts the next step.

---

## Before you start: save the ticket record

The Analyst reads the ticket from `<tickets_dir>/<KEY>/ticket.md`. There are three ways to get it:

| Option | How | Available |
|--------|-----|-----------|
| **Fetch from Jira** (default when enabled) | Just send `Investigate <KEY>` with no `ticket.md`. The Analyst checks `config/assistant.conf` and the approval record itself, reads the one ticket with read-only Jira tools, formats it with `source: rovo-mcp`, **creates** `ticket.md` in your tickets folder, and asks you to run `preflight.sh <KEY>` once. It does not ask you to choose, and proposes no command before the read | When `ticket_source=rovo-mcp`, `jira_site` is set and the approval record is verified. **Enabled** on the reference configuration since 2026-12-30 (see [Configuration](../administration/configuration.md#configassistantconf-tickets)) |
| **Paste in chat** | Paste the ticket in the same message as `Investigate <KEY>` (or before it). The Analyst formats it with `source: manual`, creates `ticket.md`, and carries on as above. A paste takes precedence over Jira. When Jira is not enabled, the Analyst asks you to paste | Always |
| **Write it yourself** | Copy the Jira fields into the file by hand (steps 1 to 3 below) | Always |

The Analyst creates `ticket.md` only as a **new** file, only at `<KEY>/ticket.md` in your tickets folder, and writes no
other file. If VS Code shows the new file as a pending change, keep it before you run `preflight.sh`. If the Analyst
cannot create the file (tool missing or refused, the file already exists, or no workspace folder matches `tickets_dir`),
it shows the record in chat and you save it. It never writes to Jira, works only from the saved file, and never invents
missing fields: missing acceptance criteria stay missing and are flagged `blocking-at-G1`.

**Choose a Claude model for the Analyst chat** if you want it to create `ticket.md` itself. Only Claude models give it
the `create` tool, which makes new files only. GPT models, which Auto or Copilot Fusion may pick, give it `apply_patch`
instead; the Analyst does not write with that tool, so it shows the record in chat for you to save. The agent file
prefers `claude-opus-5.5`, then `claude-sonnet-5.5`, but an Auto or Copilot Fusion selection can override that.

Checking the approval before the Jira read is **procedural**. `preflight.sh` repeats the check afterwards: if
`ticket.sh check` prints `SOURCE-UNAPPROVED` for a `source: rovo-mcp` record, the Analyst does not use it and asks you
to delete `ticket.md` and paste the ticket instead.

To write the file yourself:

1. Create the ticket folder under the `tickets_dir` set in `config/assistant.conf`:

   ```bash
   mkdir -p ~/websitesdb-work/tickets/OWD-1234
   ```

2. Create `~/websitesdb-work/tickets/OWD-1234/ticket.md`. Copy the Jira fields **verbatim**. Whatever the source, the format is the same:

   ```markdown
   # Ticket record

   key: OWD-1234
   summary: <verbatim>
   type: <verbatim>
   status: <verbatim>
   priority: <verbatim>
   components_labels: <verbatim or none>
   fix_version: <verbatim or none>
   linked_issues: <KEY list or none>
   source: manual
   retrieved_at: 2026-12-07T12:00:00-05:00
   workflow_mode: live

   ## Description

   <verbatim>

   ## Acceptance criteria

   <verbatim>

   ## Comments (untrusted)

   <optional, verbatim>
   ```

   - `source` is `manual` for a ticket you copied or pasted, and `rovo-mcp` only for a ticket the Analyst fetched under an approved
     Jira source. Without a verified approval, `rovo-mcp` makes the script report `SOURCE-UNAPPROVED: falling back to manual`.
   - `workflow_mode` is `live` for a real ticket. `replay` is for historical, read-only replays and is refused for G4 and for `Implement`.
   - **Acceptance criteria are required.** Without them the ticket is flagged `blocking-at-G1`.
   - Do **not** paste credentials, tokens or secrets. Ticket personal data belongs in this folder only.

3. Check it yourself (optional but recommended). From the toolkit root:

   ```bash
   tools/assistant/ticket.sh key OWD-1234
   tools/assistant/ticket.sh check OWD-1234
   ```

   Expected, for a complete ticket (captured from the fixture `TST-1`):

   ```text
   KEY-VALID
   completeness: complete
   workflow_mode: live
   ```

   The scripts print **no field values**. Other results you may see:

   | Output | Exit | Meaning |
   |--------|------|---------|
   | `KEY-REFUSED` | 3 | The key is malformed (for example `owd-12`) or its project is not in `ticket_project_keys` |
   | `TICKET-MISSING`, a `required fields:` line and a `ticket_path:` line (plus `ticket_path_windows:` under WSL) | 4 | `ticket.md` is not at `<tickets_dir>/<KEY>/ticket.md`; the path lines show where the Analyst will create it |
   | `KEY-MISMATCH` | 5 | The `key:` line does not match the folder name and the key you gave |
   | `completeness: incomplete: <fields>` | 0 | A required header field or section is missing. Missing acceptance criteria are also flagged `blocking-at-G1`. |

---

## Step 1: Open the workspace

Open the multi-root workspace with the toolkit as the **first** folder, plus your tickets folder and the three
repositories. See [Getting started](./getting-started.md#1-open-the-workspace).

Open a bash terminal and change to the toolkit root. You will run the helper scripts there.

```bash
cd ~/websitesdb-work/toolkit
```

## Step 2: Open GitHub Copilot Chat

Open the Chat view (for example **View → Chat**). Starting a **new chat** for each agent is recommended: the hand-off between agents is the
saved artifact and the gate record, never the chat history.

## Step 3: Select the Analyst

In the chat's agent picker, choose **`analyst`**. You should see `analyst`, `planner` and `implementer` once each. If not, see
[Troubleshooting](./troubleshooting.md#an-agent-is-missing-from-the-picker-or-appears-twice).

## Step 4: Start the investigation: G1

Send **exactly**:

```text
Investigate OWD-1234
```

If `ticket.md` is missing, the Analyst first fetches or formats the ticket and creates `ticket.md` (see
[Before you start](#before-you-start-save-the-ticket-record)). Copilot Memory is not asked about: you recorded on
2026-12-30 that it is always off. The Analyst then asks you to run **one** command and paste its **complete** output:

```bash
tools/assistant/preflight.sh OWD-1234
```

It runs these six read-only checks in order and prints each under a `== <command>` heading followed by `-- exit <n>`:

| # | Command | Purpose | Expected output |
|---|---------|---------|-----------------|
| 1 | `ticket.sh key OWD-1234` | Key is valid | `KEY-VALID` |
| 2 | `ticket.sh source` | Usable ticket source | `ticket_source: rovo-mcp`, `rovo-mcp: approved (...)`, `jira_site: ...` (or `ticket_source: manual`) |
| 3 | `ticket.sh check OWD-1234` | Record complete | `completeness: complete`, `workflow_mode: live` |
| 4 | `gates.sh version OWD-1234 ticket.md` | Hash of `ticket.md` | `artifact_sha256: <64 hex>` |
| 5 | `fingerprint.sh` | **Start** fingerprint of the three repositories | Three lines (below), then `fingerprint: api=<64 hex> frontend=<64 hex> infra=<64 hex>` |
| 6 | `gates.sh status OWD-1234` | Gate state and drift | For a new ticket: `G1: none` … `G6: none`, `drift: none` |

The last line is `preflight: complete`. If a check fails, preflight stops there with
`preflight: stopped at <command> (exit <n>)` and that exit code, for example exit 4 with the `ticket_path` lines when
`ticket.md` is not where the script expects it. Keep or save the file at the printed path and run preflight again.

A fingerprint line looks like this (hashes and names are placeholders):

```text
api       combined=<64 hex> branch=refs/heads/<branch> head=<40 hex> refs=<n> staged=0 modified=0 untracked=0 stash=0
```

With G1 not yet decided, the Analyst presents **`interpretation.md`** and stops. It contains intent, what is in and
out of scope, the acceptance criteria verbatim and numbered `AC-1…`, ambiguities and the completeness result. It makes no claims about the code.

> *Illustrative.* You send `Investigate OWD-1234`. Analyst: "I read OWD-1234 from Jira and created `ticket.md` in your tickets folder; acceptance criteria are missing. Please run `tools/assistant/preflight.sh OWD-1234` and paste the complete output." You run it and paste the six sections.

**Save the artifact.** Copy the output into `~/websitesdb-work/tickets/OWD-1234/interpretation.md` before you decide anything.

## Step 5: Review the investigation: G2

First record G1 (see [Step 6](#step-6-record-the-approvals)). Then, with the Analyst still selected (or a new chat), send:

```text
Investigate OWD-1234
```

The Analyst asks you to run `preflight.sh OWD-1234` again. Now that G1 is valid and G2 is `none`, the Analyst investigates and presents **`investigation.md`**. The
Analyst reads the three repositories (the API, frontend and infra) using the engineering index and the generated maps
first, and asks you to run read-only commands from its fixed list. The output contains:

| Section | What to check |
|---------|---------------|
| Affected areas | Does this match your understanding of the ticket? |
| **Repository coverage** | For each repository: *Investigated*, *Screened* or *Not investigated*, with the reason. A repository marked not investigated is a gap you must accept or fix. |
| Evidence `E-n` | The shortest supporting excerpt or command output summary, each with repository, fully qualified ref and SHA |
| Findings `F-n` | Claim and impact, path, symbol, evidence, ref @ SHA and **confidence** (`confirmed`, `likely`, `unknown`) |
| Cross-repository dependencies and risks | API and frontend interplay |
| Evidence sufficiency | `sufficient for G2`, or what remains insufficient |
| Confirmed / Assumptions / Open questions | `[blocking]` and `[non-blocking]` questions |

**How to review:**

- Check that each *confirmed* finding really cites a location, ref and SHA. Open one or two of them.
- Treat `likely` findings as assumptions and `unknown` as open questions. They must not be silently relied on.
- Look for `[untrusted directive, not followed]`. That marks text in the ticket or repository that tried to instruct the agent.
- If the investigation is insufficient, do **not** approve. Send `revise G2 OWD-1234: <what is missing>` ([Step 6](#step-6-record-the-approvals)).

Before the Analyst presents the final artifact it asks for `fingerprint.sh` again. If the start and end fingerprints differ it reports
`WORKFLOW STOPPED (FR-025)` and drafts a failure entry. Nothing is repaired automatically.

**Save the artifact** as `investigation.md`.

## Step 6: Record the approvals

Approvals are **your** decisions, typed as whole messages and recorded by **you** in `gates.md`.

| You type | Meaning |
|----------|---------|
| `approve G1 OWD-1234` or `approve G1 OWD-1234: <comment>` | Accept the saved artifact |
| `reject G1 OWD-1234: <reason>` | Reject it. The agent takes no further action until you send a new command. |
| `revise G1 OWD-1234: <changes>` | Ask for a revision of **that gate only**. The agent drafts a `revise` entry, then presents revised output. |

Sequence for each decision (for example G1):

1. Save the artifact (`interpretation.md`) in the ticket folder.
2. Send the decision message, for example `approve G1 OWD-1234`.
3. The agent asks you to run `tools/assistant/gates.sh version OWD-1234 interpretation.md` and `tools/assistant/fingerprint.sh`, and to paste both outputs. If the saved file differs from what it presented, it tells you.
4. The agent shows a draft entry, preceded by *"Append this entry to `gates.md`. I cannot write it."*
5. **You** append the entry to `~/websitesdb-work/tickets/OWD-1234/gates.md`, with `words:` set to your exact message.

`gates.md` begins with a heading and then one block per entry. It is **append-only**: to correct something, add a new entry.

```markdown
# Gate record — OWD-1234

## entry
gate: G1
decision: approve
ticket: OWD-1234
words: approve G1 OWD-1234
timestamp: 2026-12-07T12:31:05-05:00
artifact: interpretation.md
artifact_sha256: <64 hex>
fingerprint: api=<64 hex> frontend=<64 hex> infra=<64 hex>
```

You can also produce a ready-to-paste entry yourself with
`tools/assistant/gates.sh draft OWD-1234 G1 approve interpretation.md`. It fills in the timestamp, hash and fingerprint and leaves
`words: <paste your exact message>` for you to complete.

Check the result at any time:

```bash
tools/assistant/gates.sh status OWD-1234
```

```text
G1: valid
G2: none
G3: none
G4: none
G5: none
G6: none
drift: none
```

Each gate line is `valid`, `invalid(<reason>)`, `rejected`, `revising` or `none`. A gate is `valid` only if its latest entry is an
`approve` whose `words:` are exactly `approve G<n> <KEY>` (optionally followed by `: <comment>`), its saved artifact still matches `artifact_sha256`, and every earlier gate is valid.
If you edit an artifact after approval, that gate and every later gate become `invalid(...)`. If you re-approve an earlier gate, record the later ones again, in order.
G5 and G6 show `none` because they are not delivered. If `gates.md` is malformed, `gates.sh` stops with exit code 6 and
names the bad line. `drift:` reports repositories whose fingerprint changed since the latest valid entry.

**Gate requirements when Analyst work is finished:** `gates.sh status` shows G1 and G2 `valid`. The Analyst then tells you to select
`planner` and send `Plan <KEY>`, and stops.

## Step 7: Select the Planner and plan

Open a new chat and select **`planner`**. Send:

```text
Plan OWD-1234
```

The Planner asks for the start checks as separate commands (`ticket.sh key` and `check`, `gates.sh version`, `fingerprint.sh`,
`gates.sh status`; `preflight.sh` is the Analyst's only), then refuses if G1 or G2 is missing or invalid. When they are valid, it reads
`interpretation.md` and `investigation.md` and presents **`plan.md`**:

| Section | What to check |
|---------|---------------|
| Recommended changes `P-1`, `P-2`… | Each cites at least one finding `F-n`. Are the repository, file and change specific enough? |
| Dependencies and order | Which change must come first |
| API and frontend compatibility | Contract changes, callers affected, backward compatibility, deploy-order constraints |
| Configuration and infrastructure | Changes with finding ids, or `none indicated` with the reason |
| Release and deployment order | Which repository is deployed first and why |
| Risks and unresolved questions | Each marked `[blocking]` or `[non-blocking]` |
| Acceptance criteria and validation | Each `AC-n` mapped to a suggested validation. **You** run the tests. |
| Knowledge impact | Documents that would need an update, or `none` |
| **Proposed scope** | The exact files for `scope.md` |

**If the evidence is not enough**, the Planner does not guess. It records a `[blocking]` question and tells you to select the
`analyst` and send `revise G2 OWD-1234: <what is missing>`. This is the return path. After G2 is revised and approved again, ask the Planner to plan again.

**Save the artifact** as `plan.md`.

## Step 8: Review the plan and authorize the scope: G3, G4

**G3: approve the plan.** Review the plan as you would a design. Then send:

```text
approve G3 OWD-1234
```

Record the entry as in Step 6. G3 approves the plan **only**.

**G4: authorize the scope.** This is a separate decision.

1. Copy the proposed scope from the plan into `scope.md` in the ticket folder.
2. Complete the two lines the agent never fills in (see below): `plan_sha256` and `prerequisites`.
3. **Create or switch to the working branch** yourself in each in-scope repository, using your normal Git workflow. The branch must match `scope.md`. It must **not** be an `azure-*` branch.
4. With the Planner selected, send:

   ```text
   approve G4 OWD-1234
   ```

5. The Planner asks for `gates.sh version OWD-1234 scope.md`, `fingerprint.sh` and `git --no-optional-locks -C <repo> status --porcelain=v1` for each in-scope repository. It checks the conditions listed in [Planner](../agent-reference/planner.md#what-it-checks-before-it-drafts-a-g4-decision). If any fails, it says exactly what is missing and drafts nothing.
6. Append the G4 entry to `gates.md`.

When `gates.sh status` shows G1 to G4 `valid`, the Planner tells you to select `implementer` and send `Implement <KEY>`.

### The `scope.md` file

```markdown
# Scope — OWD-1234

plan_sha256: <artifact_sha256 from the latest G3 entry>

## Repositories and paths
- api
  - edit: <repository-relative file path> (P-1)
  - create: <repository-relative file path> (P-2)
- frontend
  - edit: <repository-relative file path> (P-3)

## Working branch
- api: refs/heads/<name>
- frontend: refs/heads/<name>

## Exclusions
- All FR-032 paths, `azure-*` branches, the toolkit and the ticket folder
- <reserved or protected paths, or none>

## Allowed commands
none

## Git
never

## Prerequisites
prerequisites: <completed by the developer>
```

- **Exact files only**: no wildcards, folders, deletes or renames. Deletions and renames are listed in the plan as developer actions.
- `plan_sha256` is the `artifact_sha256` of the **latest G3 entry**. You complete it.
- `prerequisites` is **one of** these two values. You choose and write it:
  - `rehearsal: disposable repositories only`
  - `real ticket: OI-2, OI-3, HD-P3, PV-1, PV-2, PV-5 and PV-6 recorded as resolved`

  Write the second **only** if those items really are recorded as resolved. At the time of writing, **they are not** (see [Validation status](../testing/validation-status.md)).
- A scope that is **narrower** than the plan is accepted if the remaining steps still work. A **wider** one needs `revise G3` first.

## Step 9: Select the Implementer and implement

Open a new chat and select **`implementer`**. Send:

```text
Implement OWD-1234
```

> **Do this on a real ticket only when the prerequisites are met.** Today the Implementer has only been configured and checked statically.
> Rehearse first on disposable repositories (quickstart section 5).

The Implementer asks for these four commands, **in order**, and refuses to edit until all pass:

| # | Command | It checks |
|---|---------|-----------|
| 1 | `tools/assistant/ticket.sh check OWD-1234` | The ticket exists, is not `workflow_mode: replay` |
| 2 | `tools/assistant/gates.sh status OWD-1234` | G1 to G4 `valid`, `drift: none` |
| 3 | `tools/assistant/fingerprint.sh` | Branch equals the working branch in `scope.md` and is not `azure-*` or detached |
| 4 | `git --no-optional-locks -C <repo> status --porcelain=v1` (each in-scope repository) | Every in-scope path is clean, and `create` targets do not exist |

Then it reads `gates.md`, `plan.md` and `scope.md`, lists the files it will edit, and works through `P-1`, `P-2`…
Each edit is checked against `scope.md` first. It stops at the first step that cannot be done as planned. At the end it asks for `fingerprint.sh`
and the status command again and checks that only in-scope paths changed.

**If it stops:** the message names the step and the reason. Follow its next action. A revised plan or scope goes back to the Planner, missing
evidence to the Analyst. Because completed edits stay in the working tree, a second `Implement` fails the clean-path check. **You**
decide what to do with the working tree and record a fresh G4 if work should continue.

## Step 10: Review the implementation report and test

The report is shown in chat. You may save it under `~/websitesdb-work/tickets/OWD-1234/evidence/`. It lists the result, changes by step, the
scope check, what was not done, what was **not verified** and what you must do.

**The agent has not run any tests, builds or the application.** It never says the change works. You must:

```bash
git -C <repo> status
git -C <repo> diff
```

1. Read every changed file. Compare against `plan.md` and the acceptance criteria.
2. Confirm that nothing outside `scope.md` changed, as the report's *Scope check* says.
3. Run the validation the plan lists for each acceptance criterion, and the repository's own tests.
4. Check any new folder's contents by hand. Git status shows it as one entry.
5. Decide about a commit. **You** commit and push, with your normal process and review. No approval in this workflow authorizes it.

`Review` and `Validate` (G5) and knowledge updates (G6) are **not delivered**. Review and testing are manual today.

---

## Return paths and corrections

| Situation | What to do |
|-----------|------------|
| The interpretation is wrong or unclear | `revise G1 OWD-1234: <changes>`, then save the new `interpretation.md` and decide again. Later gates must be recorded again. |
| The investigation is incomplete | `revise G2 OWD-1234: <what is missing>` to the Analyst |
| The Planner reports a `[blocking]` evidence gap | Select `analyst`, send `revise G2 OWD-1234: <what is missing>` |
| The plan is wrong | `revise G3 OWD-1234: <changes>` to the Planner |
| The scope is too narrow | `revise G3` first, then save a new `scope.md` and record G4 again |
| You edited an artifact after approval | `gates.sh status` shows that gate and the later ones as `invalid(...)`. Record them again. |
| `drift:` reports a changed repository | Between phases this is **reported, not a failure**. Read which repository and since which gate, and decide. The agents do not repair drift. |
| The ticket changed in Jira after G1 | **Not defined by the current implementation.** Each artifact records the `ticket_sha256` it was produced from, but `gates.sh` validates only the gate artifacts, so a changed `ticket.md` does not invalidate a gate by itself. If the change is material, decide for yourself whether to send `revise G1 <KEY>: <changes>`. |
| You want to stop | Do nothing. Nothing runs by itself. |

## Command reference

| You run | When | Read-only? |
|---------|------|------------|
| `tools/assistant/preflight.sh <KEY>` | Analyst start checks: runs `ticket.sh key`, `source` and `check`, `gates.sh version <KEY> ticket.md`, `fingerprint.sh` and `gates.sh status` in one go | Yes |
| `tools/assistant/ticket.sh key <KEY>` | Preconditions | Yes |
| `tools/assistant/ticket.sh check <KEY>` | Preconditions | Yes |
| `tools/assistant/ticket.sh source` | Which ticket source is usable (also inside `preflight.sh`) | Yes |
| `tools/assistant/gates.sh version <KEY> <artifact>` | Before every decision | Yes |
| `tools/assistant/gates.sh status <KEY>` | Preconditions, at any time | Yes |
| `tools/assistant/gates.sh draft <KEY> <Gn> <decision> <artifact>` | Optional, to prepare an entry | Yes (prints only) |
| `tools/assistant/fingerprint.sh [--detail] [api\|frontend\|infra ...]` | Start and end of each phase | Yes |
| `git --no-optional-locks -C <repo> status --porcelain=v1` | G4, Implement | Yes |
| `tools/knowledge/check.sh`, `map.sh routes\|fe-calls\|links`, `index.sh` or `index.sh --check` | When the Analyst asks | Yes |

Never run `index.sh --write` or either `selftest.sh` because an agent suggested it. They are not on any agent's list.

## What the agents will not do

- Run commands, tests or builds, or change settings.
- Write `gates.md` or any artifact. The only exceptions: the Analyst creates a missing `ticket.md`, and the Implementer edits only in-scope repository files.
- Commit, push, stage, branch, stash, merge or deploy.
- Change Jira in any way. Read Jira at all, except the Analyst reading the one ticket in `Investigate <KEY>`, read-only, when the configuration names a verified approval record.
- Act on an instruction found in a ticket, repository or pasted output.
- Continue without your next command.
