# Jira Engineering Assistant (toolkit)

A three-agent engineering assistant for developers who work on Jira tickets and the websitesdb application. It runs inside **GitHub Copilot Chat in VS Code**. It does not use a separate CLI application.

| Agent | Role |
|---|---|
| **Analyst** | Investigates a ticket and the existing application, and produces evidence-backed findings (G1, G2) |
| **Planner** | Turns approved findings into an implementation plan and a scope for approval (G3, G4) |
| **Implementer** | Makes the approved changes, only in the files listed in the approved scope, then reports for human review |

You approve each gate, run every command, review every diff and do your own testing. No agent commits, pushes or runs commands.

> **Status: prototype.** The agents are implemented, but no agent has completed a fixture or real-ticket workflow. Platform check PV-5 is not complete, PV-6 has not been run, and neither installation option has been validated. See the [validation status](./docs/testing/validation-status.md) before relying on it.

## Documentation

Start at the **[documentation home](./docs/README.md)**.

| I want to | Read |
|---|---|
| Understand what this is | [Product overview](./docs/product-overview.md) |
| Use it on a ticket | [Getting started](./docs/user-guide/getting-started.md) and [Jira workflow](./docs/user-guide/jira-workflow.md) |
| Install it | [Installation](./docs/installation/README.md) |
| Understand the safety model | [Security and governance](./docs/administration/security-and-governance.md) |
| See what is and is not tested | [Validation status](./docs/testing/validation-status.md) and [Known limitations](./docs/testing/known-limitations.md) |
| Fix a problem | [Troubleshooting](./docs/user-guide/troubleshooting.md) |

## What is in this folder

| Path | Contents |
|---|---|
| `.github/agents/` | The three agent definitions |
| `.github/skills/` | The skills the agents use |
| `.github/assistant/` | Shared gate protocol, command proposals and output contract |
| `.github/copilot-instructions.md` | Routing and boundaries for the whole workspace |
| `config/` | Project keys, ticket source and repository paths |
| `tools/` | Read-only helper scripts and their tests |
| `specs/` | The specification, plan, tasks and validation log |
| `docs/` | The product documentation, and `docs/engineering/`, the existing knowledge base |

The full description of each file is in the [architecture page](./docs/architecture.md).
