---
id: B-area-ministries-divisions
class: B
kind: area
status: draft
summary: Ministries and their divisions (named "clusters" at azure-prod), from frontend pages to API routes and handlers, plus search
depends_on: [B-flow-search-indexing]
sources:
  - 'api | refs/remotes/origin/azure-dev | a805ca9f5d01ce51c5c9fe57fcd92e68f0715c38 | app.go handler/ministry.go handler/division.go model/division.go'
  - 'api | refs/remotes/origin/azure-stage | 9b94feeeea8d718f2eeb5c43fdaf079b1a4ca140 | app.go handler/ministry.go handler/division.go model/division.go'
  - 'api | refs/remotes/origin/azure-prod | 9f05bf77326aa0430284ec2eb8bfffa047095525 | app.go handler/ministry.go handler/cluster.go model/cluster.go'
  - 'frontend | refs/remotes/origin/azure-dev | a226ba65a43323231181145271a4102d7f12be0f | composables/useApiService.ts pages/ministries/create/index.vue pages/divisions/create/index.vue pages/divisions/[id]/edit/index.vue components/block/division-form/DivisionForm.vue components/block/MergeDivisionsForm.vue'
  - 'frontend | refs/remotes/origin/azure-stage | 2b03abfa5c1700c8063ce7d62126ff25495a8b56 | composables/useApiService.ts pages/ministries/create/index.vue pages/divisions/create/index.vue pages/divisions/[id]/edit/index.vue components/block/division-form/DivisionForm.vue components/block/MergeDivisionsForm.vue'
  - 'frontend | refs/remotes/origin/azure-prod | 6552bbf8aa4c39bab6fbb9d16d51f75f9eadb283 | composables/useApiService.ts pages/ministries/create/index.vue pages/clusters/create/index.vue pages/clusters/[id]/edit/index.vue components/block/cluster-form/ClusterForm.vue'
