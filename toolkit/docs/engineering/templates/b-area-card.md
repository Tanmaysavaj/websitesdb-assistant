---
id: B-area-<name>
class: B
kind: area
status: draft
summary: <one line: what this functional area is and where it lives>
depends_on: []
sources:
  - 'api | refs/remotes/origin/<branch> | <full 40-char sha> | app.go handler/<x>.go'
  - 'frontend | refs/remotes/origin/<branch> | <full 40-char sha> | composables/useApiService.ts pages/<x>/index.vue'
anchors:
  - 'api | * | app.go | <route registration shared by every cited api ref>'
  - 'frontend | * | composables/useApiService.ts | <function or path literal>'
verified_date: YYYY-MM-DD
verified_method: code-read+anchors
verified_by: pending-human-review
consumers: []
---

# Area: <name>

> **Class B area card: verified application knowledge.** It's a navigation aid: it tells you where
> the functionality lives and what it connects to. Use `map.sh` for exhaustive endpoint lists, and
> inspect the working branch before relying on it.

## Purpose

One paragraph describing what the code does, based only on what the code shows. No business rules
the code doesn't show.

## Entry points

| Layer | Location (`repo:path`) | Notes |
| --- | --- | --- |
| Frontend pages | `frontend:pages/<x>/…` | route middleware, if any |
| Frontend components | `frontend:components/…` | |
| Frontend API calls | `frontend:composables/useApiService.ts` (functions) | `map.sh fe-calls` |
| API routes | `api:app.go` (`init<X>Routes`) | `map.sh routes`; group and middleware |
| Handlers | `api:handler/<x>.go` | |
| Data | Tables and columns referenced by handler SQL | schema source is limited to API SQL |
| Search | Elasticsearch alias, plus how it's rebuilt or updated | see the search indexing document |
| Infrastructure | Services or configuration involved | |

## Access control (as implemented)

Route group (JWT or public), frontend route middleware, and any handler checks that were verified.
Mark anything not verified.

## Variants

| Aspect | `refs/remotes/origin/<a>` | `refs/remotes/origin/<b>` |
| --- | --- | --- |

## Change impact checklist

- If you change X, also check Y in another repository, or check deployment order.

## Related observed patterns (class C)

Link class C pattern documents by id. Don't record unverified inferences here (they are class D).

## Not verifiable from in-scope evidence

The limits of the evidence; not a list of open questions.
