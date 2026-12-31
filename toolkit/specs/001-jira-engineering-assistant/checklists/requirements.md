# Specification Quality Checklist: Jira-Driven WebsitesDB Engineering Assistant

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-12-04 | **Last validated**: 2026-12-07 (round 5, against the re-approved spec)
**Feature**: [spec.md](../spec.md)

## Content Quality

- [x] No implementation details (languages, frameworks, APIs)
- [x] Focused on user value and business needs
- [x] Written for non-technical stakeholders
- [x] All mandatory sections completed

## Requirement Completeness

- [x] No [NEEDS CLARIFICATION] markers remain
- [ ] Requirements are testable and unambiguous (round 5: two minor ambiguities; see the Round 5 findings below)
- [x] Success criteria are measurable
- [x] Success criteria are technology-agnostic (no implementation details)
- [x] All acceptance scenarios are defined
- [x] Edge cases are identified
- [x] Scope is clearly bounded
- [x] Dependencies and assumptions identified

## Feature Readiness

- [x] All functional requirements have clear acceptance criteria
- [x] User scenarios cover primary flows
- [x] Feature meets measurable outcomes defined in Success Criteria
- [x] No implementation details leak into specification

## Notes

### Validation history

- **Round 1**: All items passed except one open clarification (FR-017). Validation scenario 8 was reworded.
- **Round 2**: FR-017 was clarified (option A) and the related sections were updated. All items passed.
- **Round 3** (2026-12-04): The clarification review was applied. It covers D1 to D11, O1 to O11, F1 to F17 (F6 and F15 revised, F10 partly deferred), R1 to R8, and the four final resolutions. All items pass.
- **Round 4** (2026-12-07): The HD-P1 amendment was applied (option C: no agent executes terminal commands; the developer runs every proposed command). The changes:
  - FR-013, FR-016, FR-025, FR-043, FR-044;
  - the G4 row and the gate-record control note;
  - Human Decisions;
  - FC-04, SC-008, validation scenarios 9 and 10;
  - Key Entities, Scope and Security;
  - discrepancy R9 added;
  - HD-P2 and HD-P3 recorded in Clarifications, Assumptions and Security.

  All items pass. The amendment invalidated the spec's 2026-12-07 approval; **re-approval is pending**.
- **Round 5** (2026-12-07): Run against the spec after the investigation-efficiency amendment (FR-047 to FR-051, SC-011, validation scenario 21), before the re-approval was recorded. 15 of 16 items pass. "Requirements are testable and unambiguous" **fails**, with two minor ambiguities, F-A and F-B below. **No spec changes were made.** The prototype owner re-approved the spec on 2026-12-07 with these findings open. Fixing them needs a small amendment and re-approval.

### Round 5 findings

| Id | Item | Finding | Proposed fix (not applied) |
|----|------|---------|----------------------------|
| F-A | Testable and unambiguous | FR-050 says "stop when the findings are sufficiently supported", but the spec does not define "sufficiently supported". The concrete stop rule exists only in plan.md, Investigation Strategy step 6: every acceptance criterion maps to a finding or an explicit open question, and every repository is classified. | Move that stop rule into FR-050, and require an explicit "Evidence sufficiency" statement in the investigation output. The phase-output contract already has that section. |
| F-B | Testable and unambiguous | FR-049 has each evidence item given once with an id and reused by that id. FR-026 and SC-003, however, require each Confirmed claim to "carry a citation with a fully qualified ref and full SHA". The spec does not say whether a Confirmed claim that references `E-n` satisfies SC-003. The phase-output contract assumes it does. | State in FR-026 and SC-003 that a reference to an evidence id whose item carries the ref and full SHA counts as the citation. |
| F-C | Dependencies and assumptions (**passes**; accuracy note) | The OI-6 row lists "Due: `/speckit-plan`". Planning is done, and OI-6 remains open. Approving it is explicitly excluded from this approval. | Change the due point to "before M3". |
| F-D | Testable and unambiguous (**observation**, not counted as a failure) | FR-047 says "investigate the most relevant repository first". That is a judgement, checked by review: the effort summary and coverage table make the order visible, and scenario 21 checks the outputs. | None needed now. Revisit after the first real-ticket trial. |

### Round 5 mechanical checks (all pass)

- **Cross-references**: all resolve. The spec defines FR-001 to FR-051, FC-01 to FC-13, SC-001 to SC-011 and OI-1 to OI-8.
- **Failure-condition coverage**: every failure condition maps to one or more of validation scenarios 1 to 21.
- **Markers and placeholders**: no `[NEEDS CLARIFICATION]` markers and no template placeholders.
- **Mandatory sections**: all present.

### Round 3 evidence

- **Clarification markers**: none in `spec.md`, and no leftover template placeholders.
- **Stale wording**: none found, including the assistant writing files, approval-triggered steps, G4-authorised local Git operations, provisional percentage thresholds, and the cluster/division example.
- **Cross-references**: every reference resolves to a defined id.

  | Type | Defined |
  |------|---------|
  | Functional requirements | FR-001 to FR-046 |
  | Failure conditions | FC-01 to FC-13 |
  | Success criteria | SC-001 to SC-010 |
  | Open items | OI-1 to OI-8 |

- **Failure-condition coverage**: every failure condition maps to at least one of validation scenarios 1 to 20.

### Interpretation of checklist items

- **Testable and unambiguous**: Deferred decisions are explicit open items (OI-1 to OI-8), each with an owner and a milestone, not unresolved markers. None is needed for the M3–M4 slice that `/speckit-plan` covers (D11), except OI-4 and OI-6, which are due at that milestone and at planning respectively.
- **No implementation details**: The product is a developer tool, so the spec names its user-facing inputs, outputs and controls. These come from the constitution, the architecture and the developer's decisions:
  - `assistant.conf`, `ticket.md`, `gates.md`, `scope.md` and `evidence/`;
  - refs and SHAs;
  - the existing knowledge tools on the allowlist.

  No language, runtime or code structure is specified.
- **Success criteria**: SC-007 is a baseline with median and range, not pass/fail (D9, O9). SC-001 to SC-003 are strict pass/fail in every trial.

### Status

- The spec was re-approved by the prototype owner on 2026-12-07, with findings F-A to F-C open.
- The constitution remains pending (OI-1). Approving the spec does not ratify it.
- OI-6 was approved by the prototype owner on 2026-12-07 (T003; see `contracts/analyst-allowlist.md`).
- R1, R2, R3, R7, R8 and R9 are reported discrepancies, not resolved.
- Next step, when the prototype owner chooses: `/speckit-tasks`, for the M3–M4 slice only. It is not started automatically.