anchors:
  - 'api | * | app.go | server.GET("/api/ministries", handler.GetMinistries)'
  - 'api | * | app.go | server.GET("/api/ministry/:id", handler.GetMinistry)'
  - 'api | * | app.go | secureAPI.PUT("ministry", handler.AddMinistry)'
  - 'api | * | app.go | secureAPI.POST("ministry/:id", handler.UpdateMinistry)'
  - 'api | * | app.go | secureAPI.DELETE("ministry/:id", handler.DeleteMinistry)'
  - 'api | * | app.go | secureAPI.GET("relatedMinistries/:id", handler.GetRelatedMinistries)'
  - 'api | * | handler/ministry.go | func MergeMinistries(c echo.Context) error {'
  - 'api | refs/remotes/origin/azure-dev | app.go | server.GET("/api/ministriesDivisions", handler.GetMinistriesDivisions)'
  - 'api | refs/remotes/origin/azure-dev | app.go | secureAPI.PUT("division", handler.AddDivision)'
  - 'api | refs/remotes/origin/azure-dev | app.go | secureAPI.POST("division/merge", handler.MergeDivisions)'
  - 'api | refs/remotes/origin/azure-dev | app.go | secureAPI.POST("ministry/merge", handler.MergeMinistries)'
  - 'api | refs/remotes/origin/azure-dev | app.go | func initDivisionRoutes'
  - 'api | refs/remotes/origin/azure-dev | handler/division.go | func MergeDivisions(c echo.Context) error {'
  - 'api | refs/remotes/origin/azure-dev | model/division.go | INTO division '
  - 'api | refs/remotes/origin/azure-dev | model/division.go | div_id'
  - 'api | refs/remotes/origin/azure-stage | app.go | server.GET("/api/ministriesDivisions", handler.GetMinistriesDivisions)'
  - 'api | refs/remotes/origin/azure-stage | app.go | secureAPI.PUT("division", handler.AddDivision)'
  - 'api | refs/remotes/origin/azure-stage | app.go | secureAPI.POST("division/merge", handler.MergeDivisions)'
  - 'api | refs/remotes/origin/azure-stage | app.go | secureAPI.POST("ministry/merge", handler.MergeMinistries)'
  - 'api | refs/remotes/origin/azure-stage | app.go | func initDivisionRoutes'
  - 'api | refs/remotes/origin/azure-stage | handler/division.go | func MergeDivisions(c echo.Context) error {'
  - 'api | refs/remotes/origin/azure-stage | model/division.go | INTO division '
  - 'api | refs/remotes/origin/azure-stage | model/division.go | div_id'
  - 'api | refs/remotes/origin/azure-prod | app.go | server.GET("/api/ministriesClusters", handler.GetministriesClusters)'
  - 'api | refs/remotes/origin/azure-prod | app.go | secureAPI.PUT("cluster", handler.AddCluster)'
  - 'api | refs/remotes/origin/azure-prod | app.go | secureAPI.POST("ministry/merge/:min1/:min2/:name/:acc", handler.MergeMinistries)'
  - 'api | refs/remotes/origin/azure-prod | app.go | func initClusterRoutes'
  - 'api | refs/remotes/origin/azure-prod | handler/cluster.go | func AddCluster('
  - 'api | refs/remotes/origin/azure-prod | model/cluster.go | INTO cluster '
  - 'api | refs/remotes/origin/azure-prod | model/cluster.go | cluster_id'
  - 'frontend | * | composables/useApiService.ts | function getMinistries('
  - 'frontend | * | composables/useApiService.ts | function createMinistry('
  - 'frontend | * | pages/ministries/create/index.vue | middleware: ["admin"]'
  - 'frontend | refs/remotes/origin/azure-dev | composables/useApiService.ts | function mergeDivisions('
  - 'frontend | refs/remotes/origin/azure-dev | composables/useApiService.ts | "/division/merge"'
  - 'frontend | refs/remotes/origin/azure-dev | composables/useApiService.ts | "/divisions"'
  - 'frontend | refs/remotes/origin/azure-dev | pages/divisions/create/index.vue | middleware: ["admin"]'
  - 'frontend | refs/remotes/origin/azure-dev | pages/divisions/[id]/edit/index.vue | middleware: ["admin"]'
  - 'frontend | refs/remotes/origin/azure-stage | composables/useApiService.ts | function mergeDivisions('
  - 'frontend | refs/remotes/origin/azure-stage | composables/useApiService.ts | "/division/merge"'
  - 'frontend | refs/remotes/origin/azure-stage | composables/useApiService.ts | "/divisions"'
  - 'frontend | refs/remotes/origin/azure-stage | pages/divisions/create/index.vue | middleware: ["admin"]'
  - 'frontend | refs/remotes/origin/azure-stage | pages/divisions/[id]/edit/index.vue | middleware: ["admin"]'
  - 'frontend | refs/remotes/origin/azure-prod | composables/useApiService.ts | function getClusters('
  - 'frontend | refs/remotes/origin/azure-prod | composables/useApiService.ts | "/clusters"'
  - 'frontend | refs/remotes/origin/azure-prod | pages/clusters/create/index.vue | middleware: ["admin"]'
  - 'frontend | refs/remotes/origin/azure-prod | pages/clusters/[id]/edit/index.vue | middleware: ["admin"]'
verified_date: 2026-12-04
verified_method: ai-assisted code read + anchors (draft; awaiting human review)
verified_by: pending-human-review
consumers: []
---

# Area: Ministries and divisions (clusters)

> **Class B area card: verified application knowledge (status: draft).** This is a navigation aid
> with an explicit **branch variant**: the second-level organisational unit is called **division**
> at `azure-dev`/`azure-stage` and **cluster** at `azure-prod`. Before relying on it, inspect your
> working branch with
> `tools/knowledge/check.sh --doc B-area-ministries-divisions --at api=HEAD --at frontend=HEAD`.
> The probe reports which variant your branch matches.

## Purpose

This area lists, creates, updates, deletes and merges ministries, and the organisational unit that
groups them (division or cluster). The data is also indexed for search (see
**B-flow-search-indexing**).

## Entry points

