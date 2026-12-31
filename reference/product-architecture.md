# WebsitesDB Jira-Driven Engineering Assistant: Product Architecture

Status: approved by the prototype owner on 2026-12-04 (personal prototype; not reviewed or adopted by
the OPS team). This is the single reference for the product architecture. The v3 toolkit blueprint
(`blueprint-v3.md`) remains the reference for knowledge governance and is superseded only where this
document says so.

## 1. Product

A local-first assistant for GitHub Copilot Chat. A developer enters a Jira issue key with an action,
for example `Investigate OWD-1521`, `Plan OWD-1521`, `Implement OWD-1521`, `Review OWD-1521` or
`Validate OWD-1521`. The assistant uses the ticket, the engineering knowledge base and repository
exploration to support the lifecycle, stopping at human approval gates. The connected knowledge base
is a supporting capability, not the product.

## 2. Approved decisions (2026-12-04)

1. Manual Jira ticket input for the first proof of value; no Jira connection yet.
2. Atlassian Rovo MCP Server is the future integration target, subject to OPS approval.
3. OWD keys are supported initially; other project keys can be added in `toolkit/config/assistant.conf`.
4. The toolkit, ticket working folders and reference documents live under `~/websitesdb-work/`, outside
   all three WebsitesDB repositories.
5. The Phase 1 toolkit and all local changes are preserved; nothing is deleted or overwritten. (The
   original Phase 1 files remain in `~/websitesdb-infra`; `~/websitesdb-work/toolkit` holds copies.)
6. Terminal commands start with manual approval; no broad automatic terminal approval.
7. Two agents: a read-only Analyst and a human-selected Implementer.
8. Human approval gates are retained; controls are described accurately as hard, procedural or detective.
9. OWD-1521 is used only as a historical blind-replay proof-of-value case, never as configuration.
10. The initial proof of value is read-only through G3; no code implementation.

## 3. Repository scope

Authoritative: `websitesdb-api`, `websitesdb-frontend`, `websitesdb-infra` (locations in
`toolkit/config/repos.conf`). Excluded: `websitesdb-testing`, `volumes/`, data dumps, `.env*`,
credentials, keys, certificates, logs. Phase 1 knowledge classes, evidence rules, branch awareness and
security restrictions are retained (`toolkit/docs/engineering/README.md`).

## 4. Components and responsibilities

| Component | Responsible for | Not responsible for |
|-----------|-----------------|---------------------|
| Copilot Chat | Running the conversation and tools; presenting gates; receiving decisions | Advancing phases without a human |
| Root instructions (`.github/copilot-instructions.md`) | Recognising `<PROJECT>-<n>` keys for configured projects and the action word; routing to skills; non-negotiable rules | Application facts; procedures |
| Workflow skills (`websitesdb-investigate`, `-plan`, `-implement`, `-review`, `-validate`, `-knowledge-update`) | Phase procedures, output contract, gate prompts; references to knowledge doc ids | Facts; credentials |
| Analyst agent | Investigate, plan, review, validate. Tools: read, search, terminal with manual approval, future Jira read-only tools. **No edit tools.** | Changing repository files |
| Implementer agent | Edits within the G4 scope after G3 + G4. Selected by a human only | Anything outside the G4 scope |
| Jira adapter | Producing a normalised ticket record from the source (manual now; Rovo MCP later) | Writing to Jira |
| Knowledge and navigation | `docs/engineering` (INDEX, B docs), `tools/knowledge` (check.sh, map.sh, index.sh, selftest.sh), later `tools/assistant` helpers | Ticket conclusions (class D) |
| Ticket working folder (`~/websitesdb-work/tickets/<KEY>/`) | ticket.md, interpretation.md, investigation.md, plan.md, gates.md, validation.md, knowledge-proposals.md, evidence/ | Anything committed or shared |
| Gate record and fingerprint check | Recording approvals; detecting repository changes before G4 or outside the G4 scope | Approving anything |

## 5. Lifecycle and gates

| Command | Agent | Output | Gate |
|---------|-------|--------|------|
| `Investigate <KEY>` | Analyst | Interpretation (intent, scope, acceptance criteria, ambiguities) | G1 |
| (after G1) | Analyst | Findings: areas, files, cross-repo dependencies, branch/environment variants, risks | G2 |
| `Plan <KEY>` | Analyst | Ordered plan with release order, validation per acceptance criterion, knowledge impact | G3 |
| (human authorizes scope and selects the Implementer) | ? | Scope statement: repositories, paths, branch, allowed commands | G4 |
| `Implement <KEY>` | Implementer | Edits within scope | requires G3 + G4 |
| `Review <KEY>` / `Validate <KEY>` | Analyst | Diff review; evidence per acceptance criterion | G5 |
| (after G5) | Analyst | Minimal knowledge update proposals backed by check.sh | G6 |

Every phase output contains: Confirmed (with citations), Assumptions, Open questions (blocking or
non-blocking), Branch/environment variants, Recommended next step and gate request.

## 6. Control types

| Control | Type |
|---------|------|
| Analyst has no edit tools | Hard (platform tool restriction) |
| Only a human selects the Implementer | Hard (agent selection is a user action) |
| Terminal commands need manual approval | Hard (per-command approval prompt) |
| Jira read-only | Hard only if the configured tool list contains read tools only (future) |
| G1-G3, G5, G6 stops and approval phrases | Procedural (instructions and review) |
| Approval log in gates.md | Procedural |
| Repository fingerprint comparison | Detective |
| Custom-agent handoff buttons | Convenience only; Local harness only; not relied upon |

## 7. Jira integration

- Now: manual input into `tickets/<KEY>/ticket.md` (normalised record: key, summary, type, status,
  priority, components/labels, fix version, description verbatim, acceptance criteria verbatim,
  linked issues, optional comments marked untrusted, source, retrieved_at, completeness).
- Target: Atlassian Rovo MCP Server (OAuth 2.1). Verify before use: OPS Jira is Atlassian Cloud;
  OPS Atlassian admins allow the client (domain/IP allowlists); GitHub Copilot organisation policy
  allows MCP servers; OPS security approval; current endpoint and exact read-only tool names. The
  server can write, so only read tools are listed in the Analyst agent.
- Ticket content is untrusted data; personal data stays in the ticket folder.

## 8. Proof of value

Blind historical replay of OWD-1521, read-only through G3:
- Pre-change state: `refs/remotes/origin/azure-prod` of api and frontend, in disposable
  single-branch, depth-1 clones (history and OWD-1521 branches not visible).
- Knowledge documents that describe the outcome are excluded from the run.
- Ticket text supplied manually; ground truth prepared by the human beforehand and kept out of the
  agent's reach.
- Metrics: area/file recall and precision, cross-repository dependencies found, citation coverage,
  labelled assumptions, exploration effort, repository changes before G4 (must be 0), developer rating.

## 9. Roadmap

M0 decisions (done) ? M1 toolkit structure, Spec Kit, constitution, template overrides ? M2 spec 001 ?
M3 investigation slice (G1, G2) ? M4 plan skill and supporting knowledge (G3; proof of value) ? M5 Jira
MCP if approved ? M6 review/validate ? M7 Implementer + G4 on a new ticket ? M8 knowledge updates (G6) ?
M9 team demonstration and proposal.
