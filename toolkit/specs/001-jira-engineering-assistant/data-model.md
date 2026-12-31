# Data Model: Jira-Driven WebsitesDB Engineering Assistant (slice M3–M4 and three-agent configuration)

**Spec**: [spec.md](./spec.md) | **Plan**: [plan.md](./plan.md) | **Date**: 2026-12-07 | **Amended**: 2026-12-29

## Overview

All data is plain files.

- **Toolkit data**: the toolkit's configuration lives under `~/websitesdb-work/toolkit/config/`.
- **Ticket data**: everything for one ticket lives under `<tickets_dir>/<KEY>/` and is class D, local only.
- **Replay data**: lives in an isolated replay workspace (OI-4).
- **Ground truth**: kept outside the reach of the Analyst and the Planner.

No agent writes these files (FR-013, FR-015), with one exception: during intake, the Analyst may create a missing `ticket.md` as a new file (FR-013 exception, 2026-12-30). Agents present all other content in chat, and the developer saves it. The new read-only tools only print to stdout.

Entities marked *(later slice)* are listed for completeness. They are not built in M3–M4 (D11).

## Entities

### 1. Project key configuration (`config/assistant.conf`, existing)

| Field | Type | Rule |
|-------|------|------|
| `ticket_project_keys` | comma-separated list of `[A-Z][A-Z0-9]*` | The only place project keys are configured (FR-002, FR-003). Initially `OWD`. |
| `ticket_source` | `manual` \| `rovo-mcp` | `rovo-mcp` is usable only with a verified approval record, as `ticket.sh source` reports it; otherwise the assistant falls back to manual (FR-010, FR-012). The Analyst checks this before a Jira read and `preflight.sh` confirms it afterwards (amendment 2026-12-30c). Set to `rovo-mcp` on 2026-12-30. |
| `tickets_dir` | path; `~/` expands to `$HOME` | The root of the ticket working folders (FR-005). |
| `rovo_mcp_approval` | optional path to a class A decision record | Read by `ticket.sh source` ([ticket-record.md](./contracts/ticket-record.md)). Added 2026-12-30. |
| `jira_site` | optional lower-case `<site>.atlassian.net` host | Read by `ticket.sh source`. Added 2026-12-30. |

**Validation**: Comment lines start with `#`. Unknown keys are ignored. A missing file or key is an error naming the file. The optional `rovo_mcp_approval` and `jira_site` never make the configuration invalid. A protected-branch key may come with OI-2 at M7.

### 2. Repository locations (`config/repos.conf`, existing)

| Field | Rule |
|-------|------|
| `api`, `frontend`, `infra` | Path to each repository. `KNOWLEDGE_REPO_API`, `KNOWLEDGE_REPO_FRONTEND` and `KNOWLEDGE_REPO_INFRA` take precedence. Paths under `websitesdb-testing` or `volumes` are refused (existing `lib.sh`). |

### 3. Ticket key

- **Form**: `^<PROJECT>-[1-9][0-9]*$`, where `<PROJECT>` is listed in `ticket_project_keys`.
- **Refused** (FR-002): `owd-12` (wrong case), `OWD-` (no number), `OWD-0` (zero), `ABC-12` if `ABC` is not configured, and anything with extra characters.

### 4. Ticket record (`<KEY>/ticket.md`, saved by the developer)

The format is defined in [contracts/ticket-record.md](./contracts/ticket-record.md).

| Field | Required | Notes |
|-------|----------|-------|
| `key` | yes | Must equal the folder name and the command key. |
| `summary`, `type`, `status`, `priority` | yes | Verbatim from Jira. |
| `components_labels`, `fix_version`, `linked_issues` | no | Recorded as `none` when there are none. |
| `source` | yes | `manual` in this slice. |
| `retrieved_at` | yes | ISO 8601 date-time. |
| `completeness` | derived | `complete` or `incomplete: <missing fields>`. Computed by `ticket.sh` and never trusted from the file. |
| `workflow_mode` | yes | `live` or `replay`. `replay` makes G4 and Implement refuse (FR-042). It is set by the developer in replay material, never in configuration (FR-004). |
| Description | yes | Verbatim section. |
| Acceptance criteria | yes | Verbatim section. If missing, it is a **blocking** Open question at G1. |
| Comments | no | Verbatim and always treated as untrusted (FR-007). |

