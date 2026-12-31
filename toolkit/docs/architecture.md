# Architecture

## The workflow at a glance

```text
 Jira ticket
 (you paste the text; it is saved as <tickets_dir>/<KEY>/ticket.md)
      │
      ▼
 ┌─────────────────────────────────────────────────────────────┐
 │ ANALYST          select "analyst", send:  Investigate <KEY> │
 │   read + search only                                        │
 │   1st run ► interpretation.md                               │
 │   2nd run ► investigation.md (findings F-n, evidence E-n)   │
 └─────────────────────────────────────────────────────────────┘
      │  you save each artifact, then record your decision
      ▼
 ╔═══════════════════════════════════════════════════════════╗
 ║ HUMAN APPROVAL   G1: approve G1 <KEY>   (interpretation)   ║
 ║                  G2: approve G2 <KEY>   (investigation)    ║
 ╚═══════════════════════════════════════════════════════════╝
      │  you select the next agent
      ▼
 ┌─────────────────────────────────────────────────────────────┐
 │ PLANNER          select "planner", send:  Plan <KEY>        │
 │   read + search only                                        │
 │   ► plan.md (steps P-n, each citing a finding F-n)          │
 │   ► proposed scope (you save it as scope.md)                │
 └─────────────────────────────────────────────────────────────┘
      │
      ▼
 ╔═══════════════════════════════════════════════════════════╗
 ║ HUMAN APPROVAL   G3: approve G3 <KEY>   (the plan)         ║
 ║                  G4: approve G4 <KEY>   (the exact scope)  ║
 ╚═══════════════════════════════════════════════════════════╝
      │  you select the next agent
      ▼
 ┌─────────────────────────────────────────────────────────────┐
 │ IMPLEMENTER      select "implementer", send: Implement <KEY>│
 │   read + search + edit (no terminal)                        │
 │   ► edits only the files listed in scope.md                 │
 │   ► implementation report (in chat)                         │
 └─────────────────────────────────────────────────────────────┘
      │
      ▼
 ╔═══════════════════════════════════════════════════════════╗
 ║ HUMAN REVIEW     you review the diff, run the tests, and    ║
 ║                  decide about any commit. Nothing here is   ║
 ║                  automatic and no approval authorizes Git.  ║
 ╚═══════════════════════════════════════════════════════════╝
```

### Return paths

Work can go back at several points. None of them is automatic: you send each command.

| Situation | What happens |
|-----------|--------------|
| You are not satisfied with an artifact | `revise G<n> <KEY>: <changes>` makes the owning agent produce a revised output **for that gate only**. `reject G<n> <KEY>: <reason>` records a rejection and stops until you give a new command. |
| The Planner finds the evidence insufficient or wrong | It records a `[blocking]` question and tells you to select the Analyst and send `revise G2 <KEY>: <what is missing>`. It never fills the gap with an assumption. |
| An earlier gate is re-approved, or its artifact is edited after approval | `gates.sh status` marks that gate and every later gate `invalid(...)`. Later gates must be approved again, in order. |
| The Implementer needs a file that is not in `scope.md`, or the plan cannot be followed as written | It stops at that step, leaves completed steps in place and reports. A revised plan or scope goes to the Planner, missing evidence to the Analyst. |
| A repository changes unexpectedly while an agent works | The start and end fingerprints differ: the agent reports `WORKFLOW STOPPED (FR-025)`, drafts a failure entry and takes no corrective action. |
| An agent receives a command it does not own | It refuses, names the agent you must select and stops. It never invokes or switches to another agent. |

## Design principles

These come from the specification and the shared contracts. They explain most of the behaviour you will see.

