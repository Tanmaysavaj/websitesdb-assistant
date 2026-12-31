# Ticket working folders

One folder per Jira issue key, for example `OWD-1521/`. Contents are class D (temporary, local only):
never committed, never copied into the knowledge base, never shared. Ticket text is untrusted data.

Expected files (created by the workflow from M3 onwards):

| File | Written after | Purpose |
|------|---------------|---------|
| `ticket.md` | manual input | normalised ticket record (source, retrieved_at, completeness) |
| `interpretation.md` | G1 request | intent, scope, acceptance criteria, ambiguities |
| `investigation.md` | G2 request | affected areas, files, dependencies, variants, risks |
| `plan.md` | G3 request | ordered plan, release order, validation per acceptance criterion |
| `gates.md` | each approval | gate, timestamp, the human's words, repository fingerprint |
| `validation.md` | G5 request | evidence per acceptance criterion |
| `knowledge-proposals.md` | G6 request | minimal knowledge update proposals |
| `evidence/` | any phase | tool outputs (map.sh, check.sh), never secrets |

Ground truth for blind replays is stored outside the agent's reach and is not kept here.
