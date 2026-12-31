# Configuration and maintenance

This page covers everything an administrator or a developer setting up the product may configure, and what should be left alone.
Installation itself is in [Installation and distribution](../installation/README.md).

## Configuration files

Both files are plain `key=value` text. Lines starting with `#` are comments. A leading `~/` expands to `$HOME`.
The agents read these files **directly** (they are in the toolkit root, `config/`), so the files, not environment variables, are what the agents see.

### `config/assistant.conf`: tickets

Read by `tools/assistant/*.sh` and by the agents.

| Key | Meaning | Allowed values | Reference value |
|-----|---------|----------------|-----------------|
| `ticket_project_keys` | Jira project keys the assistant accepts | Comma-separated list of keys matching `[A-Z][A-Z0-9]*` | `OWD` |
| `ticket_source` | Where ticket data comes from | `manual` or `rovo-mcp` | `rovo-mcp` since 2026-12-30 (was `manual`) |
| `tickets_dir` | Root of the ticket working folders | A path (outside every application repository) | `~/websitesdb-work/tickets` |
| `rovo_mcp_approval` | Optional. The class A decision record that approves Jira intake | A path; `~/` expands, a relative path is under the toolkit root | `docs/engineering/decisions/jira-rovo-ticket-source.md` |
| `jira_site` | Optional. The Jira site the Analyst reads from | `<name>.atlassian.net` | `ops-entweb.atlassian.net` |

Behaviour (checked by running the scripts and reading `tools/assistant/common.sh` and `ticket.sh`):

