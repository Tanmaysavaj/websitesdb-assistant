# OPS Engineering Toolkit: Architecture Blueprint v3 (reference copy)

Source: the v3 consolidated blueprint reviewed on 2026-12-04 (delivered in chat; this is a faithful
condensed copy of its decisions and rules). Items marked **[superseded]** were changed by
`product-architecture.md`, which takes precedence for product scope, components and location.

## 1. Vision and objectives
An engineering-support layer that understands WebsitesDB as one connected system (frontend, API,
MySQL/Elasticsearch, infrastructure), guides a developer or agent from a ticket to the affected code
with minimal exploration, and keeps that knowledge verifiably current.
Objectives: ticket to components in a few targeted reads; every implementation fact traceable to
repo, path/symbol and commit; automatic staleness detection with human-only re-verification; zero
effect on application runtime, builds, CI/CD and environment configuration; measured (not assumed)
reduction in context and premium-request use.
Non-goals: code-generation framework; automated authoritative writes; testing ownership; Azure,
Bitbucket or Jira claims without approved records; security remediation.

## 2. Scope and ownership
Authoritative: websitesdb-api, websitesdb-frontend, websitesdb-infra (all branches usable as
evidence, pinned to SHAs). Excluded: websitesdb-testing; volumes/ and dumps; certificates, keys,
.env*, logs, environment values; personal files. Systems not visible in repositories need an approved
decision record before being stated as facts. Exclusion is enforced by instructions, tooling
deny-lists and search exclusions (instructions alone are advisory).

## 3. Holistic understanding strategy
Understand once, structurally; re-verify lazily; generate what can be generated.
- System model (B, narrative): components, responsibilities, interactions, flows.
- Area cards (B): per functional area ? frontend entry points, API route groups, handlers, tables,
  search indexes, auth level, infrastructure touchpoints.
- Generated maps: routes, frontend?API calls, handler?tables, index?tables, page?middleware,
  compose services, env-var names. Regenerated on demand; never stale.

## 4. Cross-repository knowledge model
Link types: frontend file ? API call; API path ? route ? handler + middleware; handler ? SQL tables;
search index ? source tables; handler ? reindex trigger; page ? route middleware; route ?
permission rule (narrative); service ? image ? network ? env-var names; image ? pipeline ?
registry ? host update (narrative). Candidate areas: sites and domains; ministries and divisions
(cluster at prod vs division at dev/stage); users, roles and delegation; search; general sites and
social media; reports and exports; maintenance mode; web services; authentication.

## 5. Knowledge classes, authority and lifecycle
- A: principles and approved conventions (team approval; the only class that may become instructions).
- B: verified application knowledge (architecture, flows, contracts, authorization, data, search,
  infrastructure, deployment), pinned to commits; referenced by skills, never embedded.
- C: observed patterns, labelled "existing pattern"; promotion to A only via decision record.
- D: temporary (branch state, WIP, tickets, debugging, metrics, defect lists, open questions); never stored.
Authority: code at the relevant ref > verified B > historical reports; approved A > observed C;
conflicts reported as discrepancies; unverifiable claims labelled.
Lifecycle: draft ? verified ? needs-review ? stale ? verified (+ superseded). Automation only
downgrades; only human review sets verified.

## 6. Branch awareness and verification
Observed ref set: api/frontend refs/remotes/origin/azure-{dev,stage,prod}; infra local branch for local
docs and azure-* for deployment structure. Working ref inspected at task time. Rules: fully qualified
refs and full SHAs; never fetch or checkout; INCOMPLETE when refs or commits are missing; shared
behaviour vs variants recorded with ref-scoped anchors; azure-* read as structure only, anchors checked
by exit code. check.sh: pinned commit exists, source paths changed, anchors present, dependency status,
verification age, ref health and freshness.

## 7. Directory structure
**[superseded]** v3 placed the toolkit inside websitesdb-infra (.github/, docs/engineering/,
tools/knowledge/). It now lives in `~/websitesdb-work/toolkit/` with repository locations in
`config/repos.conf`; the original Phase 1 files remain in infra untouched.

## 8. Security and operational safeguards
Deny-list in tooling and instructions; structure-only extraction from environment refs; reports show
file names, symbols and SHAs only; read-only git tooling; read-only analysis agents; no deploy,
registry push, azure-* changes or credential handling; explicit-path staging only. Instructions are
advisory; tooling deny-lists are the hard control.

## 9. Ticket-driven workflow
Understand ticket ? navigate (INDEX, area card) ? trace dependencies (maps) ? assess impact (API
contract, frontend callers, authorization, tables, search reindex, infrastructure, test ids, release
ordering) ? inspect current code (mandatory) ? plan ? implement (approved conventions; existing
patterns cited; discrepancies not copied) ? review ? maintain knowledge (minimal proposals).
**[extended]** by the gated lifecycle in `product-architecture.md` ?5.

## 10. Skills and agents
v3: skills trace, impact-analysis, ticket-plan, api-change, frontend-change, code-review,
knowledge-maintenance (+ conditional data/search/infra-change); agents planner and reviewer, implementer
deferred. **[superseded]** by `product-architecture.md` ?4: workflow skills per lifecycle phase and two
agents (read-only Analyst, human-selected Implementer).

## 11. Change-driven knowledge maintenance
Triggers: end of each ticket, periodic sweep, lazily on a failing check. Flow: changed files ? matching
docs (sources/anchors) and dependants ? consuming skills ? classify (no impact / re-verify / update /
variant) ? smallest update with SHAs ? non-author review. Proportionality: anchors hold and meaning
unchanged ? SHA bump with light review; one-off implementations never become patterns.

## 12. Token efficiency
Root instructions small; path instructions only when matched; skills on demand; INDEX once per task;
1-2 area cards per task; flow docs only when needed; maps as filtered script output; one session for
the main flow; no subagent fan-out for navigation; no recurring clarification questions.

## 13. Minimum viable Phase 1 (delivered)
Governance README, templates, check.sh, map.sh (routes, fe-calls, links), index generator, core
instructions, two seed documents, self-test.

## 14. Pilot measurement
Metrics: files and areas read, repo-wide searches, premium requests (if available), context use,
clarification questions, planning accuracy (components planned vs merged), cross-repo misses, rework,
documentation errors found, developer experience. Measured vs qualitative kept separate; no projected
savings without data.

## 15. Risks and decisions
Risks: knowledge rot and review fatigue; ref ambiguity; search blind spot; secret exposure through
agents; heuristic map errors; infra divergence between local and azure-*; nested repositories opened
standalone; easy promotion of observed patterns; platform format changes; low adoption.
Open team decisions at v3: approvers; A principle set; age thresholds; whether fe-* test ids are an
external contract; schema knowledge source. (The toolkit home, ref set and tool runtime were decided:
git + bash + awk.)
