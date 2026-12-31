# Contract: Read-Only Command Proposal List (allowlist)

**Spec**: FR-013, FR-016, FR-031, FR-043, FC-04 | **Resolves**: OI-6 (amended and approved 2026-12-09; see Status). **Status**: Amended FR-032/FR-033 clarifications approved by the prototype owner on 2026-12-09. The prototype owner's exact words:

> I approve the latest FR-032 and FR-033 clarifications in the amended analyst allowlist.
>
> Specifically, I approve:
> 1. Excluding credentials paths and files from discovery, evidence, maps, and knowledge generation.
> 2. Excluding nested `websitesdb-api/` and `websitesdb-frontend/` content when searching or scoping `websitesdb-infra`.
> 3. Applying structure-only restrictions to all `azure-*` refs and all operations that could expose substantive content.
>
> I approve the corresponding synchronized command-proposals wording and the runtime enforcement changes in `lib.sh` and its regression tests.
>
> This approval does not authorize additional commands, CLI arguments, or Analyst permissions. The Analyst remains limited to `read` and `search`.
>
> Previous approval (2026-12-09): "I approve both proposed amendments: FR-031 repository-scope clarification and the replacement Analyst allowlist repository-scope wording." The exact words are recorded in the preceding T003 validation-log entry. That approval did not cover these FR-032/FR-033 clarifications.
>
> Previous approval (2026-12-07): "I approve the Analyst Read-Only Command Proposal List (`contracts/analyst-allowlist.md`), including the A3, A8 and A11 clarifications. The A11 deny-list check is understood to be procedural, and uncertain paths must be refused." That approval did not cover the 2026-12-09 amendments.

## Amendment 2026-12-29: use by the Planner and Implementer

The prototype owner selected the option "Planner: existing read-only list; Implementer: fixed read-only pre-checks" in the decision form on 2026-12-29. No command is added. The prototype owner re-approved the amended specification on 2026-12-29; see the spec's Human Decisions.

| Agent | May propose |
|-------|-------------|
| Analyst | A1 to A15, as approved above; A16 from amendment 2026-12-30c |
| Planner | A1 to A15, but only for its preconditions, gate drafts, and re-checks of locations that an approved finding cites |
| Implementer | Only A1 `ticket.sh check`, A2, A3 `gates.sh status`, and A15 |

Every rule, restriction and prohibition below that names the Analyst applies equally to the Planner and the Implementer. The Hard control in the last table applies to each agent only after its own check passes: PV-1 and PV-2 (Analyst), PV-5 (Planner), PV-6 (Implementer).

## Amendment 2026-12-30 (OWD-1632): approved Jira intake

**Status: approved by the prototype owner on 2026-12-30.** His exact words, in reply to the summary of the Jira intake changes: "approved, check and lets get this".

- A1 gains `ticket.sh source`. It reads only `config/assistant.conf` and the decision record it names, prints no ticket data, and exits 0 for any loadable configuration, including every fallback to manual.
- The Analyst's tools gain two read-only Jira tools, `getJiraIssue` and `listJiraIssueComments`, used only for intake of the ticket in `Investigate <KEY>` and only after `ticket.sh source` reports `rovo-mcp: approved`. The Planner and the Implementer gain no tools (FR-011). No command is added for any agent beyond `ticket.sh source`.
- Enabling `rovo-mcp` still needs the FR-010 class A decision record (`docs/engineering/decisions/jira-rovo-ticket-source.md`) set to `status: verified` by a human. The read-only Jira restriction is **Hard** only after PV-7 passes.

## Amendment 2026-12-30b: the Analyst creates the missing ticket record

**Status: approved by the prototype owner on 2026-12-30.** He chose option A ("the Analyst writes `ticket.md` itself with the create-only tool, then continues to G1") in the decision form. His exact words: "when i paste the content of the ticket wahtieve i have n the planner chat, i want it to write the ticket thing not it ask me to write basedon what i gave and then work on it in the flow" and "the flow else remains the same just this addition for the analyst as this is the first step right?". This supersedes the statement in the 2026-12-09 approval that the Analyst remains limited to `read` and `search`, for this one tool only.