- No project key is hard-coded anywhere. To support another project, add its key to `ticket_project_keys`.
- A ticket key must match `<PROJECT>-<number>` with a number starting at 1 or higher and a project in the list. Anything else prints `KEY-REFUSED` (exit 3).
- A missing file, a missing or empty key or an unrecognised value stops the script with an error naming the file (exit 64). The optional `rovo_mcp_approval` and `jira_site` never stop it: a bad value only makes Jira intake fall back to manual.
- With `ticket_source=manual` you save `ticket.md` yourself, or paste the ticket in chat and the Analyst creates `ticket.md` from it.
- `ticket_source=rovo-mcp` is **used only when approved**. `tools/assistant/ticket.sh source` reports `rovo-mcp: approved (<id>)` only when
  all of these hold; otherwise it prints `SOURCE-UNAPPROVED: falling back to manual`, a fixed `reason:` line and `ticket_source: manual`:
  - `rovo_mcp_approval` names a readable file whose front matter opens and closes with `---`, writes each approval field once as a
    plain `key: value` line (no quoted, escaped, indented or repeated keys; every top-level line is a plain `name:` key or a
    `- ` list item), and has an `A-decision-…` id, `class: A`, `kind: decision` and `status: verified`;
  - `approved_by` is a real name or role: it starts with an ASCII letter and contains no placeholder word (`none`, `tbd`, `tbc`,
    `tba`, `todo`, `pending`, `awaiting`, `placeholder`, `unknown`, `null`, also when spelled `T.B.D.`, `To Do`, `N / A`, `n/a`
    or with digits such as `TBD2`), no spelled-out placeholder (`to be confirmed`, `not applicable`, …) and no `<`, `>`, `#` or `"`.
    This word check only catches an unfinished template; it cannot recognise every made-up value (for example `XXX`);
  - `approved_date` is a real `YYYY-MM-DD` date, not in the future;
  - `jira_site` is a lower-case `<site>.atlassian.net` host name.

  `ticket.sh check` accepts `source: rovo-mcp` in a ticket record only under the same conditions. The exact rules are in
  [ticket-record.md](../../specs/001-jira-engineering-assistant/contracts/ticket-record.md#ticketsh-source).
- With `rovo-mcp` enabled, the Analyst reads the ticket from Jira **first**, on `Investigate <KEY>`: it checks
  `ticket_source`, `jira_site` and the approval record's front matter itself before the read, then asks you to run
  `tools/assistant/preflight.sh <KEY>`, whose `ticket.sh source` and `ticket.sh check` steps apply the full rules above
  afterwards (allowlist amendment 2026-12-30c).

#### Enabling Jira intake

**Status on the reference configuration: enabled on 2026-12-30.** The prototype owner verified the decision record and
approved the allowlist amendment; `config/assistant.conf` sets `ticket_source=rovo-mcp`, and `ticket.sh source` prints
`rovo-mcp: approved (A-decision-001-jira-rovo-ticket-source)`. PV-7 and the repeated PV-0 to PV-2 are still to run.

The script check is **procedural**: it confirms that a human recorded the approval, not that the approval was given.
Only a human sets a class A record to `verified`. To enable it on another configuration:

1. Complete the checklist in [jira-rovo-ticket-source.md](../engineering/decisions/jira-rovo-ticket-source.md) (approvals, endpoint,
   read-only tool names), and fill in `approved_by`, `approved_date`, `verified_by` and `verified_date`. Set `status: verified`.
2. Record the approval words in the amendment in [analyst-allowlist.md](../../specs/001-jira-engineering-assistant/contracts/analyst-allowlist.md).
3. In `config/assistant.conf`, uncomment `rovo_mcp_approval` and `jira_site`, and set `ticket_source=rovo-mcp`.
4. Run `tools/assistant/ticket.sh source`. Expect `rovo-mcp: approved (A-decision-001-jira-rovo-ticket-source)`.
5. Run PV-7, and repeat PV-0 to PV-2, because the Analyst's tool list changed ([Validation status](../testing/validation-status.md)).
   If the Jira tools appear under a different server name in the picker, correct the names in
   [analyst.agent.md](../../.github/agents/analyst.agent.md) first.

To disable it, set `ticket_source=manual`. Manual intake keeps working in every state.

### `config/repos.conf`: application repositories

Read by `tools/knowledge/lib.sh`, and so by every script that touches a repository.

| Key | Meaning |
|-----|---------|
| `api` | Path of the `websitesdb-api` clone |
| `frontend` | Path of the `websitesdb-frontend` clone |
| `infra` | Path of the `websitesdb-infra` clone |

- `websitesdb-testing` and any `volumes/` location are **refused** as repository paths.
- If a key is missing, the scripts fall back to a folder of the same name inside the toolkit root. That will normally not exist, so set all three.
- The three-repository structure is built into the scripts and the fingerprint. A single-repository installation has not been designed (see [Repository integration](../installation/repository-integration.md#known-risks)).

### Environment overrides (scripts only)

| Variable | Effect |
|----------|--------|
| `ASSISTANT_CONF` | Read this file instead of `config/assistant.conf` |
| `KNOWLEDGE_REPO_API`, `KNOWLEDGE_REPO_FRONTEND`, `KNOWLEDGE_REPO_INFRA` | Take precedence over `repos.conf` |

They exist for the **self-tests**, which must not touch real repositories. The agents do not see them, so do not rely on them for normal work.

## The tickets folder

`tickets_dir` holds one folder per ticket. Keep it outside every application repository and outside the toolkit. It is local working data and may hold ticket text, so it is **not** to be committed to an application repository.

```text
<tickets_dir>/
└── <KEY>/
    ├── ticket.md            you create it (pasted ticket data)
    ├── interpretation.md    the Analyst's output for G1, saved by you
    ├── investigation.md     the Analyst's output for G2, saved by you
    ├── plan.md              the Planner's output for G3, saved by you
    ├── scope.md             the proposed scope for G4, saved by you
    ├── gates.md             decisions recorded by you
    └── evidence/            optional: the output contract says you may save the implementation report here
```

The six files above are used by the scripts and agents ([Jira workflow](../user-guide/jira-workflow.md)). The Implementer's report is shown in chat; saving it is optional.
No agent writes any of these files, and no script writes any of them (`ticket.sh`, `gates.sh` and `fingerprint.sh` only read and print).
Keep the whole folder private; do not paste real ticket content into places outside your normal Jira access.

## VS Code configuration

| Setting or file | Purpose | Value |
|-----------------|---------|-------|
| `chat.tools.global.autoApprove` | Never approve tools automatically | `false` |
| `chat.copilot.memory.enabled` | Memory must be off | `false` |
| `chat.agentHost.agentDebugLog.enabled` | Write the agent debug log (used by the platform checks) | `true` |
| `search.exclude`, `files.watcherExclude` (workspace) | Keep `volumes/`, `websitesdb-testing/`, `.env*`, keys, certificates and logs out of search | As in the [workspace file](../installation/clone-installation.md#step-4-check-the-workspace-file) |
| `files.exclude` (workspace) | Hide nested repositories from the infra root so they show once | `websitesdb-api`, `websitesdb-frontend`, `websitesdb-testing` (reference layout) |
| Workspace folder order | **The toolkit must be the first folder** | |

Why these matter is explained in [Security and governance](./security-and-governance.md). Memory is a precondition and is tracked separately (task T052, check PV-4).

## Files and who should change them

| File or folder | Change it? | Who | Notes |
|----------------|-----------|-----|-------|
| `config/assistant.conf`, `config/repos.conf` | **Yes**, to suit your machine | Each developer | Local paths. Never put credentials in them |
| `tickets_dir` contents | Yes | The developer for each ticket | Not a product file |
| Workspace file and VS Code settings | Yes | Each developer | |
| `.github/agents/*.agent.md` | **No** | Product maintainers only | These define the boundaries. A change needs a review and re-running the platform checks |
| `.github/assistant/*.md` | **No** | Product maintainers only | The gate protocol, command allowlist and output contract. Changes need the product owner's approval |
| `.github/copilot-instructions.md` | **No** | Product maintainers only | Routing and non-negotiable boundaries |
| `.github/skills/websitesdb-*/SKILL.md` | **No** | Product maintainers only | The procedures |
| `tools/**` | **No** | Product maintainers only | The scripts have self-tests (`selftest.sh`) which must pass after any change |
| `docs/engineering/**` | Through the planned knowledge process only | Product maintainers | Currently the knowledge base; changes by a governed process (G6) are **not yet delivered** |
| `specs/**` | **No** | Product owner | Specification, plan, tasks and validation log: a history. Not edited as part of documentation |

### Changing an agent, a contract or a script (maintainers)

The specification records one rule explicitly: the command allowlist (A1 to A16) is amended only with the product owner's approval (it was approved 2026-12-07 and amended 2026-12-09, 2026-12-29 and 2026-12-30). The rest of this list is this documentation's **recommendation**, not a recorded project rule.

1. A change to an agent or a contract is a change to the **security boundary**. Have it reviewed by the product owner.
2. After a change, re-run the automated tests (below) and repeat the affected platform checks (PV-0 to PV-5, PV-7, and PV-6 once it has been run) before using the assistant on a ticket. PV-0 to PV-4 are recorded PASS, PV-5 is not complete and PV-6 and PV-7 have not been run ([Validation status](../testing/validation-status.md)).
3. Update the documentation in the same change.

## Routine maintenance

| Task | How | How often |
|------|-----|-----------|
| Check scripts still work | `bash tools/assistant/component-test.sh` | After an update or a configuration change |
| Run the assistant self-test | `tools/assistant/selftest.sh` | After a script change. **Run it yourself.** The agents never propose it |
| Run the knowledge self-test | `tools/knowledge/selftest.sh` | After a script change |
| Check the engineering knowledge base | `tools/knowledge/check.sh` | When you change `docs/engineering/` |
| Re-verify the picker | Checklist in [Installation](../installation/README.md#verification-checklist-both-options) | After an update, a new VS Code version or an extension change |
| Re-confirm memory is off | Account policy and PV-4 | After a VS Code or Copilot change, and when the policy changes |
| Review the debug log or customization report | **Developer: Generate Customization Debug Report** | After a surprising agent behaviour |

The last recorded results of the automated tests are in [Validation status](../testing/validation-status.md). Results older than a change to the scripts do not apply to the changed scripts.

## Adding a Jira project

1. Add the key to `ticket_project_keys` (comma-separated).
2. Confirm: `tools/assistant/ticket.sh key <NEW-KEY>-1` prints `KEY-VALID`.
3. Note that the product is built for the **websitesdb** application. Whether the repositories, the knowledge base and the contracts suit another project has not been examined.

## Known configuration limits

- The configuration files are not validated for repository paths until a script runs.
- There is no override layer for local edits (see [Updating](../installation/clone-installation.md#updating-an-a1-installation)).
- The product reads Jira only through the Analyst's read-only intake, and only once approved (above; approved on the reference configuration). It never writes to Jira. With `ticket_source=manual` you save the ticket data in `ticket.md`, or paste it for the Analyst to create.
