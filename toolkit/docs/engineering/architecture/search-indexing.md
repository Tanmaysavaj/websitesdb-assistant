---
id: B-flow-search-indexing
class: B
kind: flow
status: draft
summary: How Elasticsearch indexes are built, kept in sync and queried, from frontend search to API to ES
depends_on: []
sources:
  - 'api | refs/remotes/origin/azure-dev | a805ca9f5d01ce51c5c9fe57fcd92e68f0715c38 | handler/search.go app.go handler/ministry.go handler/division.go handler/domain.go handler/site.go handler/user.go'
  - 'api | refs/remotes/origin/azure-stage | 9b94feeeea8d718f2eeb5c43fdaf079b1a4ca140 | handler/search.go app.go handler/ministry.go handler/division.go handler/domain.go handler/site.go handler/user.go'
  - 'api | refs/remotes/origin/azure-prod | 9f05bf77326aa0430284ec2eb8bfffa047095525 | handler/search.go app.go handler/ministry.go handler/cluster.go handler/domain.go handler/site.go handler/user.go'
  - 'frontend | refs/remotes/origin/azure-dev | a226ba65a43323231181145271a4102d7f12be0f | composables/useApiService.ts'
  - 'frontend | refs/remotes/origin/azure-stage | 2b03abfa5c1700c8063ce7d62126ff25495a8b56 | composables/useApiService.ts'
  - 'frontend | refs/remotes/origin/azure-prod | 6552bbf8aa4c39bab6fbb9d16d51f75f9eadb283 | composables/useApiService.ts'
anchors:
  - 'api | * | handler/search.go | func atomicReindex(alias, label string'
  - 'api | * | handler/search.go | func swapAlias('
  - 'api | * | handler/search.go | func ScheduleReindex() {'
  - 'api | * | handler/search.go | func RunFullIndex() error {'
  - 'api | * | handler/search.go | func IndexSearch(c echo.Context) error {'
  - 'api | * | handler/search.go | func ReturnSearch(c echo.Context) error {'
  - 'api | * | handler/search.go | func IndexRecord(index string, id int'
  - 'api | * | handler/search.go | func DeleteRecord(index string, id int'
  - 'api | * | handler/search.go | atomicReindex("domain"'
  - 'api | * | handler/search.go | atomicReindex("ministry"'
  - 'api | * | handler/search.go | atomicReindex("member"'
  - 'api | * | handler/search.go | atomicReindex("gensite"'
  - 'api | * | handler/search.go | atomicReindex("socialmedia"'
  - 'api | * | handler/search.go | getenvLookup("ES_HOST")'
  - 'api | * | app.go | server.GET("/api/search/:index", handler.ReturnSearch)'
  - 'api | * | app.go | secureAPI.GET("indexSearch", handler.IndexSearch)'
  - 'api | * | app.go | ticker := time.NewTicker(24 * time.Hour)'
  - 'api | * | app.go | handler.ScheduleReindex()'
  - 'api | * | handler/ministry.go | ReindexMinistry('
  - 'api | * | handler/ministry.go | ScheduleReindex()'
  - 'api | * | handler/domain.go | ReindexDomain('
  - 'api | * | handler/site.go | ReindexGenSite('
  - 'api | * | handler/user.go | ReindexUser('
  - 'api | * | handler/user.go | ScheduleReindex()'
  - 'api | refs/remotes/origin/azure-dev | handler/search.go | atomicReindex("division"'
  - 'api | refs/remotes/origin/azure-dev | handler/search.go | case "division":'
  - 'api | refs/remotes/origin/azure-dev | handler/search.go | func ReindexSocialSite('
  - 'api | refs/remotes/origin/azure-dev | handler/division.go | ReindexDivision('
  - 'api | refs/remotes/origin/azure-dev | handler/division.go | ScheduleReindex()'
  - 'api | refs/remotes/origin/azure-stage | handler/search.go | atomicReindex("division"'
  - 'api | refs/remotes/origin/azure-stage | handler/search.go | case "division":'
  - 'api | refs/remotes/origin/azure-stage | handler/search.go | func ReindexSocialSite('
  - 'api | refs/remotes/origin/azure-stage | handler/division.go | ReindexDivision('
  - 'api | refs/remotes/origin/azure-stage | handler/division.go | ScheduleReindex()'
  - 'api | refs/remotes/origin/azure-prod | handler/search.go | atomicReindex("cluster"'
  - 'api | refs/remotes/origin/azure-prod | handler/search.go | case "cluster":'
  - 'api | refs/remotes/origin/azure-prod | handler/search.go | func ReindexSocialMedia('
  - 'api | refs/remotes/origin/azure-prod | handler/cluster.go | ReindexCluster('
  - 'frontend | * | composables/useApiService.ts | "/search/member"'
  - 'frontend | * | composables/useApiService.ts | "/search/domain"'
  - 'frontend | * | composables/useApiService.ts | "/search/ministry"'
  - 'frontend | * | composables/useApiService.ts | "/search/url"'
  - 'frontend | * | composables/useApiService.ts | "/indexSearch"'
  - 'frontend | refs/remotes/origin/azure-dev | composables/useApiService.ts | "/search/division"'
  - 'frontend | refs/remotes/origin/azure-stage | composables/useApiService.ts | "/search/division"'
  - 'frontend | refs/remotes/origin/azure-prod | composables/useApiService.ts | "/search/cluster"'
