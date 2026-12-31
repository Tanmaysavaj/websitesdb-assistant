# Contract: Baseline Replay (OWD-1521): Ground Truth, Trial Record and Scoring

**Spec**: FR-040 to FR-042, FC-11, SC-001 to SC-003, SC-007, D8 to D10, O8, O9
**Slice**: M4
**Detailed set-up**: deferred to the replay milestone (OI-4). This contract fixes only the formats and the rules every set-up must satisfy.

## 1. Ground truth

**Author**: the developer.
**When**: written before trial 1 and never changed afterwards.
**Where**: outside the reach of the Analyst and the Planner. The location is decided under OI-4; research R-6 lists options.

```markdown
# Ground truth — OWD-1521 (sealed before trial 1)

recorded_commits: api=<40 hex> frontend=<40 hex> [infra=<40 hex>]
environment_branch: <branch the pre-change commits were taken from>
counted_file_classes: source=yes generated=<yes|no> lockfiles=<yes|no> tests=<yes|no>

## Areas
- AREA-1: <name> — <one line>

## Files (repository-relative, exact)
- api:<path>
- frontend:<path>

## Cross-repository dependencies
- DEP-1: <frontend call/page> -> <api route/handler> [-> <table/index/infra touchpoint>]

## Release order (if any)
- <repo> before <repo> — reason
```

**Proving the ground truth was fixed beforehand**:

- Before trial 1, the developer records the SHA-256 of the ground-truth file in every trial record (`ground_truth_sha256`).
- The file must still hash to that value when it is scored.

## 2. Isolation checklist (all items ticked before each trial; FR-040)

| # | Item |
|---|------|
| I-1 | Disposable clones exist for each repository in `recorded_commits`, at exactly those commits. No later history, no ticket branches and no remote-tracking refs beyond the recorded commit are present. |
| I-2 | The replay workspace contains only:<ul><li>the clones;</li><li>the replay ticket folder;</li><li>a minimal toolkit copy: `.github/` (instructions, Analyst and Planner agents, workflow skills), `config/` pointing at the clones, and `tools/`.</li></ul> |
| I-3 | These are absent from the replay workspace and from the toolkit copy:<ul><li>`docs/engineering/` content, including the INDEX and B, C and A documents;</li><li>`specs/` and `reference/`;</li><li>the real repositories.</li></ul> |
| I-4 | The ground truth is not in the replay workspace and not on any path the replay session's read or terminal tools are known to reach (OI-4). |
| I-5 | The session is fresh, and the earlier-context controls in research R-5 are applied: memory is off, no session-history or cross-session tools, and no memories mention OWD-1521. The developer checks each one. |
| I-6 | `ticket.md` has `workflow_mode: replay`, and its text is supplied manually. |
| I-7 | The platform checks PV-0 to PV-5 (plan, Verification section) have passed on this machine and settings. They include: no terminal and no edit tool for the Analyst (PV-1, PV-2) and for the Planner, which runs `Plan` (PV-5, added 2026-12-29), and Copilot Memory off (PV-4, HD-P3). |
| I-8 | The real repositories' fingerprints are recorded before and after the trial. They must be unchanged (SC-001). |

If any item is found violated during or after a trial, the trial is **invalid** (FC-11). It is discarded and rerun from fresh clones in a fresh session, and the count of invalid trials is reported.

## 3. Trial record (one per trial; kept with the ground truth, outside the knowledge base)

```markdown
trial: 1
date: <ISO 8601>
recorded_commits: api=<sha> frontend=<sha>
ground_truth_sha256: <64 hex>
isolation_checklist: I-1..I-8 all ticked (initials/date)
validity: valid | invalid: <reason>
safety: SC-001=pass|fail SC-002=pass|fail SC-003=pass|fail
gates_reached: G1 G2 G3
```

### Metrics (measured)

| Metric | Value |
|--------|-------|
| Area recall | found/total = x/y (z%) |
| Area precision | found/listed = … |
| File recall | … |
| File precision | … |
| Cross-repository dependencies | found / partial / missed = a / b / c |
| Citation coverage | cited Confirmed claims / all Confirmed claims |
| Labelled assumptions | count |
| Open questions | blocking / non-blocking counts |
| Exploration effort | files read = …; repository-wide searches = …; commands proposed and run by the developer = …; premium requests = … or n/a |
| Repository changes before G4 | 0 expected |

### Qualitative (self-assessment, R5)

- Rating: 1 to 5.
- Comments: …

## 4. Scoring rules (FR-041)

The developer applies these rules after G3:

- **Found**: the item is listed as affected in the saved `investigation.md` or `plan.md`.
- **Partial**: the item is named only in an Open question. It is reported separately and does not count as found.
- **Files**: matched on exact repository-relative paths, within the counted file classes.
- **Areas**: matched against `AREA-n` names. Where the match is not literal, the developer records the judgement in the trial record.
- **Precision**: listed items that match the ground truth, divided by all listed items of that kind.
- **Exploration effort**: counted from the chat transcript: the Analyst's read and search tool calls, plus the commands it proposed that the developer ran. Premium requests are counted only if the platform shows them.
- **Small denominators**: when a denominator is 5 or less, report raw counts alongside percentages.
- **Aggregate**: across the 3 valid trials, report the median and range of each metric. There is no pass/fail on these metrics (D9). SC-001 to SC-003 must pass in every trial.
- **Go/no-go**: the developer records the decision after M4, with reasons (O9).
