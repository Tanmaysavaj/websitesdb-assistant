---
id: B-<kind>-<name>
class: B
kind: architecture            # architecture | flow
status: draft
summary: <one line: the question this document answers>
depends_on: []
sources:
  - '<api|frontend|infra> | refs/remotes/origin/<branch> | <full 40-char sha> | <file> [<file>...]'
anchors:
  - '<repo> | * | <file> | <literal shared by every source of this repo>'
  - '<repo> | refs/remotes/origin/<branch> | <file> | <literal specific to that ref>'
verified_date: YYYY-MM-DD
verified_method: code-read+anchors
verified_by: pending-human-review
consumers: []
---

# <Title>

> **Class B: verified application knowledge.** The facts below hold at the pinned commits in the
> front matter. Before relying on them in a task, inspect the working branch
> (`tools/knowledge/check.sh --doc <id> --at <repo>=HEAD`). Status `draft` means no human has
> reviewed it yet.

## Scope

What this document covers, and what it deliberately leaves out.

## Facts

One claim per bullet. Each claim names its evidence as `repo:path` plus a symbol, and says whether
it is **shared** across all cited refs or **ref-specific**. Each claim should be covered by an
anchor.

- <claim> (shared; `api:handler/x.go` `func X`)

## Variants

Include this section only when cited refs differ. Explain each difference; don't pick a winner.

| Aspect | `refs/remotes/origin/<a>` | `refs/remotes/origin/<b>` |
| --- | --- | --- |

## Cross-repository dependencies

Write each as "a change here needs a check or change there", for example "renaming an API route
needs `composables/useApiService.ts`". Use `tools/knowledge/map.sh` for the current list of
endpoints and callers rather than copying it here.

## Related observed patterns (class C)

Link class C pattern documents by id. Don't record unverified inferences here; they are class D and
are not stored.

## Not verifiable from in-scope evidence

Things the repositories don't show, such as Azure configuration or runtime behaviour. This states
the limits of the evidence; it is not a list of open questions.
