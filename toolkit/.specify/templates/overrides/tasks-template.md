---

description: "Task list template for WebsitesDB assistant toolkit features"
---

# Tasks: [FEATURE NAME]

**Input**: Design documents from `/specs/[###-feature-name]/`

**Prerequisites**: plan.md (required), spec.md (required for user stories), research.md, data-model.md, contracts/

**Scope**: All tasks change files under `~/websitesdb-work/` only. No task writes to the WebsitesDB
repositories, commits, pushes, or changes ignore files. Tasks are implemented manually or by the
agent in normal mode; `/speckit-implement` is not used (see constitution, Governance).

## Format: `[ID] [P?] [Story] Description ? paths ? gate impact ? validation`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: User story (US1, US2, ...)
- **paths**: exact files created or changed, relative to `~/websitesdb-work/`
- **gate impact**: gate(s) the task implements or affects (G1-G6) or "none"
- **validation**: the command or check that proves the task (e.g. `tools/knowledge/selftest.sh`)

<!--
  IMPORTANT: The tasks below are SAMPLE TASKS. /speckit-tasks MUST replace them with tasks derived
  from spec.md user stories, plan.md components and the tool permission matrix.
  DO NOT keep these sample tasks in the generated tasks.md file.
-->

## Phase 1: Setup

- [ ] T001 [Describe setup] ? `toolkit/...` ? none ? `[validation]`

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Shared pieces every story needs (e.g. ticket record format, ticket working folder layout,
repository fingerprint check, agent tool lists).

- [ ] T002 [Describe] ? `toolkit/...` ? [Gn] ? `[validation]`

**Checkpoint**: Foundation ready; `tools/knowledge/selftest.sh` passes.

---

## Phase 3: User Story 1 - [Title] (Priority: P1) ?? MVP

**Goal**: [What this story delivers]

**Independent Test**: [How it is verified alone, e.g. fixture or blind replay]

- [ ] T003 [US1] [Describe] ? `toolkit/.github/skills/.../SKILL.md` ? [Gn] ? `[validation]`
- [ ] T004 [US1] Verify the assistant stops at [Gn] without further action ? none ? `[scenario]`

**Checkpoint**: User Story 1 demonstrable; repository fingerprints unchanged.

---

[Add one phase per user story, in priority order]

---

## Phase N: Replay and Measurement

- [ ] TXXX Prepare disposable blind-replay clones and the sealed ground truth ? `tickets/<KEY>/...` (outside agent reach for ground truth) ? none ? fingerprint check
- [ ] TXXX Run the replay through the target gate and record metrics (measured vs qualitative) ? `tickets/<KEY>/evidence/` ? [Gn] ? metrics table

---

## Phase N+1: Polish & Cross-Cutting

- [ ] TXXX Update `docs/engineering` knowledge only through the G6 process (if applicable)
- [ ] TXXX Re-run `tools/knowledge/selftest.sh`, `check.sh`, `index.sh --check`
- [ ] TXXX Confirm the three repositories are unchanged (status, HEAD, refs, index)

---

## Dependencies & Execution Order

- Setup ? Foundational ? user stories in priority order ? Replay and Measurement ? Polish
- A story that adds or changes a gate depends on the foundational gate-record format
- Stop at every checkpoint for human review

## Notes

- Never commit, push, stash or create refs in any repository
- Preserve existing files; create new paths rather than overwrite, unless the task says otherwise and the human approved it
- Label every result as measured or qualitative