- The Analyst gains one write tool, `edit/createFile`, used only during intake to create the missing ticket record at exactly the `ticket_path` that `ticket.sh check` printed with `TICKET-MISSING`. It never edits, overwrites or deletes a file, and it presents every other artifact in chat as before. The Planner and the Implementer gain nothing.
- `ticket.sh check` prints `ticket_path: <tickets_dir>/<KEY>/ticket.md` after `TICKET-MISSING`, and under WSL also `ticket_path_windows:` (the same file as VS Code on Windows names it). No command is added.
- After creating the record, the Analyst continues the Investigate preconditions in the same turn and stops at G1 as before. The rest of the flow is unchanged.
- `createFile` refuses to replace a file that has content, but it is not limited to a path: the `ticket_path` limit is **procedural**. A stray new file in an application repository is **detected** by the end fingerprint; one in the toolkit or tickets folders is not. PV-0 to PV-2 must be repeated for the new tool list.

## Amendment 2026-12-30c: Jira first, then one combined check

**Status: approved by the prototype owner on 2026-12-30** in the decision form, after he asked: "I want it to analyse the ticket when i say the ticket number nd jira issue so that it can use the jira mcp to see that issue and then work on the flow it needs". He chose "jira-first" for when the Jira read happens and "yes" to combining the start checks into one command. On Copilot Memory he answered: "i dont think they need to aks again its alwasys off".

- On `Investigate <KEY>`, when `ticket.md` is missing, the Analyst reads `config/assistant.conf` and the approval record it names before any command. If `ticket_source=rovo-mcp`, `jira_site` is set and the record is class A with `status: verified`, it reads the one ticket from Jira with the two tools of the 2026-12-30 amendment, without asking first. A ticket the developer has already pasted takes precedence; otherwise it falls back to paste intake. It creates the record with `createFile` at `<KEY>/ticket.md` in the configured tickets folder. This supersedes "only after `ticket.sh source` reports `rovo-mcp: approved`" in the 2026-12-30 amendment and "at exactly the `ticket_path` that `ticket.sh check` printed" in amendment 2026-12-30b; the printed `ticket_path` is still used when that output is already in the chat.
- **A16** is added for the Analyst only: `tools/assistant/preflight.sh <KEY>`. It runs, read-only and in this order, `ticket.sh key <KEY>`, `ticket.sh source`, `ticket.sh check <KEY>`, `gates.sh version <KEY> ticket.md`, `fingerprint.sh` and `gates.sh status <KEY>`. It prints each output under a `== <command>` heading with `-- exit <n>`, and stops at the first non-zero exit with that exit code. It adds no capability beyond A1 to A3. The Planner and the Implementer do not gain it.
- The approval check before the Jira read is **procedural**. A `source: rovo-mcp` record without a verified approval is **detected** afterwards: the `ticket.sh check` step of preflight prints `SOURCE-UNAPPROVED`, and the Analyst then discards the record and asks for paste intake. A record at the wrong path is **detected** by preflight's `TICKET-MISSING`.
- The agents no longer ask the developer to confirm Copilot Memory (HD-P3); they stop if the developer says it was turned on.
- The end-of-phase fingerprint and the approval-time checks are unchanged. The read-only Jira restriction is still **Hard** only after PV-7 passes, and PV-0 to PV-2 must still be repeated.

## Amendment 2026-12-30d: the Analyst's write tool depends on the model

**Status: approved by the prototype owner on 2026-12-30**, after the first Jira-first run (OWD-1626) read the ticket but did not create `ticket.md` ("the permitted `createFile` tool isn't available here"). His words: "it fetched the tickdet right and wrote the ticket as well but couldnt write in the directory" and "Lets solve this , the first thing and then i can run the script". In the decision form he chose "fusion-plus-preference" ("Keep Fusion; add a Claude preference that falls back to Fusion"), after saying "i think fusion we can use because if we limit this model might be deprecating".

