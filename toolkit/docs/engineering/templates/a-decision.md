---
id: A-decision-<nnn>-<name>
class: A
kind: decision                # decision | principle
status: verified               # verified = approved by the approvers named below
summary: <one line: what was decided>
depends_on: []
sources: []                   # optional: implementation evidence that the decision refers to
anchors: []
approved_by: <names or roles>
approved_date: YYYY-MM-DD
supersedes: []
verified_date: YYYY-MM-DD     # date of approval or last review
verified_method: team-review
verified_by: <approvers>
consumers: []                 # instructions or skills that enforce this decision
---

# Decision: <title>

> **Class A: approved engineering decision or principle.** Once approved (`status: verified`), it is
> authoritative for intended behaviour and team conventions. Where the code differs, report the
> discrepancy; don't silently pick one side.

## Context

The problem, the constraints, and the evidence (link B documents by id).

## Decision

What the team decided, stated as testable rules.

## Consequences

What changes for developers and agents, and what becomes non-compliant.

## Conformance

How to check conformance: review checklist item, command or anchor. Report known existing
discrepancies through the normal backlog. Don't paste them here.

## Review

When or why this decision should be revisited.
