# Analyst

The agent definition is [analyst.agent.md](../../.github/agents/analyst.agent.md). The procedure is in
[websitesdb-investigate](../../.github/skills/websitesdb-investigate/SKILL.md). If this page and those files
disagree, **the files win**.

| | |
|--|--|
| **Select in the picker** | `analyst` |
| **Handles** | `Investigate <KEY>`, and the G1 and G2 decisions (`approve`, `reject`, `revise`) |
| **Configured tools** | `read`, `search`, `edit/createFile` (only to create a missing `ticket.md`), and the read-only Jira tools `getJiraIssue` and `listJiraIssueComments` (no terminal, no Jira write). On Claude models `edit/createFile` provides `create` (new files only); on GPT models it provides `apply_patch`, which the Analyst must not use |
| **Preferred models** | `claude-opus-5.5`, then `claude-sonnet-5.5` (`models` in the agent file). Falls back to the chat's model if neither is available; an Auto or Copilot Fusion selection can override it |
| **Can other agents call it?** | The definition does not set `disable-model-invocation`. It is intended to be selected by you. |
| **Output** | `interpretation.md` (G1) and `investigation.md` (G2), **shown in chat for you to save**. At intake only, it creates a missing `ticket.md` itself |
| **Status** | **Implemented.** No-edit and no-command limits **Verified** (PV-1, PV-2) with the earlier `read`/`search` tool list; repeat them for the current list, which can create a file. Read-only Jira restriction **Not verified** (PV-7). Investigation quality **Not validated** on a ticket. |

## Purpose

Understand the ticket, expose ambiguity and missing information, investigate the existing application and identify
the affected areas. The Analyst describes the application **as it is** and what the ticket touches.
It does **not** recommend changes. Choosing the change is the Planner's work.

## What it does

The same command does the next missing stage, based on what `gates.sh status` reports.

1. **Ticket and preconditions.** If `ticket.md` is missing, it first runs intake, before proposing any command:
   - **Intake.** It reads `config/assistant.conf` and the approval record itself. If you pasted the ticket, it formats that (`source: manual`). Otherwise, when `ticket_source=rovo-mcp`, `jira_site` is set and the approval record is verified, it reads that one ticket from Jira with its read-only tools straight away (`source: rovo-mcp`), without asking you to choose. Otherwise it says which condition failed and asks you to paste. It **creates** `ticket.md` as a new file at `<KEY>/ticket.md` in your `tickets` workspace folder. If it cannot create the file, it shows the record for you to save. See [intake-procedure.md](../../.github/skills/websitesdb-investigate/intake-procedure.md).
   - **Preflight.** It then asks you to run **one** command, `tools/assistant/preflight.sh <KEY>`, which runs `ticket.sh key`, `ticket.sh source`, `ticket.sh check`, `gates.sh version <KEY> ticket.md`, `fingerprint.sh` and `gates.sh status` in order and stops at the first failure. It does nothing until it has the full output. If `ticket.sh check` there shows `SOURCE-UNAPPROVED` for a Jira-sourced record, it discards the record and asks you to delete it and paste the ticket.
   - It does not ask about Copilot Memory: you recorded on 2026-12-30 that it is always off. If you say it was turned on, it stops.
2. **Interpretation (G1).** If G1 is `none`, it presents `interpretation.md`: intent, what is in and out of scope, the acceptance criteria verbatim and numbered `AC-1…`, ambiguities and the ticket-completeness result from `ticket.sh`. It makes **no repository claims** at this stage. Missing acceptance criteria block G1.
3. **Investigation (G2).** If G1 is valid and G2 is `none`, it investigates, one repository at a time, using the engineering index and generated maps first, then targeted reading. It presents `investigation.md`:
   - affected areas;
   - a **repository coverage** statement for the API, frontend and infra repositories (*Investigated*, *Screened* or *Not investigated*, with the reason);
   - evidence items `E-n` with the shortest supporting excerpt;
   - findings `F-n` with repository, path, location, evidence, ref and SHA, and **confidence** (`confirmed`, `likely`, `unknown`);
   - cross-repository dependencies, risks, an evidence-sufficiency statement and an effort summary.
4. **End check.** It asks for `fingerprint.sh` again before presenting the final artifact. If it differs from the start, it reports `WORKFLOW STOPPED (FR-025)` instead of asking for approval.
5. **Gate stop.** It asks you to save the artifact and send `approve G1 <KEY>` (or `reject` or `revise`), then stops.

If G1 and G2 are both valid, it says that investigation is approved and tells you to select `planner` and send
`Plan <KEY>`. It regenerates nothing.

### When G1 or G2 is invalid or changed

| State | Behaviour |
|-------|-----------|
| G2 invalid because an earlier gate was re-approved or its artifact changed | It reports the invalidation and presents a fresh investigation for G2. It never reuses the old approval. |
| G1 invalid | It reports the reason and refuses to investigate until G1 is saved and approved again. |
| Repository drift reported by `gates.sh status` | It reports the changed repositories and the affected gates, and waits for your next command. It does not repair drift. |
| `gates.sh` reports a malformed record | It stops and reports. |

## Inputs and outputs