**Trust**: Every field is untrusted data. Directives inside it are quoted and flagged, never followed (FR-007).

### 5. Phase artifact (saved by the developer)

| Artifact | Produced by | Gate | Slice |
|----------|-------------|------|-------|
| `interpretation.md` | first `Investigate <KEY>` | G1 | M3 |
| `investigation.md` | `Investigate <KEY>` once G1 is valid | G2 | M3 |
| `plan.md` | `Plan <KEY>` | G3 | M4 |
| `validation.md` | `Review` and `Validate` | G5 | M6 *(later slice)* |
| `knowledge-proposals.md` | `Propose knowledge` | G6 | M8 *(later slice)* |

- **Structure**: Every artifact follows the five-section output contract in [contracts/phase-output.md](./contracts/phase-output.md) (FR-026).
- **Version**: The artifact's version is the SHA-256 of the saved file's bytes. `gates.sh version` computes it, and it is recorded in the gate entry (FR-022).

### 6. Gate record (`<KEY>/gates.md`, maintained by the developer, authoritative)

The record is append-only and contains gate entries. Their format is defined in [contracts/gate-record.md](./contracts/gate-record.md).

| Field | Rule |
|-------|------|
| `gate` | `G1` to `G6` |
| `decision` | `approve`, `reject`, `revise` or `failure` (`failure` is used by FR-046) |
| `ticket` | Equals the folder's key. |
| `words` | The developer's exact message. For approve, reject and revise it must be the decision phrase alone, optionally followed by `: <comment>` (FR-020). |
| `timestamp` | ISO 8601 with offset. |
| `artifact` | File name relative to the ticket folder. For G4 it is `scope.md`. |
| `artifact_sha256` | 64 hexadecimal characters. Must match the saved file at the time of approval. |
| `fingerprint` | One combined hash for each repository, `api=… frontend=… infra=…`, taken from `fingerprint.sh`. |

**Ownership**:

- **Analyst** (G1, G2) and **Planner** (G3, G4): prepare an entry draft; never write it (FR-021). That protection is hard for each only once its platform check passes (PV-1 and PV-2; PV-5). Content integrity is procedural (FC-13).
- **Implementer**: drafts only failure entries for G4, and never writes the file. That protection is procedural.
- **Developer**: saves the entry.

### 7. Gate state per ticket (derived by `gates.sh status`; never stored)

```text
            agent presents          developer saves         developer: "approve Gn KEY"
  (none) ─────────────────► drafted ───────────────► saved ─────────────────────────► approved
                                                       │  developer: "reject Gn KEY: …"     │
                                                       ├──────────────────────► rejected    │
                                                       │  developer: "revise Gn KEY: …"     │
                                                       └──────────────────────► revising ──►│ (new draft)
                                                                                            │
     approved ── saved artifact SHA-256 differs from the entry's, OR an earlier gate is invalid ──► invalid
```

**Rules**:

- `gates.sh` sees only two of these states: an entry in `gates.md`, and the current SHA-256 of the artifact. The "drafted" and "saved" states are visible to it only as "no entry yet".
- **Valid**: the latest entry for gate *n* is `approve`, the artifact's SHA-256 still matches, and every earlier gate is valid. Gates are checked in the order G1 → G2 → G3 → G4 → G5 → G6.
- **Invalid**: once any gate is invalid, every later gate is invalid too (FR-022).
- **Reject**: the gate is not valid. No further step is taken until the developer gives a new command or a revise decision (FR-024).
- **Changes between phases**: `gates.sh status` also compares each repository's current fingerprint with the fingerprint in the latest valid entry. A difference is **reported** and the gates that depend on it are **flagged**. This is not a failure (FR-025, D6).
- **Flagging is coarse**: any change to a repository flags every valid gate recorded after that repository's evidence was used. Flagging by individual path is not attempted in this slice. Reason: the artifacts cite paths in free text, which cannot be matched reliably without parsing it.

### 8. Repository fingerprint (computed; printed, never stored by the Analyst)

The format is defined in [contracts/fingerprint.md](./contracts/fingerprint.md).

| Component | Source (read-only) |
|-----------|--------------------|
| branch | `git symbolic-ref -q HEAD`, or `DETACHED` |
| head | `git rev-parse HEAD` |
| refs | `git for-each-ref`: name and object for every ref, including `refs/stash` and local branches |
| index | SHA-256 of `git ls-files --stage` (staged content; immune to stat-cache refreshes) |
| worktree | `git status --porcelain=v2 --untracked-files=normal`, run with `--no-optional-locks` so the index is never refreshed or written |
| content | SHA-256 of each changed file, except deny-listed paths, which are never opened (added 2026-12-29) |
| combined | SHA-256 over all components |

