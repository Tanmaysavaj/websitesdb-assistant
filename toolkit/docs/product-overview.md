# Product overview

## What it is

The Jira Engineering Assistant is a set of three GitHub Copilot **custom agents**, with the skills,
shared rules and helper scripts they use, for working on Jira tickets in the WebsitesDB application.
You use it through **GitHub Copilot Chat in VS Code**: you pick an agent from the agent picker and
type a short command such as `Investigate OWD-1234`. There is no separate application to install
or run. The helper scripts are plain bash scripts that you run yourself in a terminal.

| Agent | Responsibility | Command it handles | Gates |
|-------|----------------|--------------------|-------|
| **Analyst** | Understands the ticket and investigates the existing application. Reports what is there, with evidence. | `Investigate <KEY>` | G1, G2 |
| **Planner** | Turns the approved findings into an ordered implementation plan and proposes the exact scope of changes. | `Plan <KEY>` | G3, drafts G4 |
| **Implementer** | Makes the approved changes, only in the files you authorized, and reports what changed. | `Implement <KEY>` | needs valid G1 to G4 |

A **gate** (G1 to G4) is a point where the workflow stops until you record an explicit decision.
Nothing moves forward on its own, and approving one stage never starts the next.

## Why it exists

Today a developer builds an understanding of a ticket by exploring three repositories
(`websitesdb-api`, `websitesdb-frontend` and `websitesdb-infra`) by hand. Nothing enforces a gated
workflow, and nothing records who approved what. The assistant is intended to:

- guide a ticket through **interpretation, investigation, planning and a tightly scoped implementation**;
- keep each stage's output as a **saved artifact** you can review, challenge and re-read later;
- **stop at every human approval gate** and never act outside the scope you approved;
- **record each approval** in a ticket-level record that scripts can check for tampering and drift.

(The design intent is in the [specification](../specs/001-jira-engineering-assistant/spec.md), section
*Developer Outcome*.)

## Problems it aims to solve

| Problem | How the product addresses it | Status |
|---------|------------------------------|--------|
| Understanding a ticket means manual exploration across three repositories | The Analyst investigates progressively and reports findings with a coverage statement for each repository. | **Implemented**; **Not validated** on a ticket |
| No enforced gating between understanding, planning and changing code | Four gates (G1 to G4), each tied to a saved artifact. Each agent refuses actions it does not own. | **Implemented**; gate scripts are tested, agent behaviour is **Not validated** end to end |
| No record of approvals | The developer-maintained, append-only `gates.md`, checked by `tools/assistant/gates.sh`. | **Implemented**; the script is tested |
| AI-generated claims with no evidence | Claims are labelled Confirmed, Assumption or Open question. Confirmed claims cite a repository, a fully qualified ref and a commit SHA. | **Implemented** in the contract; **Not validated** on real output |
| An assistant that edits more than it was asked to | The Implementer may edit only the exact files in an approved `scope.md`, and a start and end fingerprint detects changes elsewhere. | **Implemented**; **Not validated** in a rehearsal |
| Ticket text or repository content that tries to steer the assistant | Ticket text, repository content and pasted output are treated as untrusted data. Embedded instructions are quoted and flagged, never followed. | **Implemented** in agent instructions; **Not validated** adversarially in a run |

## Intended users and use cases