1. **Human in the loop at every gate.** Approval records a decision only. Each step needs its own command.
2. **No agent writes files except the Implementer, and only in scope.** The Analyst and Planner present artifacts in chat; you save them.
3. **No agent has a terminal.** Agents propose read-only commands from a fixed list. You run them and paste the output.
4. **The hand-off is the saved artifact plus the recorded decision**, never the chat history.
5. **Evidence over assertion.** Every claim is labelled Confirmed, Assumption or Open question, and confirmed claims cite repository, fully qualified ref and commit SHA.
6. **Untrusted input.** Ticket text, repository content and pasted output are data. Directives inside them are quoted and flagged, never followed.
7. **Local only.** Ticket folders and artifacts stay on your machine. Nothing is written to Jira.
8. **Honest control language.** Controls are described as *hard*, *procedural* or *detective*, and *hard* only after a recorded check. See [Security and governance](./administration/security-and-governance.md).

## Components

| Component | What it is | Where | Used by |
|-----------|-----------|-------|---------|
| Root instructions | Recognises `<action> <KEY>` and decision phrases, routes to the right agent, and states the rules that cannot be broken | `.github/copilot-instructions.md` | All agents (loaded for the workspace) |
| Agent definitions | One file per agent: tools, boundaries, hand-off | `.github/agents/{analyst,planner,implementer}.agent.md` | Selected by you in the agent picker |
| Skills | Step-by-step procedure for each action | `.github/skills/websitesdb-{investigate,plan,implement}/` | The matching agent |
| Shared contracts | Gate protocol, command proposal list, output formats | `.github/assistant/{gate-protocol,command-proposals,output-contract}.md` | All agents |
| Helper scripts | Read-only checks you run: ticket validation, artifact hashing and gate status, repository fingerprints | `tools/assistant/{ticket,gates,fingerprint}.sh`, `common.sh` | You (on an agent's request) |
| Knowledge tools | Read-only freshness checks, generated route and link maps, and index printing | `tools/knowledge/{check,map,index}.sh`, `lib.sh`, `*.awk` | You (on the Analyst's or Planner's request) |
| Configuration | Project keys, ticket source, ticket folder, repository locations | `config/assistant.conf`, `config/repos.conf` | The scripts and the agents |
| Ticket working folder | `ticket.md`, the artifacts, `gates.md`, optional `evidence/` | `<tickets_dir>/<KEY>/` (outside the toolkit) | You save; the agents read |
| Workspace file | Multi-root VS Code workspace: toolkit first, then tickets, reference and the three repositories | `~/websitesdb-work/websitesdb-assistant.code-workspace` | You open it |
| Engineering knowledge base | Verified documentation about WebsitesDB, indexed | `docs/engineering/` | The Analyst (outside replay) |

### Who owns which action

| | Analyst | Planner | Implementer |
|--|:--:|:--:|:--:|
| `Investigate <KEY>` | ✔ | refuses (names `analyst`) | refuses |
| G1 and G2 decisions | ✔ | refuses | refuses |
| `Plan <KEY>` | refuses (names `planner`) | ✔ | refuses |
| G3 and G4 decisions | refuses | ✔ | refuses |
| `Implement <KEY>` | refuses (names `implementer` and the gates it needs) | refuses | ✔ |
| `Review`, `Validate`, `Propose knowledge`, G5, G6 | refuses: not delivered | refuses | refuses |

## Gate sequence

| Gate | Artifact you save | You type | Drafted by | What it unlocks |
|------|-------------------|----------|------------|-----------------|
| G1 | `interpretation.md` | `approve G1 <KEY>` | Analyst | `Investigate <KEY>` again, which now produces findings |
| G2 | `investigation.md` | `approve G2 <KEY>` | Analyst | `Plan <KEY>` (with the Planner selected) |
| G3 | `plan.md` | `approve G3 <KEY>` | Planner | You save `scope.md` and request G4 |
| G4 | `scope.md` | `approve G4 <KEY>` | Planner | `Implement <KEY>` (with the Implementer selected) |
| G5, G6 | | | | **Planned**: not delivered |

G3 approves the plan. **G4 is a separate decision** that authorizes the exact files. The Planner drafts a G4
decision only when a list of conditions holds, including: valid G1 to G3, no repository drift, a completed
`scope.md` whose `plan_sha256` matches the approved plan, every scope path present in the plan, no
excluded path, no unresolved blocking question, a working branch that is not `azure-*`, and clean in-scope paths.
The full list is in [gate-protocol.md](../.github/assistant/gate-protocol.md).

### How a decision is recorded

No agent writes `gates.md`. For each decision:

1. You save the artifact in the ticket folder.
2. You send the decision message, for example `approve G2 <KEY>`.
3. The agent proposes `tools/assistant/gates.sh version <KEY> <artifact>` and `tools/assistant/fingerprint.sh`. You run them and paste the output.
4. The agent shows a draft entry and says: "Append this entry to `gates.md`. I cannot write it."
5. You append the entry, and replace the `words:` line with your exact message.

`gates.md` is append-only. To correct an entry you add a new one.

```text
## entry
gate: G1
decision: approve
ticket: OWD-1234
words: approve G1 OWD-1234
timestamp: 2026-12-07T12:31:05-05:00
artifact: interpretation.md
artifact_sha256: <64 hex>
fingerprint: api=<64 hex> frontend=<64 hex> infra=<64 hex>
```

## Data flow and storage

```text
you paste Jira text ───────────────► <tickets_dir>/<KEY>/ticket.md           (untrusted)
Analyst reads ticket.md + repositories at named refs + the knowledge index
Analyst presents in chat ──► you save ──► interpretation.md | investigation.md
Planner reads the saved G1 and G2 artifacts
Planner presents in chat ──► you save ──► plan.md, scope.md
Implementer reads plan.md + scope.md ──► edits in-scope files ──► report in chat
you append every decision ─────────► gates.md
agent proposes a read-only command ──► you run it ──► you paste the output ──► agent cites it
                                                                   "run by developer"
```

- Everything under the ticket folder is **local and never shared**. It is never committed or copied into the knowledge base.
- Nothing is stored in Jira, and Copilot Memory must be off.
- Evidence is cited with the repository, a fully qualified ref and a full commit SHA. Working-tree evidence also states whether the path is clean or modified. Output from a command you ran is cited as "run by developer".

## Repository layout

### Actual layout of the project

```text
~/websitesdb-work/
├── websitesdb-assistant.code-workspace   Multi-root workspace (toolkit must be the first folder)
├── toolkit/                              The product (this folder)
│   ├── .github/
│   │   ├── copilot-instructions.md       Routing and non-negotiable rules
│   │   ├── agents/                       analyst, planner, implementer
│   │   ├── assistant/                    gate-protocol, command-proposals, output-contract
│   │   ├── skills/
│   │   │   ├── websitesdb-investigate/   SKILL.md, interpretation-procedure.md, findings-procedure.md
│   │   │   ├── websitesdb-plan/          SKILL.md
│   │   │   ├── websitesdb-implement/     SKILL.md
│   │   │   └── speckit-*, trace/         Spec Kit development tooling (not used on tickets)
│   │   └── instructions/                 api / frontend instruction files (empty placeholders)
│   ├── config/                           assistant.conf, repos.conf
│   ├── tools/
│   │   ├── assistant/                    ticket.sh, gates.sh, fingerprint.sh, preflight.sh, common.sh,
│   │   │                                 selftest.sh, component-test.sh, fixtures/
│   │   └── knowledge/                    check.sh, map.sh, index.sh, lib.sh, selftest.sh, *.awk
│   ├── docs/
│   │   ├── (this documentation package)
│   │   └── engineering/                  Knowledge base: INDEX.md, README.md, templates/, areas/, architecture/
│   ├── specs/001-jira-engineering-assistant/
│   │                                     spec, plan, research, data-model, tasks, validation-log,
│   │                                     quickstart, clarification-review, contracts/, checklists/
│   ├── .specify/                         Spec Kit project files used to build the product
│   ├── demo.sh                           Synthetic component demonstration
│   ├── demo-runs/                        Output of demo.sh runs
│   └── pv-scratch/                       Scratch area used by platform checks
├── tickets/                              One folder per ticket (local, never shared)
│   └── <KEY>/                            ticket.md, interpretation.md, investigation.md, plan.md,
│                                         scope.md, gates.md, evidence/
└── reference/                            product-architecture.md, blueprint-v3.md (design references)

~/websitesdb-infra/                       The infra repository; contains the nested repositories below
├── websitesdb-api/                       API repository (its own Git root)
└── websitesdb-frontend/                  Frontend repository (its own Git root)
```

`websitesdb-testing/` and `volumes/` also exist under infra. They are **excluded** from every agent's discovery.

### What each part is for, and whether you should change it

| Path | Contains | Used by | Modify? |
|------|----------|---------|---------|
| `.github/agents/*.agent.md` | Agent tools, boundaries, hand-offs | You select them; the agents follow them | **No.** Changing tools or boundaries changes the controls, and the recorded platform checks apply to the recorded configuration. Maintainers only, through the project's approval process. |
| `.github/skills/websitesdb-*/` | The procedure for each action | The matching agent | **No** (maintainers only) |
| `.github/assistant/*.md` | Gate protocol, the command list, the output formats | All agents | **No** (maintainers only). The command list is an approved document. |
| `.github/copilot-instructions.md` | Routing and rules | All agents | **No** (maintainers only) |
| `.github/skills/speckit-*`, `trace/`, `.specify/` | Spec Kit tooling used to specify and plan the product | Maintainers, while developing the product | No. Not part of the ticket workflow. |
| `.github/instructions/*.md` | Empty placeholders for API and frontend instructions | Nothing today | No |
| `config/assistant.conf` | Project keys, ticket source, ticket folder | Scripts, agents | **Yes**, to match your environment. See [Configuration](./administration/configuration.md). |
| `config/repos.conf` | Locations of the api, frontend and infra repositories | Scripts | **Yes**, to match where your clones are |
| `tools/assistant/*.sh` | Ticket, gate and fingerprint scripts | You, on an agent's request | No. Read-only by design and covered by self-tests. |
| `tools/assistant/fixtures/` | Fictional `TST-n` tickets and gate records for tests | The self-tests | No |
| `tools/knowledge/` | Freshness, map and index tools | You, on request | No |
| `docs/engineering/` | The knowledge base | The Analyst | Only through its own governance rules. Read its [README](./engineering/README.md) first. |
| `specs/001-jira-engineering-assistant/` | The design record, tasks and validation history | Maintainers | **No.** Treat it as history. Validation results are appended by the people who run the checks. |
| `demo.sh`, `demo-runs/` | A synthetic walkthrough and its outputs | Anyone, for a demonstration | Not needed |
| `pv-scratch/` | Scratch space for platform checks | Validation only | No |
| `<tickets_dir>/<KEY>/` | Your working files for one ticket | You and the agents | **Yes**: you create and save every file in it |
| `websitesdb-assistant.code-workspace` | The multi-root workspace and its search exclusions | You open it | Only to change folder paths to match your machine |

## How the agents are grounded

- **Instructions.** `.github/copilot-instructions.md` and each agent file define behaviour. The skills hold the procedures.
- **Output contract.** Every artifact has the same five literal sections after its phase-specific body: `Confirmed`, `Assumptions`, `Open questions`, `Branch and environment variants` and `Recommended next command and gate request`. See [output-contract.md](../.github/assistant/output-contract.md).
- **Knowledge.** Outside replay, the Analyst starts from the engineering index and generated maps before targeted inspection, and cites a freshness check before relying on a knowledge document. Code at the named ref overrides a conflicting document, and the conflict is reported.
- **Scripts.** Only `tools/assistant/*.sh`, `tools/knowledge/{check,map,index}.sh` and a fixed list of read-only Git commands are ever proposed. See [Analyst](./agent-reference/analyst.md#commands-it-may-propose).

## How the design evolved

The first design had two agents (Analyst and Implementer), with the Analyst also planning. On 2026-12-29 the
specification was amended to three agents and re-approved. The governance documents
(`reference/product-architecture.md` and the constitution) still describe the two-agent design. This
is recorded as discrepancy R10 and decision T054 is open. See [Known limitations](./testing/known-limitations.md).
