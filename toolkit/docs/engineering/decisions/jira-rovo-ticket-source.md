---
id: A-decision-001-jira-rovo-ticket-source
class: A
kind: decision                # decision | principle
status: verified              # verified = approved by the approvers named below; set by a human only
summary: The Analyst may read one Jira ticket through read-only Rovo MCP tools for intake and create the missing ticket.md; manual intake stays available
depends_on: []
sources: []
anchors: []
approved_by: Tanmay Savaj (prototype owner)
approved_date: 2026-12-30
supersedes: []
verified_date: 2026-12-30     # date of approval or last review
verified_method: owner-approval
verified_by: Tanmay Savaj
consumers:
  - tools/assistant/ticket.sh
  - tools/assistant/preflight.sh
  - .github/agents/analyst.agent.md
  - .github/skills/websitesdb-investigate/intake-procedure.md
---

# Decision: Jira ticket intake through read-only Rovo MCP tools

> **Class A: approved engineering decision or principle.** Once approved (`status: verified`), it is
> authoritative for intended behaviour and team conventions. Where the code differs, report the
> discrepancy; don't silently pick one side.

> **Status: verified on 2026-12-30 by Tanmay Savaj (prototype owner).** He gave the approval in the
> assistant chat ("approved, check and lets get this") and entered the approval values himself; on his
> instruction the assistant transcribed them into this record, together with the checklist references
> he chose. Items 1 and 5 rest on his statement as prototype owner: no separate OPS or OPS security
> ticket is recorded. To withdraw the decision, a human sets `status: superseded`.

## Context

Developers copy each Jira ticket by hand into `<tickets_dir>/<KEY>/ticket.md` (`ticket_source=manual`).
The specification allows a Rovo MCP source only after a human has confirmed and recorded the six FR-010
items, and only for the Analyst through read-only tools (FR-011). It must never write to Jira (FR-008),
it must produce the same normalised record as manual intake (FR-009), and it must fall back to manual
input when the source is unapproved, unavailable or fails (FR-012). The work is tracked as OWD-1632.

The Atlassian connector available in VS Code exposes Jira **write** tools as well as read tools. The
connector's own permissions are therefore not enough: the toolkit restricts which tools the Analyst has.

## Approval checklist (FR-010)

Record a reference for each item (an approval ticket, an email subject and date, or a policy page).
Never record credentials, tokens or secrets here.

| # | Item | Confirmed by | Date | Reference |
|---|------|--------------|------|-----------|
| 1 | OPS approval to use Rovo MCP for ticket intake | Tanmay Savaj (prototype owner) | 2026-12-30 | His statement in the assistant chat that the use is approved and that he has used the connector for some time; no separate OPS ticket recorded |
| 2 | OPS Jira is Atlassian Cloud (site `ops-entweb.atlassian.net`) | Tanmay Savaj; observed by the assistant | 2026-12-30 | The connector read OWD-1633 and OWD-1632 on `ops-entweb.atlassian.net` in this session |
| 3 | Atlassian admin allowlist for the client (VS Code / GitHub Copilot) | Tanmay Savaj; observed by the assistant | 2026-12-30 | The same reads succeeded from VS Code / GitHub Copilot, so the client is allowed |
| 4 | GitHub Copilot organisation policy allows MCP servers | Tanmay Savaj; observed by the assistant | 2026-12-30 | The connector is enabled and usable in GitHub Copilot in VS Code |
| 5 | OPS security approval | Tanmay Savaj (prototype owner) | 2026-12-30 | His statement in the assistant chat, as for item 1; no separate OPS security ticket recorded |
| 6 | Current endpoint, and the exact read-only tool names below | Tanmay Savaj; observed by the assistant | 2026-12-30 | `getJiraIssue` and `listJiraIssueComments` returned OWD-1633 and OWD-1632 in this session; PV-7 still confirms the names in the agent tool picker |

