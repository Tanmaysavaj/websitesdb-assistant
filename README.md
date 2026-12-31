# WebsitesDB Jira Engineering Assistant

A three-agent engineering assistant for investigating, planning and implementing Jira-driven changes in the WebsitesDB application.

The assistant runs inside **GitHub Copilot Chat in VS Code**. It is designed around evidence-backed investigation, explicit human approvals and controlled implementation scope.

## Agents

| Agent | Responsibility |
|---|---|
| **Analyst** | Investigates Jira tickets and the existing application. Produces evidence-backed findings. |
| **Planner** | Converts approved findings into an implementation plan and proposed scope. |
| **Implementer** | Implements the approved scope and reports changes for human review. |

Each agent has a defined responsibility. Developers remain responsible for approvals, commands, testing, reviewing changes and commits.

## Project status

**Status: Prototype — not yet approved for team adoption.**

The three-agent implementation and supporting documentation are present. However, platform validation and controlled implementation rehearsals remain outstanding.

Review the [validation status](./toolkit/docs/testing/validation-status.md) and [known limitations](./toolkit/docs/testing/known-limitations.md) before using the assistant.

## Repository structure

```text
websitesdb-assistant/
├── .github/                       # Shared repository instructions
├── reference/                     # Reference architecture material
├── tickets/                       # Local ticket workspace (ticket data excluded)
├── toolkit/
│   ├── .github/
│   │   ├── agents/                # Analyst, Planner, Implementer
│   │   ├── skills/                # Agent skills
│   │   └── assistant/             # Shared agent contracts
│   ├── .specify/                  # Spec Kit configuration and templates
│   ├── docs/                      # Product and developer documentation
│   ├── specs/                     # Product specification and validation
│   └── tools/                     # Assistant and knowledge tooling
├── .gitignore
├── README.md
└── websitesdb-assistant.code-workspace
```

## Getting started

1. Clone this repository.
2. Install the prerequisites described in the [installation guide](./toolkit/docs/installation/README.md).
3. Review the [security and governance requirements](./toolkit/docs/administration/security-and-governance.md).
4. Configure your local environment using the installation instructions.
5. Open `websitesdb-assistant.code-workspace` in VS Code.
6. Read the [getting started guide](./toolkit/docs/user-guide/getting-started.md).

Application repositories are maintained separately and are not included in this repository.

## Documentation

Start with the [toolkit documentation home](./toolkit/docs/README.md).

| Topic | Documentation |
|---|---|
| Product overview | [Product overview](./toolkit/docs/product-overview.md) |
| Architecture | [System architecture](./toolkit/docs/architecture.md) |
| Agent responsibilities | [Agent reference](./toolkit/docs/agent-reference/) |
| Installation | [Installation guide](./toolkit/docs/installation/README.md) |
| Developer workflow | [Jira workflow](./toolkit/docs/user-guide/jira-workflow.md) |
| Security | [Security and governance](./toolkit/docs/administration/security-and-governance.md) |
| Validation | [Validation status](./toolkit/docs/testing/validation-status.md) |

## Important boundaries

- Human approval is required at the defined workflow gates.
- Agents do not commit or push changes.
- Developers review implementation diffs and run tests.
- Ticket data and personal configuration are local and must not be committed.
- Application repositories remain separate from this assistant repository.

## Contributions and changes

Keep agent definitions, skills, workflow contracts, specifications and supporting documentation consistent when changing the assistant.

Consult the existing specifications and validation records before changing workflow behaviour.
