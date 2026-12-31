# Contract: Repository Fingerprint (`tools/assistant/fingerprint.sh`)

**Spec**: FR-025, FR-036, SC-001, FC-02 | **Control type**: detective | **Writes**: nothing, including no repository metadata

## Usage

```text
tools/assistant/fingerprint.sh [--detail] [api|frontend|infra ...]   # default: all three
```

Repository locations come from `config/repos.conf`, or from the `KNOWLEDGE_REPO_*` overrides, through `lib.sh`'s `kt_repo_dir`. Locations under `websitesdb-testing` and `volumes` are refused.

## Output

```text
api       combined=<64 hex> branch=refs/heads/<name>|DETACHED head=<40 hex> refs=<n> staged=<n> modified=<n> untracked=<n> stash=<n>
frontend  combined=<64 hex> ...
infra     combined=<64 hex> ...
fingerprint: api=<64 hex> frontend=<64 hex> infra=<64 hex>
```

`--detail` adds the changed path names under each repository. It never shows content. Paths that the `lib.sh` deny-list matches are printed as `<excluded>`.

## Components (all read-only)

| Component | Command | Note |
|-----------|---------|------|
| branch | `git symbolic-ref -q HEAD` | — |
| head | `git rev-parse --verify -q HEAD` | — |
| refs | `git for-each-ref --format='%(refname) %(objectname)'` | Includes `refs/stash`, local branches and tags |
| index | SHA-256 of `git ls-files --stage` output | Detects staged changes by content: mode, object and path. Raw `.git/index` bytes are **not** hashed, because the editor's own Git integration can refresh cached file metadata in the index without any real change (research R-7). |
| worktree | `git status --porcelain=v2 --untracked-files=normal` | The full output is hashed; the printed counts are a summary. |
| content | SHA-256 of each changed file that `git status --porcelain=v1 -z --untracked-files=normal` lists | Added 2026-12-29. Detects further edits to a file that is already changed. A symbolic link contributes its target, not the linked content. Deny-listed paths are never opened. |
| combined | SHA-256 over the lines above, in a fixed order | — |

**Known limits**:

- A content change in a deny-listed path that is already listed as changed is not detected.
- A file added or edited inside a folder that is already untracked is not detected, because Git lists only the folder.
- Every ref counts, so a fetch by the developer or by an editor that moves a remote ref is reported as a change.
- The printed `staged` count covers staged renames only. Staged content is still covered by the index component.
- During `Implement`, approved edits change an in-scope repository's `combined` value, so the end check there relies on the printed values. `branch` and `head` are exact, but `refs` and `stash` are counts (`stash` is 0 or 1), so a ref that moves without a ref being added or removed is not visible. Newly staged paths are seen in the `git status` output instead.

Every Git call follows these rules:

- It runs as `git --no-pager --no-optional-locks -c core.fsmonitor=false -c core.untrackedCache=false`, with `GIT_OPTIONAL_LOCKS=0`. This matches `lib.sh`, and it stops `status` from refreshing or writing the index.
- `fingerprint.sh` keeps its own subcommand allowlist: `symbolic-ref`, `rev-parse`, `for-each-ref`, `ls-files` and `status`. These are the subcommands needed beyond those in `kt_git`. Any other subcommand is refused.
- It never fetches, checks out, stashes, resets or cleans.

## Where `fingerprint.sh` is used

The active agent proposes the command at each point below. The developer runs it and pastes the output (HD-P1).

| When | Comparison | Response |
|------|-----------|----------|
| At the start and end of every Analyst and Planner phase | Start against end | A difference means `WORKFLOW STOPPED`, failure FC-02, and a failure-entry draft (FR-046). |
| At the start and end of `Implement` | Start against end, together with `git status` for each in-scope repository | In-scope edits are expected. Any other difference is FC-02, recorded against G4. |
| At every gate entry draft | Recorded in the entry | — |
| At the start of each phase | Current fingerprint against the latest valid entry's fingerprint (`gates.sh status`) | A difference is reported, the dependent gates are flagged, and the assistant waits for the developer. This is **not** a failure (D6). |

## Self-check

`tools/assistant/component-test.sh` covers the 2026-12-29 changes without making commits: repeated edits, replaced untracked files, moved refs, stability, and `--detail` listing and redaction.

`tools/assistant/selftest.sh` checks this tool in throw-away repositories. It is developer-run and not on the Analyst's proposal list. It confirms:

- the fingerprint is stable when nothing changes;
- it changes when a file is modified, a file is staged, a stash is made, a branch is switched or an untracked file is added;
- running `fingerprint.sh` leaves `<gitdir>/index` byte-identical and its modification time unchanged.
