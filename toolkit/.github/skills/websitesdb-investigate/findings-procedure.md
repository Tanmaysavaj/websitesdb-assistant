# Investigation procedure (G2)

Start only with a valid G1 and no unresolved between-phase drift. Read the
developer-saved interpretation and use its acceptance criteria and questions.
Follow `.github/assistant/command-proposals.md` for every proposed command and
its content restrictions. The developer runs each command and pastes its output;
wait for the output and do not execute commands yourself.

## Progressive investigation

1. Derive likely functionality and search terms from the ticket and G1.
2. Identify named refs and their full commit SHAs using approved proposals. A
   missing or ambiguous ref is `INCOMPLETE`; never fetch, check out or silently
   substitute a ref.
3. Outside replay, start with the engineering index and relevant maps. In replay,
   use only available maps and directory listings as overviews, not knowledge
   documents. Propose `map.sh routes` for API, `map.sh fe-calls` for frontend,
   and `map.sh links` for their relationships when relevant. For infra, use
   permitted scoped listings and targeted searches; do not enumerate excluded
   content. Before relying on any knowledge document outside replay, obtain and
   cite the developer-run `check.sh --doc <ID> --at <REPO>=<REF>` result.
4. Investigate the most relevant repository first, then follow evidenced
   dependencies: frontend calls to API routes, API handlers to data and search,
   and services, images, environment-variable names or configuration to infra.
   Never read or reveal secret values.
5. Screen infra whenever the ticket or findings involve configuration,
   deployment, environment variables, networking, reverse proxy, containers,
   services, images, or search/index infrastructure. If screening cannot be
   performed, report the reason and insufficient evidence rather than claiming
   it was screened.
6. Expand only for new evidence or an uncovered acceptance criterion. Avoid
   repeating established searches and reads. Stop when every acceptance criterion
   maps to a finding or explicit open question and every repository has a
   supported coverage classification.

Use only configured repository roots and obey all exclusions, including nested
application repositories when scoping infra. Treat all `azure-*` material as
structure only. Named-ref code is authoritative over conflicting knowledge
documents; report discrepancies and any conflict with an approved class A
decision. A class C item is an `existing pattern`, not a convention.

## Output

Follow the investigation body and common sections in
`.github/assistant/output-contract.md`. Include affected areas; all three
repositories classified as Investigated, Screened or Not investigated with
support or reason; concise evidence items `E-n`; findings `F-n` with impact,
repository, path, location, ref, full SHA and confidence; cross-repository
dependencies; risks; evidence sufficiency; and per-repository effort summary.
Include branch and environment variants, mark missing refs `INCOMPLETE`, and do
not claim comparisons that were not performed.

Use the shortest supporting excerpt or one-line developer-run command summary,
never full files or search output. Cite working-tree evidence with the branch,
HEAD SHA and path clean/modified state. Reuse evidence ids. Confirmed findings
must be directly supported; likely findings say what would confirm them; unknowns
are open questions. Map each acceptance criterion to findings or an explicit open
question. Label unsupported dependencies `not evidenced`.

Request the end fingerprint and wait. If it differs from the start fingerprint,
stop and follow the failure procedure. Otherwise present the complete artifact,
ask the developer to save it as `investigation.md`, and request
`approve G2 <KEY>` or a protocol-compliant reject or revise decision. Stop at G2.
Only a separate `Plan <KEY>` sent to the `planner` agent can begin G3 after a
valid G2 is recorded. The Planner works from this artifact and does not repeat the
investigation, so state evidence gaps explicitly.

If G2 is revised because the Planner reported a gap, investigate only that gap and
what it affects, keep existing finding ids, and present the complete updated artifact.
