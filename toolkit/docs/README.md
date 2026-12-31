# Jira Engineering Assistant: Documentation

The Jira Engineering Assistant is a three-agent workflow for working on Jira tickets in the
WebsitesDB application through **GitHub Copilot Chat in VS Code**. An **Analyst** investigates
a ticket, a **Planner** turns approved findings into a plan, and an **Implementer** makes the
approved changes. A human approves every stage, and each step needs its own command.

> **Project status: prototype, not yet approved for wider team adoption.**
> The three agents are configured and their helper scripts pass their automated tests.
> Only part of the platform validation has been recorded, no agent has yet completed a
> ticket workflow, and the central GitHub repository exists but its initial project push is still pending.
> See [Validation status](./testing/validation-status.md) before relying on any control.

## How to read the status labels

Every page uses the same four labels, so you can tell what exists from what is planned.

| Label | Meaning |
|-------|---------|
| **Implemented** | The file, script or configuration exists in this toolkit today. It does not mean the behaviour has been exercised by an agent. |
| **Verified** | A recorded PASS exists in [validation-log.md](../specs/001-jira-engineering-assistant/validation-log.md) for that specific claim. |
| **Not validated** | Implemented or described, but no recorded runtime evidence exists. Treat it as unproven. |
| **Planned** | Not built. Listed in the [roadmap](./roadmap.md). |

## Start here

| If you want to... | Read |
|-------------------|------|
| Understand what the assistant is and why it exists | [Product overview](./product-overview.md) |
| See how the pieces fit together | [Architecture](./architecture.md) |
| Run your first ticket | [Getting started](./user-guide/getting-started.md), then [Jira ticket workflow](./user-guide/jira-workflow.md) |
| Fix a problem | [Troubleshooting](./user-guide/troubleshooting.md) |
| Know exactly what each agent may and may not do | [Analyst](./agent-reference/analyst.md), [Planner](./agent-reference/planner.md), [Implementer](./agent-reference/implementer.md) |
| Make the agents available in VS Code | [Installation options](./installation/README.md) |
| Understand permissions and approvals | [Security and governance](./administration/security-and-governance.md) |
| Configure or maintain the toolkit | [Configuration and maintenance](./administration/configuration.md) |
| Find out what is tested and what is not | [Validation status](./testing/validation-status.md) and [Known limitations](./testing/known-limitations.md) |
| See what is planned | [Roadmap](./roadmap.md) |

## Suggested reading order for a new developer

1. [Product overview](./product-overview.md): what it does and what it does not do.
2. [Architecture](./architecture.md): the three agents, the gates and the files.
3. [Security and governance](./administration/security-and-governance.md): which controls are hard, procedural or still unverified.
4. [Getting started](./user-guide/getting-started.md): prerequisites and a first check.
5. [Jira ticket workflow](./user-guide/jira-workflow.md): the ten-step walkthrough.

## Full contents

```text
docs/
├── README.md                          This page
├── product-overview.md                What, why, who, scope
├── architecture.md                    Diagram, components, gates, repository layout
├── roadmap.md                         Planned work and distribution plan
├── agent-reference/
│   ├── analyst.md                     Investigate (G1, G2)
│   ├── planner.md                     Plan (G3) and the G4 scope draft
│   └── implementer.md                 Implement (needs G1 to G4)
├── user-guide/
│   ├── getting-started.md             Prerequisites, first-run checks
│   ├── jira-workflow.md               End-to-end walkthrough for one ticket
│   └── troubleshooting.md             Symptoms, causes, fixes
├── installation/
│   ├── README.md                      Option A and Option B compared
│   ├── clone-installation.md          Option A: clone the central repository
│   └── repository-integration.md      Option B: add the files to an application repository
├── administration/
│   ├── configuration.md               Config files, workspace, settings, maintenance
│   └── security-and-governance.md     Permissions, gates, boundaries, controls
├── testing/
│   ├── validation-status.md           Task and platform-check status
│   └── known-limitations.md           Limits, gaps and open decisions
└── engineering/                       Existing knowledge base (not part of this package)
```

## Where this documentation sits among the project's other documents

This package describes the product for people who use it. It does not replace the design record.

| Document | Location | Use it for |
|----------|----------|------------|
| Agent definitions, skills, contracts | `.github/agents/`, `.github/skills/`, `.github/assistant/` | The authoritative behaviour of each agent |
| Specification, plan, contracts | `specs/001-jira-engineering-assistant/` | Design intent, requirements, decisions |
| Tasks and validation log | `specs/001-jira-engineering-assistant/tasks.md`, `validation-log.md` | The authoritative status of every task and check |
| Quickstart and validation guide | `specs/001-jira-engineering-assistant/quickstart.md` | The procedures used to validate the product |
| Engineering knowledge base | [docs/engineering/](./engineering/README.md) | Verified knowledge about the WebsitesDB application, used by the Analyst |

**If this documentation disagrees with the agent definitions, the shared contracts in
`.github/assistant/`, `tasks.md` or `validation-log.md`, those files are correct and this
documentation needs fixing.** Please report the difference.

## Conventions used in these pages

- `<KEY>` is a Jira ticket key such as `OWD-1234`. Keys in examples are illustrative.
  The project keys the toolkit accepts come from `config/assistant.conf`.
- `<TOOLKIT>` is the toolkit folder, the folder that contains `.github/`, `config/` and `tools/`.
- Commands that start with `tools/` are run **by you**, in a bash terminal, from `<TOOLKIT>`.
  The agents have no terminal. They only propose commands, and you paste the output back.
- `https://github.com/Tanmaysavaj/websitesdb-assistant.git` is the canonical URL of the central repository. The GitHub
  repository exists, but the initial project push is still pending.