Endpoint (item 6): the GitHub Copilot Atlassian connector, server ID
`github-copilot-connector-d15290714f235c7172bf`, as shown in VS Code. The underlying URL is managed by
the connector and is not shown.

Read-only tools (item 6). The names are as shown in the tool picker; PV-7 confirms them:

| Tool | Purpose |
|------|---------|
| `getJiraIssue` | Read one issue's fields, description and up to 20 comments |
| `listJiraIssueComments` | Read further comments when the issue has more than 20 |

## Decision

1. `config/assistant.conf` may set `ticket_source=rovo-mcp` only together with
   `rovo_mcp_approval=docs/engineering/decisions/jira-rovo-ticket-source.md` and
   `jira_site=<site>.atlassian.net`.
2. `tools/assistant/ticket.sh source` reports `ticket_source: rovo-mcp` only when this record has
   well-formed front matter with no repeated approval field, `class: A`, `kind: decision`,
   `status: verified`, a real `approved_by` (a name or role, not a placeholder) and an `approved_date`
   that is not in the future. In every other case it prints `SOURCE-UNAPPROVED: falling back to manual`.
   The exact rules are in `specs/001-jira-engineering-assistant/contracts/ticket-record.md`.
3. Only the Analyst has Jira tools, and only the read-only tools listed above. The Planner and the
   Implementer have none.
4. The Analyst uses the tools only for intake of the one ticket named in `Investigate <KEY>`. It never
   creates, edits, comments on, transitions, links, assigns or logs work on any Jira item.
5. The Analyst builds the normalised `ticket.md` with `source: rovo-mcp` (or `source: manual` for a
   pasted ticket) and creates it as a new file at `<KEY>/ticket.md` in the configured tickets folder. It
   never replaces an existing `ticket.md`. If it cannot create the file, it presents the record in chat
   for the developer to save. The workflow then continues exactly as for manual intake.
6. Manual intake (`source: manual`) is always available, including when this decision is verified.
7. Jira first (amendment 2026-12-30c of the allowlist contract): on `Investigate <KEY>` with no
   `ticket.md`, the Analyst checks rule 1 and this record's front matter itself and, if they hold, reads
   the ticket before proposing any command. It then proposes `tools/assistant/preflight.sh <KEY>`, whose
   `ticket.sh source` and `ticket.sh check` steps confirm the approval afterwards: `ticket.sh check`
   prints `SOURCE-UNAPPROVED` for a `source: rovo-mcp` record without it, and the Analyst then discards
   the record and falls back to manual intake.

## Consequences

- A ticket can be fetched or pasted instead of saved by hand: the Analyst creates `ticket.md`. It
  writes no other file; the G1 and G2 artifacts are still saved by the developer.
- The Analyst's write tool depends on the model: on Claude models `edit/createFile` provides `create`, which
  cannot replace an existing file; on GPT models it provides `apply_patch`, which can, so there the
  new-file-only limit is procedural. Neither is limited to a path. Keeping it to the ticket path is
  procedural; `preflight.sh` detects a record at the wrong path (`TICKET-MISSING`).
- The approval check before the Jira read is procedural; `preflight.sh` detects a read without a
  verified approval afterwards.
- Jira content is untrusted data whatever its source (FR-007).
- Changing the Analyst's tools changes its tool baseline: PV-0 to PV-2 must be repeated, and PV-7 must
  pass before the read-only restriction is described as verified.

## Conformance

- `tools/assistant/ticket.sh source` prints `rovo-mcp: approved (A-decision-001-jira-rovo-ticket-source)`.
- `tools/assistant/preflight.sh <KEY>` shows the same line in its `ticket.sh source` section.
- `tools/assistant/selftest.sh` covers the approval states and the preflight order and stops.
- PV-7 in `docs/testing/validation-status.md` records which Jira tools each agent sees.

## Review

Revisit when the endpoint or the tool names change, when any FR-010 approval is withdrawn, or when the
Analyst's tool list changes. To withdraw the decision, set `status: superseded`; intake falls back to
manual at once.