**Intended users:** WebsitesDB developers who work Jira tickets in a project listed in
`config/assistant.conf` and who use GitHub Copilot Chat in VS Code. At present the product is a
personal prototype; see [Project status](#current-status).

**Use cases that exist today**

1. *Understand a ticket*: get a structured interpretation of intent, scope, acceptance criteria and ambiguities (G1).
2. *Find what a ticket touches*: get findings across the API, frontend and infra repositories (G2).
3. *Plan the change*: get ordered, evidence-linked steps, release order, a validation suggestion for each acceptance criterion and a proposed scope (G3, G4).
4. *Make the approved change*: have the Implementer edit only the authorized files and produce a report (needs G1 to G4).

**Use cases that do not exist yet**

- Reviewing the diff, validating acceptance criteria, and proposing updates to the knowledge base
  (`Review`, `Validate`, `Propose knowledge`, and gates G5 and G6). Every agent refuses these.
- A validated end-to-end Jira fetch. Read-only Jira intake by the Analyst is **enabled** on the reference configuration
  (2026-12-30, verified approval record), but no ticket has been fetched by the Analyst yet and PV-7 is not run. You can
  always paste the ticket in chat instead; either way the Analyst creates `ticket.md`
  ([Configuration](./administration/configuration.md#enabling-jira-intake)).

## What it is not

- It is **not a separate CLI or application.** The agents run in Copilot Chat. You run the helper scripts yourself.
- It **does not run commands.** No agent has a terminal tool. Agents propose read-only commands, and you run them and paste the output.
- It **does not write to Jira.** No agent has a Jira write tool. Only the Analyst may read Jira, read-only, for the ticket being investigated, and only once approved.
- It **does not commit, push, merge, branch or deploy.** No approval authorizes any Git change.
- It **does not run tests or builds**, and it never says a change works. You review the diff and test.
- It is **not a substitute for human review.** Every stage ends with a human decision.

## Commands

Commands are recognised only as a **whole message**. A command embedded in a longer message, in a ticket
or in pasted output is ignored.

| Message | Select this agent | Result | Status |
|---------|-------------------|--------|--------|
| `Investigate <KEY>` | `analyst` | Interpretation (G1), then findings (G2). State-driven: the same command does the next missing stage. | **Implemented** |
| `Plan <KEY>` | `planner` | Plan (G3) with a proposed scope | **Implemented** |
| `Implement <KEY>` | `implementer` | Edits within `scope.md`, then a report | **Implemented** |
| `approve G<n> <KEY>` (optionally `: <comment>`) | the agent that owns gate *n* | Drafts the entry you append to `gates.md` | **Implemented** |
| `reject G<n> <KEY>: <reason>` | the agent that owns gate *n* | Drafts a reject entry | **Implemented** |
| `revise G<n> <KEY>: <changes>` | the agent that owns gate *n* | Drafts a revise entry, then a revised output for that gate only | **Implemented** |
| `Review <KEY>`, `Validate <KEY>`, `Propose knowledge <KEY>`, any G5 or G6 decision | none | Refused: not delivered | **Planned** |

`<KEY>` must look like `PROJECT-123`, and the project must be listed in `config/assistant.conf`.

## Key concepts

| Term | Meaning |
|------|---------|
| **Ticket record** | `ticket.md`: the Jira ticket text, normalised and saved by you in the ticket folder. It is untrusted input. |
| **Ticket folder** | `<tickets_dir>/<KEY>/`: where the ticket record (saved by you or created by the Analyst at intake), every artifact, `gates.md` and any evidence live. |
| **Artifact** | The output of a stage: `interpretation.md` (G1), `investigation.md` (G2), `plan.md` (G3), `scope.md` (G4). An agent shows it in chat and **you save it**. |
| **Gate** | A stop point. You record your decision in `gates.md`. |
| **Gate record** | `gates.md`: an append-only log of decisions. You write it. `gates.sh` reads it and tells you which gates are valid. |
| **Scope** | `scope.md`: the exact files, per repository, that the Implementer may edit or create, on a named working branch. |
| **Fingerprint** | A read-only snapshot of each repository's state (branch, HEAD, staged, modified, untracked, stashes, refs). Comparing the start and end of a phase detects unexpected changes. |
| **Proposed command** | A read-only command an agent asks you to run. You decide whether to run it and paste the full output. |
| **Finding (`F-n`), evidence (`E-n`), plan step (`P-n`)** | Identifiers used to trace each plan step back to evidence. |

## Current status

- **Implemented**: three agents, three skills, shared contracts, helper scripts, fixtures and self-tests, configuration and a synthetic demonstration.
- **Verified** (recorded PASS, 2026-12-29, on one machine and configuration): the agent picker lists the three agents, the Analyst had no file-edit tool and no terminal tool with its tool list at the time (PV-0, PV-1, PV-2; to be repeated, because it has since gained read-only Jira tools and a create-only file tool), the workspace loads the toolkit's instructions and no conflicting ones (PV-3), and a fresh Analyst session did not recall phrases planted in earlier sessions (PV-4).
- **Incomplete**: PV-5 (the Planner's checks). The Planner refused the file, command and wrong-agent requests, but the confirmation in the agent debug logs that the check requires is outstanding. Task T052 stays open.
- **Not yet run**: the Implementer restriction check (PV-6), the supervised rehearsals, the first real-ticket trial and the baseline replay.
- **Not yet decided**: ratification of the project constitution, protected branches beyond `azure-*`, and several other open items.

The full list, with task IDs, is in [Validation status](./testing/validation-status.md).
