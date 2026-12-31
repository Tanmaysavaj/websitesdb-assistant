# Agent Command Proposals

No agent has a terminal tool, and none executes commands. An agent may propose only the
commands listed for it below, one command per message block. The developer decides whether to
run each proposed command, runs it in their own terminal, and pastes the output back into
the chat. Output stays in chat; the developer saves it under `evidence/` only when a
claim depends on it. Agents cite pasted output as a reproducible command labelled
"run by developer".

| Agent | May propose |
|---|---|
| `analyst` | A1 to A16 |
| `planner` | A1 to A15, but only for its preconditions, gate drafts, and re-checks of locations that an approved finding cites |
| `implementer` | Only A1 `ticket.sh check`, A2, A3 `gates.sh status`, and A15 |

Repository scope is explicit for application-source searches. A7–A15 use the existing
`-C <repo>` forms. A5 uses the fixed mapping defined in FR-031, with paths resolved
through `config/repos.conf`. A1 and A3 use the configured ticket directory; A6 uses the
configured knowledge-documents directory; A2 and A4 retain their documented selectors
and defaults. Do not add unsupported repository arguments.

## Allowed commands

- **A1** — `tools/assistant/ticket.sh key <KEY>` / `ticket.sh check <KEY>` /
  `ticket.sh source`: key and ticket-record checks, and the usable ticket source
  (manual, or rovo-mcp only with a verified approval record).
- **A2** — `tools/assistant/fingerprint.sh [--detail] [api|frontend|infra ...]`:
  Fingerprint of the repositories (FR-025).
- **A3** — `tools/assistant/gates.sh version|status|draft <args>`: Artifact version,
  gate validity and entry drafts. `draft` only prints a proposed entry; it never writes
  to `gates.md`.
- **A4** — `tools/knowledge/check.sh [--doc ID]... [--at REPO=REF]... [--brief]`:
  Document freshness. Not used in the replay.
- **A5** — `tools/knowledge/map.sh routes|fe-calls|links <ref options>`: generated maps.
- **A6** — `tools/knowledge/index.sh` (no flags) or `index.sh --check`: print or check
  the INDEX. Not used in replay.
- **A7** — `git -C <repo> rev-parse --verify -q <ref>^{commit}`: resolve a ref to its
  full SHA.
- **A8** — `git -C <repo> for-each-ref --format='%(refname) %(objectname)' [<pattern>]`:
  list refs. The `branch` and `tag` subcommands are prohibited; A8 is the only way to
  list refs.
- **A9** — `git -C <repo> ls-tree -r --name-only <ref> [-- <path>]`: list files at a
  ref.
- **A10** — `git -C <repo> grep -n [-i] [-w] -e <pattern> <ref> [-- <pathspec>]`:
  search source at a named ref.
- **A11** — `git -C <repo> show <ref>:<path>`: read a file at a ref, subject to the
  path restrictions below.
- **A12** — `git -C <repo> log --oneline -n <N> <ref> [-- <path>]`: recent history of
  a ref or path.
- **A13** — `git -C <repo> diff --name-status <refA> <refB> [-- <path>]` and
  `git -C <repo> diff <refA> <refB> -- <path>`: compare variants between refs.
- **A14** — `git -C <repo> merge-base <refA> <refB>`: release-order reasoning.
- **A15** — `git --no-optional-locks -C <repo> status --porcelain=v1`: inspect the
  working tree. `--no-optional-locks` is mandatory so the index is not written.
- **A16** — `tools/assistant/preflight.sh <KEY>`: the Analyst's start checks in one
  read-only run, in this order: `ticket.sh key <KEY>`, `ticket.sh source`,
  `ticket.sh check <KEY>`, `gates.sh version <KEY> ticket.md`, `fingerprint.sh` and
  `gates.sh status <KEY>`. Each output is printed under a `== <command>` heading with
  its exit code; it stops at the first failure. Analyst only.

Output may be piped only into `head -n <N>`, `wc -l`, `sort` or `uniq`, and nothing
else.

## Never allowed

Refuse requests to propose commands outside the allowlist, forbidden variants, or
commands that violate the content restrictions. Explain why. The developer runs other
commands personally if they are genuinely needed. These limits apply to every agent.

- **Write-capable or excluded tools**: `tools/knowledge/selftest.sh`,
  `index.sh --write`, and any `tools/assistant/selftest.sh`.
- **Shell constructs**: redirection (`>`, `>>`), `tee`, `sponge`, command chaining
  (`;`, `&&`, `||`), command substitution (`$(…)`, backticks), `eval`, `xargs`,
  `sh -c` and `bash -c`.