| Layer | dev / stage (division) | prod (cluster) | Notes |
| --- | --- | --- | --- |
| Frontend pages | `pages/ministries/*`, `pages/divisions/*` | `pages/ministries/*`, `pages/clusters/*` | create/edit pages use `middleware: ["admin"]` |
| Frontend forms | `components/block/division-form/DivisionForm.vue`, `components/block/MergeDivisionsForm.vue` | `components/block/cluster-form/ClusterForm.vue` | |
| Frontend API calls | `useApiService.ts`: `getMinistries`, `createMinistry`, … `getDivisions`, `mergeDivisions` | `useApiService.ts`: `getMinistries`, `createMinistry`, … `getClusters` | full list: `map.sh fe-calls` |
| API routes | `app.go` `initMinistryRoutes`, `initDivisionRoutes` | `app.go` `initMinistryRoutes`, `initClusterRoutes` | full list: `map.sh routes` |
| Handlers | `handler/ministry.go`, `handler/division.go` | `handler/ministry.go`, `handler/cluster.go` | |
| Data access (SQL) | `model/division.go`: table `division`, column `div_id` | `model/cluster.go`: table `cluster`, column `cluster_id` | SQL lives in `model/`; there is no schema or migration source in scope |
| Search | alias `division`, plus `ministry` | alias `cluster`, plus `ministry` | B-flow-search-indexing |

## Access control (as implemented in routing)

- **Root `server` group** (outside the `secureAPI` JWT group), at every ref: `GET /api/ministries`
  and `GET /api/ministry/:id`. Also `GET /api/ministriesDivisions` (dev/stage) or
  `GET /api/ministriesClusters` (prod).
- **All other routes in this area** are registered on `secureAPI`, which declares
  `echojwt.JWT` and `handler.MaintenanceMode` (`map.sh routes` shows the group middleware). This
  includes ministry create (`PUT ministry`), update (`POST ministry/:id`) and delete
  (`DELETE ministry/:id`).
- **Frontend:** the ministry and division/cluster create/edit pages declare the `admin` route
  middleware.
- **Not covered by this card:** permission checks inside handlers (role or ownership logic).

## Variants

| Aspect | `azure-dev` / `azure-stage` (api and frontend) | `azure-prod` (api and frontend) |
| --- | --- | --- |
| Unit name in code, routes, pages | division (`/division`, `/divisions`, `pages/divisions`) | cluster (`/cluster`, `/clusters`, `pages/clusters`) |
| Combined list route | `GET /api/ministriesDivisions` → `GetMinistriesDivisions` | `GET /api/ministriesClusters` → `GetministriesClusters` |
| Ministry merge route | `POST ministry/merge` (no path parameters) | `POST ministry/merge/:min1/:min2/:name/:acc` |
| Unit merge | `POST division/merge` → `MergeDivisions`; frontend `mergeDivisions` | none |
| SQL table / column (`model/`) | `division` / `div_id` | `cluster` / `cluster_id` |
| Search alias | `division` | `cluster` |

## Change impact checklist

- **Routes.** Renaming or adding routes here requires matching changes to the `useApiService.ts`
  functions. Run
  `map.sh links --api-ref <api ref> --fe-ref <frontend ref>` to see unmatched calls. Pairing
  frontend `azure-dev` with api `azure-prod` leaves the division calls (for example `/division`,
  `/divisions`, `/division/merge`, `/ministriesDivisions`) without an API route, so **the API and
  frontend must be released together**.
- **Schema.** Code at dev/stage expects table `division` and column `div_id`, while code at prod
  expects `cluster` and `cluster_id`. Releasing the division code therefore depends on a database
  schema change. Neither the change itself nor how it's applied is visible in the in-scope
  repositories.
- **Merges.** Merges trigger a full search rebuild (`ScheduleReindex`). Create, update and delete
  trigger per-record reindexing, so any change to these handlers must keep both behaviours
  (B-flow-search-indexing).
- **Shared components.** Other forms include ministry/division sections, for example
  `components/block/domain-form/section/MinistryAndDivision.vue` (dev/stage) and
  `components/block/site-form/section/MinistryAndDivisionInfo.vue`. Check these when the data shape
  changes. They were located by file name and are not anchored.

## Related observed patterns (class C)

None recorded yet.

## Not verifiable from in-scope evidence

- How and when the database schema is changed from `cluster`/`cluster_id` to `division`/`div_id` in
  each environment.
- Handler-level authorization rules for this area, which this card doesn't cover.