verified_date: 2026-12-04
verified_method: ai-assisted code read + anchors (draft; awaiting human review)
verified_by: pending-human-review
consumers: []
---

# Search indexing and retrieval

> **Class B: verified application knowledge (status: draft).** The facts below were read from the
> code at the pinned commits, and every one is covered by an anchor. They become `verified` only
> after a human reviewer confirms them. During a task, run
> `tools/knowledge/check.sh --doc B-flow-search-indexing --at api=HEAD` first.

## Scope

This covers how Elasticsearch (ES) indexes are built and swapped, how writes keep them in sync, and
how the frontend queries them. It does not cover query relevance details in `search*` functions,
ES mappings, or the ES deployment.

## Facts

The mechanism is **shared** across api `azure-dev`, `azure-stage` and `azure-prod` unless a fact is
marked otherwise.

1. **One builder per alias.** `api:handler/search.go` rebuilds each alias with
   `atomicReindex(alias, label, populate)`. The aliases at every ref are `domain`, `ministry`,
   `member`, `gensite` and `socialmedia`. The sixth alias is a **variant** (see below).
2. **Atomic swap.** Per its code comments, `atomicReindex` bulk-loads a new physical index and only
   repoints the alias (`swapAlias`) after success. A failed build is removed and the live alias is
   left untouched. Readers and per-record writes always go through the alias.
3. **Full rebuild** (`RunFullIndex`) is triggered by:
   - API start-up, then every 24 hours: a goroutine in `api:app.go` calls `handler.ScheduleReindex()`
     and uses `time.NewTicker(24 * time.Hour)`;
   - `GET /api/indexSearch` (`secureAPI` group → `IndexSearch`), which calls `RunFullIndex()`
     synchronously. Frontend caller: `reindexSearch()` → `"/indexSearch"`;
   - merge handlers calling `ScheduleReindex()`: `MergeMinistries` (`handler/ministry.go`) and
     `MergeUsers` (`handler/user.go`) at every ref, plus `MergeDivisions` (`handler/division.go`)
     at dev and stage only.

   `ScheduleReindex` coalesces concurrent requests, so one rebuild runs and at most one more is
   queued (code comment).
4. **Per-record sync.** Create, update and delete handlers keep ES current without a full rebuild.
   They call `Reindex<Entity>(id)`, which calls `IndexRecord(alias, id, doc)`, or call
   `DeleteRecord(alias, id)`. This was observed in `handler/ministry.go`, `handler/domain.go`,
   `handler/site.go` and `handler/user.go` at every ref, and in the division/cluster handler of
   each ref.
5. **Query path.** `GET /api/search/:index` → `ReturnSearch` is registered on the root `server`
   group, outside the `secureAPI` JWT group (see `map.sh routes`). `ReturnSearch` switches on
   `:index`.
6. **Frontend.** `frontend:composables/useApiService.ts` calls `/search/member`, `/search/domain`,
   `/search/ministry` and `/search/url` through `$api` at every frontend ref, plus the variant
   alias.
7. **Configuration.** `createSearchClient` reads the environment variable names `ES_HOST`,
   `ES_USER` and `ES_PASS` (names only; values are environment configuration).

## Variants

| Aspect | api/frontend `azure-dev`, `azure-stage` | api/frontend `azure-prod` |
| --- | --- | --- |
| Sixth ES alias | `division` | `cluster` |
| `ReturnSearch` case / frontend path | `case "division"` / `"/search/division"` | `case "cluster"` / `"/search/cluster"` |
| Social-media per-record function | `ReindexSocialSite` | `ReindexSocialMedia` |
| Division/cluster per-record function | `ReindexDivision` (`handler/division.go`) | `ReindexCluster` (`handler/cluster.go`) |
| Full rebuild from a division/cluster merge | yes (`MergeDivisions`, anchored) | no merge handler or route at this ref (absence; checked by reading, not anchored) |

The `cluster` → `division` rename is described in **B-area-ministries-divisions**.

## Cross-repository dependencies

- **Adding or renaming a searchable entity** touches:
  - the API builder (`atomicReindex` call and its populate function);
  - the per-record `Reindex*` function;
  - the `ReturnSearch` case;
  - the frontend `/search/<index>` call and its result types and components.

  The API and frontend must be released together. `map.sh links` across refs shows the mismatch.
- **Changing columns of an indexed entity** means reviewing that entity's populate function and its
  per-record `Reindex*` document in `handler/search.go`.
- **New write handlers** for an indexed entity must call the matching `Reindex*` or `DeleteRecord`.
  Otherwise ES stays out of date until the next full rebuild.
- **Infrastructure.** The API needs the ES endpoint and credentials through the environment
  variables above. Deployment wiring is not covered here.

## Related observed patterns (class C)

None recorded yet.

## Not verifiable from in-scope evidence

- ES cluster configuration, security and mappings in the Azure environments.
- Whether the 24-hour rebuild runs as expected in each environment. That depends on runtime.