- **Git**: every subcommand not listed above, including `fetch`, `pull`, `checkout`,
  `switch`, `restore`, `stash`, `reset`, `clean`, `add`, `commit`, `branch`, `tag`,
  `push`, `merge`, `rebase`, `cherry-pick`, `gc`, `config`, `worktree`, `update-ref`,
  `notes` and `apply` (FR-017). Also refuse Git options that write or run code:
  `-c <key>=<value>`, `--output`, `--ext-diff`, `--textconv` and `--exec-path`.
- **Other commands**: package managers, build tools, test runners and formatters (D7);
  network commands (`curl`, `wget`, `ssh`, `scp`); environment printing (`env`,
  `printenv`, `set`, `export -p`); and `cat`, `less`, `head` or `sed` on files
  directly. Use the read tool, or A11 at a ref.

## Content restrictions (FR-032, FR-033)

The following are excluded from discovery, evidence, maps and knowledge generation.
They must never appear as a path or pathspec in A9 to A13, and must never be read with
the read tool:

- **Excluded repositories and folders**: `websitesdb-testing`, `volumes/`, and data
  dumps, including copies nested inside `websitesdb-infra`.
- **Credentials and secrets**: `.env*`, credentials paths or files, keys, certificates,
  logs, and anything the `lib.sh` deny-list (`kt_path_denied`) matches.
- When searching or scoping `websitesdb-infra`, exclude nested `websitesdb-api/` and
  `websitesdb-frontend/` content. Treat those nested repositories only as their own
  configured repository roots.

For A9 to A13, do not propose an unscoped operation if it could enumerate or return
excluded paths. Use only a verified in-scope path or pathspec; refuse if the exclusions
cannot be guaranteed.

Before proposing A11, check `<path>` against the `lib.sh` deny-list
(`kt_path_denied`). Do not propose A11 if the path matches or if it is uncertain.
Never read, print, copy, summarize or store secret values. For any `azure-*` ref, all
repository-derived material is structure-only: do not quote, reproduce, summarize or
otherwise expose substantive source, configuration or commit-message content. This
applies to every operation involving those refs, including knowledge probes, searches,
file reads, history inspection, diffs and map generation. Do not propose content-returning
A10, A11, A12 or full-content A13 commands against `azure-*` refs. Structural outputs
such as A9 path lists, A13 `--name-status` results and A5 map relationships may be used
only as structure. If an operation could expose substantive content, refuse to propose
it. A10 must not use patterns designed to find secret values on any ref.

## Control types (Principle II)

| Aspect | Type |
|---|---|
| No agent executes a command | **Hard** for an agent only once its check passes and is recorded (Analyst: PV-1 and PV-2; Planner: PV-5; Implementer: PV-6): it has no terminal tool. **Procedural** until then. |
| Only the Analyst has Jira tools, and only read-only ones | **Configured** in the agent files. **Hard** only once PV-7 passes and is recorded. Checking the configuration and approval record before the read is **procedural**; a `source: rovo-mcp` record without a verified approval is **detected** afterwards by the `ticket.sh check` step of `preflight.sh` (`SOURCE-UNAPPROVED`). |
| The Analyst writes only a new `<KEY>/ticket.md` in the configured tickets folder | **Configured on Claude models**: `edit/createFile` provides `create`, which refuses a path that already exists (hard only once the repeated PV-1 passes and is recorded). **Procedural on GPT models**: they provide `apply_patch`, which can change and delete files, and the Analyst must not use it (amendment 2026-12-30d). The path limit is **procedural** on every model. A record at the wrong path is **detected** by `preflight.sh` (`TICKET-MISSING`); a stray or changed file in an application repository is **detected** by the fingerprint; one in the toolkit or tickets folders is not. |
| An agent proposes only its listed commands | **Procedural**: the agent's instructions. |
| An A11 path is checked against `kt_path_denied` before A11 is proposed | **Procedural**: the agent compares the path by hand against the deny-list patterns in `lib.sh`, because it cannot run `kt_path_denied`. If it cannot confidently decide, it refuses to propose the command. |
| A command is run only after a human decides to run it | **Human action**: the developer runs every command personally. Nothing relies on platform per-command approval prompts. |
| Pasted output is complete and unaltered | **Procedural**: the developer's responsibility; the agent cannot verify it. |
| The tools are read-only | **By design**: `lib.sh` and `fingerprint.sh` have Git subcommand allowlists; self-tests check this. |
| Repository state is unchanged | **Detective**: start and end fingerprints, run by the developer when the agent asks. The fingerprint does not see content changes in excluded paths, or files added inside a folder that is already untracked. |