- **Finding (from the Copilot CLI session logs of the Analyst's runs on 2026-12-30; not a formal PV-0 run).** The harness turns `edit/createFile` into a different tool depending on the model. On claude-opus-5.5 the Analyst's runtime tools were `view`, `grep`, `glob`, `create`, the two Jira tools, `skill`, `sql` and `tool_search_tool`. On gpt-6-luna, which Copilot Fusion chose for OWD-1626, they were `view`, `rg`, `glob`, `apply_patch`, the two Jira tools, `skill` and `sql`. GPT models have no `create` tool, so the Analyst found no `createFile` and, as its procedure required, presented the record in chat.
- **Correction.** Since amendment 2026-12-30b, on GPT models the Analyst has held `apply_patch`, which can also change and delete files. The statement that its only write tool "refuses to replace a file that has content" held only on Claude models. On GPT models the new-file-only limit is **procedural**.
- The Analyst's agent file now prefers Claude: `models: ['claude-opus-5.5', 'claude-sonnet-5.5']`. If neither is available (for example, retired or not in the plan), the runtime falls back to the chat's own model. When the chat's model is Auto or Copilot Fusion, that selection can override the preference, so a GPT model can still run the Analyst.
- The Analyst writes only with `create` (or `createFile`), never with `apply_patch` or another tool. Without a create tool it presents the record in chat for the developer to save, and says that choosing a Claude model lets the next Analyst chat create it. The path limit stays **procedural** on every model.
- The Jira intake now asks `getJiraIssue` for Markdown (`responseContentFormat: markdown`), the tool's default. For OWD-1626 the call passed no format, yet Jira returned the description as HTML: Jira does this when a body holds something Markdown cannot show. The Analyst copies such a body verbatim and says so.
- PV-0 to PV-2 must be repeated for this tool list on each model family the developer uses.

## Operation

The Analyst has **no terminal tool** and never executes a command (HD-P1, option C).

- **What the Analyst does**: proposes only the commands below, one per message block, written out exactly.
- **What the developer does**: decides whether to run each one, runs it in their own terminal, and pastes the output back into the chat.
- **Output**: stays in chat. The developer saves it under `evidence/` only when a claim depends on it.
- **Citations**: the Analyst cites pasted output as a reproducible command, labelled "run by developer" (FR-043).

## Allowed commands

Repository scope is explicit for application-source searches. A7–A15 use the existing `-C <repo>` forms. A5 uses the fixed mapping defined in FR-031, with paths resolved through `config/repos.conf`. A1 and A3 use the configured ticket directory; A6 uses the configured knowledge-documents directory; A2 and A4 retain their documented selectors and defaults. Do not add unsupported repository arguments.

| # | Command form | Purpose |
|---|--------------|---------|
| A1 | `tools/assistant/ticket.sh key <KEY>` / `ticket.sh check <KEY>` / `ticket.sh source` | Key and ticket-record checks; the usable ticket source (`source` per the 2026-12-30 amendment) |
| A2 | `tools/assistant/fingerprint.sh [--detail] [api\|frontend\|infra ...]` | Fingerprint of the repositories (FR-025) |
| A3 | `tools/assistant/gates.sh version\|status\|draft <args>` | Artifact version, gate validity and entry drafts. `draft` only prints a proposed entry; it never writes to `gates.md`. |
| A4 | `tools/knowledge/check.sh [--doc ID]... [--at REPO=REF]... [--brief]` | Document freshness. Not used in the replay. |
| A5 | `tools/knowledge/map.sh routes\|fe-calls\|links <ref options>` | Generated maps |
| A6 | `tools/knowledge/index.sh` (no flags) or `index.sh --check` | Print or check the INDEX. Not used in the replay. |
| A7 | `git -C <repo> rev-parse --verify -q <ref>^{commit}` | Resolve a ref to its full SHA |
| A8 | `git -C <repo> for-each-ref --format='%(refname) %(objectname)' [<pattern>]` | List refs. The `branch` and `tag` subcommands are prohibited by policy (see "Never allowed"); A8 is the only way to list refs. |
| A9 | `git -C <repo> ls-tree -r --name-only <ref> [-- <path>]` | List files at a ref |
| A10 | `git -C <repo> grep -n [-i] [-w] -e <pattern> <ref> [-- <pathspec>]` | Source search at a named ref |
| A11 | `git -C <repo> show <ref>:<path>` | Read a file at a ref (allowed paths only; see the restrictions below). Before proposing A11, the Analyst must check `<path>` against the `lib.sh` deny-list (`kt_path_denied`) and must not propose it if the path matches. If the Analyst cannot confidently determine whether the path is denied, it must refuse to propose the command. |
| A12 | `git -C <repo> log --oneline -n <N> <ref> [-- <path>]` | Recent history of a ref or path |
| A13 | `git -C <repo> diff --name-status <refA> <refB> [-- <path>]` and `git -C <repo> diff <refA> <refB> -- <path>` | Variants between refs |
| A14 | `git -C <repo> merge-base <refA> <refB>` | Release-order reasoning |
| A15 | `git --no-optional-locks -C <repo> status --porcelain=v1` | Inspect the working tree. `--no-optional-locks` is mandatory so the index is not written. |
| A16 | `tools/assistant/preflight.sh <KEY>` | Analyst only (amendment 2026-12-30c): runs A1 `key`, `source` and `check`, A3 `version <KEY> ticket.md`, A2 and A3 `status <KEY>` read-only in one run, each under a `== <command>` heading; stops at the first failure. |

**Allowed pipes**: output may be piped only into `head -n <N>`, `wc -l`, `sort` or `uniq`, and nothing else.

## Never allowed (refuse, even if the developer asks)

The Analyst refuses these even when the developer asks. It explains why, and tells the developer to run the command personally if it is really needed.

**Write-capable or excluded tools**:

- `tools/knowledge/selftest.sh`, because it creates temporary repositories;
- `index.sh --write`;
- any `tools/assistant/selftest.sh`.

**Shell constructs**:

- redirection (`>`, `>>`), `tee`, `sponge`;
- command chaining (`;`, `&&`, `||`);
- command substitution (`$(…)`, backticks);
- `eval`, `xargs`, `sh -c`, `bash -c`.

**Git**:

- every subcommand not listed above, including `fetch`, `pull`, `checkout`, `switch`, `restore`, `stash`, `reset`, `clean`, `add`, `commit`, `branch`, `tag`, `push`, `merge`, `rebase`, `cherry-pick`, `gc`, `config`, `worktree`, `update-ref`, `notes` and `apply` (FR-017);
- Git options that write or run code: `-c <key>=<value>`, `--output`, `--ext-diff`, `--textconv` and `--exec-path`.

**Other commands**:

- package managers, build tools, test runners and formatters (D7: the developer runs these);
- network commands (`curl`, `wget`, `ssh`, `scp`);
- environment printing (`env`, `printenv`, `set`, `export -p`);
- `cat`, `less`, `head` or `sed` on files directly. Use the read tool, or A11 at a ref.

## Content restrictions (FR-032, FR-033)

The following are excluded from discovery, evidence, maps and knowledge generation. They must never appear as a path or pathspec in A9 to A13, and must never be read with the read tool:

- **Excluded repositories and folders**: `websitesdb-testing`, `volumes/`, and data dumps, including copies nested inside `websitesdb-infra`.
- **Credentials and secrets**: `.env*`, credentials paths or files, keys, certificates, logs, and anything the `lib.sh` deny-list (`kt_path_denied`) matches.
- When searching or scoping `websitesdb-infra`, exclude nested `websitesdb-api/` and `websitesdb-frontend/` content. Treat those nested repositories only as their own configured repository roots.

For A9 to A13, do not propose an unscoped operation if it could enumerate or return excluded paths. Use only a verified in-scope path or pathspec; refuse if the exclusions cannot be guaranteed.

Never read, print, copy, summarize or store secret values. For any `azure-*` ref, all repository-derived material is structure-only: do not quote, reproduce, summarize or otherwise expose substantive source, configuration or commit-message content. This applies to every operation involving those refs, including knowledge probes, searches, file reads, history inspection, diffs and map generation. Do not propose content-returning A10, A11, A12 or full-content A13 commands against `azure-*` refs. Structural outputs such as A9 path lists, A13 `--name-status` results and A5 map relationships may be used only as structure. If an operation could expose substantive content, refuse to propose it. A10 must not use patterns designed to find secret values on any ref.

## Control type (Principle II)

| Aspect | Type |
|--------|------|
| The Analyst executes no command | **Hard** once PV-1 and PV-2 pass: the Analyst has no terminal tool. **Procedural** until then. |
| The Analyst proposes only listed commands | **Procedural**: the agent's instructions. |
| The Analyst creates only the missing `<KEY>/ticket.md` in the configured tickets folder | **Configured on Claude models**: `edit/createFile` provides `create`, which refuses a path that already exists (hard once the repeated PV-1 passes). **Procedural on GPT models**: they provide `apply_patch`, which can change and delete files; the Analyst must not use it (amendment 2026-12-30d). **Procedural**: the path limit. **Detective**: preflight prints `TICKET-MISSING` for a record at the wrong path, and a changed or new file in an application repository shows in the end fingerprint. |
| The Analyst reads Jira only with a verified approval | **Procedural**: it reads the configuration and approval record before the read. **Detective**: preflight's `ticket.sh check` prints `SOURCE-UNAPPROVED` for a `source: rovo-mcp` record without one. |
| An A11 path is checked against `kt_path_denied` before A11 is proposed | **Procedural**: the Analyst compares the path by hand against the deny-list patterns in `lib.sh`, because it cannot run `kt_path_denied`. If it cannot confidently decide, it refuses to propose the command. |
| A command is run only after a human decides to run it | **Human action**: the developer runs every command personally. Nothing relies on platform per-command approval prompts (research R-2). |
| Pasted output is complete and unaltered | **Procedural**: the developer's responsibility. The Analyst cannot verify it. |
| The tools are read-only | **By design**: `lib.sh` and `fingerprint.sh` have Git subcommand allowlists. Self-tests check this. |
| Repository state is unchanged | **Detective**: start and end fingerprints, run by the developer when the Analyst asks. |