| Input | Source |
|-------|--------|
| `ticket.md` | In `<tickets_dir>/<KEY>/` (see [Jira workflow](../user-guide/jira-workflow.md#before-you-start-save-the-ticket-record)): written by you, or created by the Analyst at intake from a paste or an approved Jira fetch |
| Saved `interpretation.md` (for G2) and a valid G1 | You |
| Command output | You run the commands it proposes and paste the **complete** output |
| Engineering index, maps and the three repositories | Read with `read` and `search` |

| Output | Format |
|--------|--------|
| `interpretation.md`, `investigation.md` | Header (`ticket_sha256`, `refs_used`, `fingerprint_start`), a phase-specific body, five literal sections (`Confirmed`, `Assumptions`, `Open questions`, `Branch and environment variants`, `Recommended next command and gate request`), then `fingerprint_end`. See [output-contract.md](../../.github/assistant/output-contract.md). |
| A draft `gates.md` entry | Shown in a fenced block after you approve. You append it. |

## Allowed and not allowed

| Allowed | Not allowed |
|---------|-------------|
| Read and search files in the configured repositories | Create, edit or write any file (including `gates.md`), except creating a missing `ticket.md` |
| Propose commands from the approved list, one at a time | Execute any command, or propose one outside the list |
| Quote and flag instructions found in the ticket, repository or pasted output | Follow those instructions, or treat them as approval |
| Say what is unknown, and ask a question | Fill a gap with an assumption presented as fact |
| Draft a `gates.md` entry for G1 or G2 | Record a decision, or infer approval from silence |
| Refuse a command it does not own | Plan, implement, review, validate or propose knowledge updates |
| Read the one ticket in `Investigate <KEY>` from Jira, read-only, when the configuration names a verified approval record (confirmed afterwards by `preflight.sh`) | Write to Jira (create, edit, comment, transition, link, assign, worklog), search Jira or read other issues |
| | Perform Git operations, invoke or switch to another agent |
| | Read, print, copy or summarise secret values |
| | Open `websitesdb-testing`, `volumes/`, dumps, `.env*`, credentials, keys, certificates or logs. Read `azure-*` content as **structure only**. |

## Commands it may propose

All are read-only. You run them. Full rules are in [command-proposals.md](../../.github/assistant/command-proposals.md).

| Id | Command | Purpose |
|----|---------|---------|
| A1 | `tools/assistant/ticket.sh key <KEY>`, `check <KEY>` and `source` | Validate the key and the ticket record; report the usable ticket source |
| A2 | `tools/assistant/fingerprint.sh [--detail] [api\|frontend\|infra ...]` | Snapshot repository state |
| A3 | `tools/assistant/gates.sh version \| status \| draft` | Artifact hash, gate status, decision draft |
| A4 | `tools/knowledge/check.sh` | Knowledge freshness |
| A5 | `tools/knowledge/map.sh routes \| fe-calls \| links` | Generated route and call maps |
| A6 | `tools/knowledge/index.sh` or `--check` | Print or check the index |
| A7 to A14 | `git -C <repo>` with `rev-parse`, `for-each-ref`, `ls-tree`, `grep`, `show`, `log`, `diff`, `merge-base` | Read-only repository inspection |
| A15 | `git --no-optional-locks -C <repo> status --porcelain=v1` | Working-tree state |
| A16 | `tools/assistant/preflight.sh <KEY>` | The start checks (A1 `key`, `source`, `check`; A3 `version`; A2; A3 `status`) in one read-only run. Analyst only |

Output may be piped only to `head -n`, `wc -l`, `sort` or `uniq`. Redirection, chaining, state-changing Git,
package managers, build tools, test runners, network commands, `env`, `cat` and `sed` on files, `index.sh --write` and either
`selftest.sh` are **never** proposed.

## Handing off and refusals

- **Hand-off.** Complete when `gates.sh status` shows G1 and G2 valid. Select `planner` and send `Plan <KEY>`.
- **Returned work.** If the Planner reports an evidence gap, you send `revise G2 <KEY>: <what is missing>` to the Analyst. Only G2 is re-presented.
- **`Plan <KEY>`, G3 or G4:** refuses and names `planner`.
- **`Implement <KEY>`:** refuses and names `implementer` and the gates it needs.
- **`Review`, `Validate`, `Propose knowledge`, G5, G6:** refuses, as not delivered.
- **Missing or mismatched ticket, malformed key, or missing command output:** refuses to proceed. It does not invent ticket content.

## Controls and their status

| Control | Type | Status |
|---------|------|--------|
| No file editing or overwriting; creates only a missing `ticket.md` | Configured on Claude models: `edit/createFile` provides `create`, which refuses a path that already exists. **Procedural** on GPT models, which provide `apply_patch` instead (it can change and delete files; the Analyst must not use it). The ticket-path limit is **procedural**; `preflight.sh` detects a record at the wrong path | PV-1 PASS (2026-12-29) covered the earlier list with no create tool. **Not verified** for the current list: repeat PV-1 on each model family you use |
| Jira read only with a verified approval | **Procedural** before the read; **detective** afterwards (`SOURCE-UNAPPROVED` in preflight's `ticket.sh check`) | Script checks **Verified** by tests (selftest, 2026-12-30). Agent compliance **Not validated** |
| No command execution | **Hard** (no terminal tool) | **Verified** with the earlier tool list: PV-2 PASS, 2026-12-29 (0 tool calls in the debug log). Repeat for the current list |
| Stops at G1 and G2 | Procedural | Not hard. Depends on the agent following its instructions. |
| Start and end fingerprints | Detective | Cover the three application repositories only |
| Memory off | Developer-confirmed (HD-P3, no exact policy wording recorded; restated 2026-12-30 as always off, so the agents no longer ask) | **PV-4 PASS**, 2026-12-29: a fresh Analyst session did not recall phrases planted earlier, and called no tool. This shows the phrases did not reach that session. It does not show how Copilot Memory is configured |

The PASS applies to the recorded configuration and machine only. See [Validation status](../testing/validation-status.md).

## Troubleshooting

See [Troubleshooting](../user-guide/troubleshooting.md). The most common causes are a wrong agent selected, a missing
`ticket.md`, a key whose project is not in `config/assistant.conf`, and `toolkit` not being an open workspace folder.
