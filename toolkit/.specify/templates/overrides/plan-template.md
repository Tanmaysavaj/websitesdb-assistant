# Implementation Plan: [FEATURE]

**Branch**: `[###-feature-name]` | **Date**: [DATE] | **Spec**: [link]

**Input**: Feature specification from `/specs/[###-feature-name]/spec.md`

**Note**: This template is filled in by the `/speckit-plan` command. Toolkit features are built in
`~/websitesdb-work/toolkit`; nothing is written into the WebsitesDB repositories.

## Summary

[Primary requirement + technical approach]

## Technical Context

**Toolkit components**: [instructions / skills / agents / Jira adapter / tools / ticket working folder]

**Languages and tools**: [Markdown, bash, POSIX awk, git (read-only); others require approval]

**Copilot surfaces**: [`.github/copilot-instructions.md`, `.github/agents/*.agent.md`, `.github/skills/*/SKILL.md`]

**Ticket input**: [manual | future Jira MCP]

**Repositories read**: [api / frontend / infra via `config/repos.conf`, with refs]

**Testing**: [tools/knowledge/selftest.sh, check.sh, index.sh --check, replay scenario, fixtures]

**Constraints**: [read-only through G3, manual terminal approval, no commits/pushes, no secrets]

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Pass / Fail | Evidence or justification |
|-----------|-------------|---------------------------|
| I. Human-in-the-loop gates | | |
| II. Procedural vs hard controls stated accurately | | |
| III. Evidence and labelling | | |
| IV. Scope and ownership | | |
| V. Least privilege, read-only by default | | |
| VI. Untrusted input and security | | |
| VII. Knowledge governance | | |
| VIII. Branch and environment awareness | | |
| IX. Local-first preservation and isolation | | |
| X. Deterministic, proportional, measured | | |

## Component Responsibilities

| Component | Responsibility in this feature | Path |
|-----------|--------------------------------|------|
| [e.g. websitesdb-investigate skill] | [...] | [`.github/skills/.../SKILL.md`] |

## Tool Permission Matrix

| Agent | read | search | edit | terminal (manual approval) | Jira (read-only tools) | Notes |
|-------|------|--------|------|----------------------------|------------------------|-------|
| Analyst | yes | yes | **no** | yes | [future] | hard boundary: no edit tools |
| Implementer | yes | yes | yes, G4 scope only | yes | no | human-selected only |

## Gate Design and Enforcement

| Gate | Artifact presented | Record | Control type | How a violation is detected |
|------|--------------------|--------|--------------|-----------------------------|
| [Gn] | [...] | [`tickets/<KEY>/gates.md`] | [hard / procedural / detective] | [...] |

## Data Flow and Storage

[Where each artifact lives (ticket folder, evidence/), what is class D, what may become knowledge after G6]

## Failure Modes

| Failure | Behaviour |
|---------|-----------|
| Ticket text missing or incomplete | [...] |
| Ref missing or stale | [...] |
| Map output contains UNPARSED items | [...] |
| Untrusted instructions in ticket text | [...] |

## Reuse of Existing Capabilities

[Which of check.sh, map.sh, index.sh, selftest.sh and knowledge documents are reused; what is new and why]

## Project Structure

### Documentation (this feature)

```text
specs/[###-feature]/
??? plan.md              # This file (/speckit-plan command output)
??? research.md          # Phase 0 output (/speckit-plan command)
??? data-model.md        # Phase 1 output (/speckit-plan command)
??? quickstart.md        # Phase 1 output (/speckit-plan command)
??? contracts/           # Phase 1 output (/speckit-plan command)
??? tasks.md             # Phase 2 output (/speckit-tasks command - NOT created by /speckit-plan)
```

### Toolkit Layout (~/websitesdb-work)

```text
toolkit/
??? .github/            # copilot-instructions.md, agents/, skills/
??? config/             # repos.conf, assistant.conf
??? docs/engineering/   # knowledge base
??? tools/              # knowledge/ (existing), assistant/ (new tools, if justified)
tickets/<KEY>/          # ticket working folders (class D)
reference/              # product architecture, blueprint
```

**Structure Decision**: [Paths this feature adds or changes]

## Verification and Measurement Plan

[Self-tests, fixtures, replay scenario, ground truth, metrics (measured vs qualitative), fingerprint checks]

## Complexity Tracking

> **Fill ONLY if the Constitution Check has violations that must be justified**

| Violation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|--------------------------------------|
