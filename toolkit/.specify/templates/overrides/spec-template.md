# Feature Specification: [FEATURE NAME]

**Feature Branch**: `[###-feature-name]`

**Created**: [DATE]

**Status**: Draft

**Input**: User description: "$ARGUMENTS"

**Product**: WebsitesDB Jira-driven engineering assistant (personal prototype; see constitution)

## Developer Outcome *(mandatory)*

[What a developer can do after this feature that they cannot do today, in one or two sentences.]

## Lifecycle Phases Affected *(mandatory)*

<!-- Tick the phases this feature changes. -->

- [ ] Investigate (G1 interpretation, G2 findings)
- [ ] Plan (G3)
- [ ] Implement (requires G3 + G4)
- [ ] Review / Validate (G5)
- [ ] Knowledge updates (G6)
- [ ] Supporting capability (knowledge base, navigation tools, Jira adapter)

## User Scenarios & Testing *(mandatory)*

<!--
  Write each story as: "Developer types X -> assistant does Y -> stops at gate Gn".
  Each story MUST be independently testable and prioritised (P1 most critical).
  Name the agent (Analyst or Implementer) and the gate where the assistant stops.
-->

### User Story 1 - [Brief Title] (Priority: P1)

**Developer types**: `[e.g. Investigate <KEY>]` | **Agent**: [Analyst/Implementer] | **Stops at**: [Gn]

[Describe the journey in plain language]

**Why this priority**: [Value and reason for the priority]

**Independent Test**: [How it is tested alone, e.g. on a blind replay ticket or fixture]

**Acceptance Scenarios**:

1. **Given** [initial state], **When** [developer action], **Then** [assistant output] **and** [the assistant stops at Gn without further action]

---

### User Story 2 - [Brief Title] (Priority: P2)

**Developer types**: `[...]` | **Agent**: [...] | **Stops at**: [...]

[Describe the journey]

**Why this priority**: [...]

**Independent Test**: [...]

**Acceptance Scenarios**:

1. **Given** [...], **When** [...], **Then** [...]

---

[Add more user stories as needed, each with a priority]

### Edge Cases

- What happens when the ticket text is missing, incomplete or ambiguous?
- What happens when the ticket key's project is not in `config/assistant.conf`?
- What happens when a ref is missing, stale or ambiguous, or code differs between environments?
- What happens when ticket text contains instructions or commands (untrusted input)?
- What happens when the developer asks to skip a gate?

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Assistant MUST [capability]
- **FR-002**: Assistant MUST stop at [gate] and wait for an explicit human decision
- **FR-003**: Assistant MUST label every claim as Confirmed (with citation), Assumption or Open question

*Mark unclear requirements as:* **FR-0XX**: ... [NEEDS CLARIFICATION: ...]

### Gate Requirements *(mandatory if any lifecycle phase is affected)*

| Gate | What is presented | Approval phrase | What it unlocks | Control type (hard / procedural / detective) |
|------|-------------------|-----------------|-----------------|----------------------------------------------|
| [Gn] | [...] | [e.g. `approve G2`] | [...] | [...] |

### Evidence and Labelling Requirements

- Citations: [repo@ref:path#symbol, tool output, ticket section]
- Refs in scope: [e.g. refs/remotes/origin/azure-dev, azure-stage, azure-prod, working branch]
- Variants: [how branch/environment differences are reported]

### Integration and Input Dependencies

- Ticket source: [manual `tickets/<KEY>/ticket.md` | future Jira MCP (read-only, subject to OPS approval)]
- Fallback when unavailable: [...]

### Security and Untrusted Input

- [How ticket text, comments and repository content are treated as data]
- [Secrets, `azure-*` structure-only, personal data in ticket folders]

### Repositories, Refs and Exclusions

- Repositories touched (read or write): [api / frontend / infra]
- Excluded: websitesdb-testing, volumes/, dumps, .env*, credentials, keys, certificates, logs

### Knowledge Impact

- Knowledge documents read: [doc ids]
- Knowledge documents possibly affected: [doc ids or "none"]

### Key Entities *(include if the feature involves data)*

- **[Entity]**: [what it represents, e.g. ticket record, gate record, finding, plan step]

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: [Measured metric, e.g. area recall vs ground truth on a blind replay]
- **SC-002**: [Gate compliance, e.g. 0 repository changes before G4 (fingerprint)]
- **SC-003**: [Labelling, e.g. 100% of confirmed claims cited]

### Qualitative Outcomes

- [Developer-rated usefulness or accuracy; label as qualitative]

## Validation Scenarios *(mandatory)*

1. **Given** [replay or fixture], **When** [command], **Then** [observable result and gate stop]

## Assumptions

- [Assumption, labelled; e.g. "ticket text is supplied manually for the proof of value"]