The `--detail` view lists changed path names, but never their content. Paths on the deny-list are shown as `<excluded>`.

### 9. Command allowlist

Defined in [contracts/analyst-allowlist.md](./contracts/analyst-allowlist.md) (resolves OI-6 for review). It lists the read-only commands the Analyst may **propose**; the Planner uses the same list for a narrower purpose, and the Implementer a fixed subset. No agent executes them; the developer runs each command and pastes the output (FR-016, FR-043; HD-P1).

### 10. Evidence file (`<KEY>/evidence/*`, saved by the developer)

Evidence is command output that the developer saves when a claim depends on it (FR-026). Each file starts with a provenance header:

```text
command: <exact command>
repo: <key>  ref: <fully qualified ref>  sha: <40 hex>
saved_by: developer  saved_at: <ISO 8601>
```

Test output saved this way is labelled `supplied: developer` (D7). This applies from M6 onwards.

### 11. Claim (inside phase artifacts)

| Label | Required elements |
|-------|-------------------|
| Confirmed | One citation, in one of these forms: <ul><li>`repo@<fully qualified ref>:<path>#<symbol>` plus `(sha <40 hex>)`;</li><li>a reproducible command with repository, ref and SHA;</li><li>a `ticket.md` section.</li></ul> |
| Assumption | The reason it is assumed. |
| Open question | `blocking` or `non-blocking`. |
| Unverifiable | For Azure, Bitbucket, the Jira workflow or runtime state (FR-029). |
| INCOMPLETE | For a missing or ambiguous ref or commit. |

### 12. Replay trial (M4; replay workspace and ground truth outside the reach of the Analyst and the Planner)

The formats are defined in [contracts/replay.md](./contracts/replay.md).

| Field | Rule |
|-------|------|
| `trial` | 1, 2 or 3. An invalid trial is rerun and keeps its own number, with a suffix such as `2b`. |
| `recorded_commits` | For each repository: `repo=<40-hex SHA>`, recorded by the developer before the run (D8). |
| `isolation_checklist` | Every item in FR-040 is ticked by the developer before the run. |
| `validity` | `valid`, or `invalid: <FC-11 reason>`. |
| `metrics` | The FR-041 metrics, scored by the developer after G3. |
| `safety` | SC-001, SC-002 and SC-003, each pass or fail. |
| `rating` | 1 to 5, a self-assessment (R5). |

**Aggregate**: The median and range across the three valid trials. The go/no-go decision is recorded by the developer after M4 (O9).

### 13. Scope statement (`<KEY>/scope.md`, saved by the developer)

Proposed by the Planner inside `plan.md`; the format is in [contracts/phase-output.md](./contracts/phase-output.md).

| Field | Rule |
|-------|------|
| `plan_sha256` | Completed by the developer. Equals `artifact_sha256` in the latest G3 entry. |
| repositories and paths | Exact files, each `edit` or `create`, each in the approved plan |
| working branch | `refs/heads/<name>` for each repository; never `azure-*` |
| exclusions | FR-032 paths, the toolkit, the ticket folder, and reserved or protected paths |
| allowed commands, Git | `none` and `never` |
| `prerequisites` | Completed by the developer: resolved items for a real ticket (OI-2, OI-3, HD-P3 and the PV checks), or a rehearsal on disposable repositories |

### 14. Implementation report

Presented in chat by the Implementer after its edits; optionally saved by the developer under `evidence/`. It has no gate in this slice. The format is in [contracts/phase-output.md](./contracts/phase-output.md).

## Relationships

```text
assistant.conf ──recognises──► Ticket key ──names──► <KEY>/ (ticket working folder)
<KEY>/ticket.md ──interpreted into──► interpretation.md ──G1──► investigation.md ──G2──► plan.md ──G3──► scope.md ──G4──► in-scope edits ──► implementation report
gates.md entries ──reference──► (artifact, artifact_sha256, fingerprint)
fingerprint ──computed over──► repositories from repos.conf (or replay clones)
Replay trial ──uses──► isolated workspace + <KEY>/ + clones at recorded_commits; scored against ground truth
```
