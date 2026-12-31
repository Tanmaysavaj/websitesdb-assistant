---
id: C-pattern-<name>
class: C
kind: pattern
status: draft
summary: <one line: the recurring implementation shape that was observed>
depends_on: []
sources:
  - '<repo> | refs/remotes/origin/<branch> | <full 40-char sha> | <file of occurrence 1> <file of occurrence 2>'
anchors:
  - '<repo> | * | <file of occurrence 1> | <literal>'
  - '<repo> | * | <file of occurrence 2> | <literal>'
verified_date: YYYY-MM-DD
verified_method: code-read+anchors
verified_by: pending-human-review
consumers: []
---

# Pattern (observed): <name>

> **Class C: an observed implementation pattern, not an approved standard.** You may cite it as
> "existing pattern" when following local consistency. Never enforce it in review. Becoming a
> convention requires a class A decision record.

## Where observed

At least two independent occurrences, each pinned in `sources` and covered by an anchor.

| Occurrence | Location (`repo:path`) |
| --- | --- |

## Shape

The observed structure, described generically. No copied code blocks.

## Variations and counter-examples

Places that do it differently. Including these keeps the observation honest.

## Discrepancies with approved principles

Any conflict with class A principles. Report it; don't recommend copying it.

## Promotion status

`observed`. Link the A decision record here if the team later approves or rejects the pattern.
