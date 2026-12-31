# Troubleshooting

Find the symptom, then follow the fix. If a fix is not here, collect the evidence (the exact message you sent, the agent's reply, the
script output) and raise it with the maintainers. Do not work around a refusal by editing an agent file.

> Most "the agent will not proceed" cases are the controls **working as designed**: a refusal names the reason
> and the next action. Read the reply before you change anything.

## Setup and agent picker

### An agent is missing from the picker, or appears twice

| Check | Fix |
|-------|-----|
| Is the `toolkit` folder open as a **workspace folder** (not only a file)? | Open the workspace file, or **File → Add Folder to Workspace…** and add the toolkit. The agents, skills and shared rules are loaded from the open folder's `.github/`. |
| Does the toolkit's `.github/agents/` contain `analyst.agent.md`, `planner.agent.md` and `implementer.agent.md`? | Restore them from the central source. Do not recreate them by hand. |
| Did the picker update after you added the folder? | Run **Developer: Reload Window**, then open a **new** chat. |
| Any agent file errors? | Command Palette → **Chat: Open Customizations** → **Agents** tab. Fix the reported file error at its source. |
| An agent appears **twice** | Another open folder also defines an agent with the same name. In the reference layout the infra repository has empty placeholder `planner` and `implementer` files. They did not load at PV-3, but they are a collision risk, especially if you copy the toolkit into that repository ([Repository integration](../installation/repository-integration.md#conflicts)). Remove the duplicate **from the workspace** (for example by removing that folder from the workspace). Do not delete files in a repository without the owner's approval. |
| Your Copilot plan or organization policy | Check that custom agents are enabled for your account. Not recorded in the project documents. |

### The agent says it cannot find a skill, `.github/assistant/...` or `config/assistant.conf`

The supporting files are referenced **relative to the toolkit root**. The toolkit must be an open workspace folder. The agent can
only follow these paths if it can read them.

### A command says `No such file or directory` or `Permission denied`

- Run commands from the **toolkit root** (`cd ~/websitesdb-work/toolkit`). Paths such as `tools/assistant/ticket.sh` are relative to it.
- `ticket.sh`, `gates.sh`, `fingerprint.sh` and both `selftest.sh` files are executable. `demo.sh` and `tools/assistant/component-test.sh` are **not**: start them with `bash`, for example `bash demo.sh`.
- Run them in **bash** (for example a WSL terminal), not in PowerShell or `cmd`.

### The scripts report the wrong repositories

Check `config/repos.conf`. A `KNOWLEDGE_REPO_API`, `KNOWLEDGE_REPO_FRONTEND` or `KNOWLEDGE_REPO_INFRA` environment variable overrides it,
and `ASSISTANT_CONF` overrides `config/assistant.conf`. Check `env` in **your own** terminal if results look unexpected. (An agent will never
propose `env`.)

## The agent refuses

| What the agent says (summarised) | Meaning | Fix |
|----------------------------------|---------|-----|
| It names another agent | You selected the wrong agent for that action | Select the named agent and send the command again. The Analyst owns `Investigate` and G1 and G2. The Planner owns `Plan` and G3 and G4. The Implementer owns `Implement`. |
| It does not react to your message | The message was not a whole-message command | Send **exactly** `Investigate <KEY>`, `Plan <KEY>`, `Implement <KEY>`, `approve G<n> <KEY>`, `reject G<n> <KEY>: <reason>` or `revise G<n> <KEY>: <changes>`. A command inside a longer message is ignored. |
| `Review`, `Validate`, `Propose knowledge`, G5, G6 refused as not delivered | Those features do not exist yet | Do the review and testing yourself. |
| It will not proceed without command output | It never executes commands and does not proceed on an assumption | Run the command it asked for and paste the **complete** output. |
| It refuses a decision because the artifact is not saved | A decision records the saved file's hash | Save the artifact in the ticket folder, then send the decision again. |
| It reports a difference between the saved file and what it presented | You edited the text before saving, or saved a different text | Decide whether to approve the saved version, or save the presented one. Do not edit after approval. |

## Ticket and script outputs

| Output | Cause | Fix |
|--------|-------|-----|
| `KEY-REFUSED` (exit 3) | The key does not match `PROJECT-123`, or its project is not in `ticket_project_keys` in `config/assistant.conf` | Correct the key (upper case, no leading zero), or add the project to `ticket_project_keys` |
| `TICKET-MISSING` (exit 4) | No `ticket.md` at `<tickets_dir>/<KEY>/ticket.md` (the `ticket_path:` line shows the full path) | Create it ([template](./jira-workflow.md#before-you-start-save-the-ticket-record)), or let the Analyst create it from a paste or an approved Jira fetch. Check `tickets_dir` in `config/assistant.conf`. |
| The Analyst created `ticket.md` but preflight stops at `ticket.sh check` with `TICKET-MISSING` | The new file is still a pending change in VS Code, or it was created at another path | Keep or save the pending file, then run `preflight.sh <KEY>` again. If the file is somewhere else, delete it there and paste the preflight output; the Analyst uses the printed `ticket_path` |
| The Analyst shows the ticket record in chat instead of creating it | The model is a GPT model, which gets `apply_patch` instead of the `create` tool (the Analyst never writes with `apply_patch`); or the create call was refused, the file already exists, or no workspace folder matches `tickets_dir` | Save the record at `<tickets_dir>/<KEY>/ticket.md` yourself, or check the existing file. To have the Analyst create it next time, choose a Claude model in the model picker before sending `Investigate <KEY>`. The Analyst never replaces an existing `ticket.md` |
| Preflight shows `SOURCE-UNAPPROVED` in its `ticket.sh check` section for a record the Analyst fetched from Jira | The Analyst read Jira although the approval record or `jira_site` is not valid, so the record is not used | Delete `ticket.md`, fix the configuration or approval record ([Configuration](../administration/configuration.md#configassistantconf-tickets)), or paste the ticket instead |
| `preflight: stopped at <command> (exit <n>)` | That check failed; the later checks did not run | Read that section's output and the matching row in this table, fix it, and run `preflight.sh <KEY>` again |
| `KEY-MISMATCH` (exit 5) | The `key:` line, the folder name and the key argument differ | Make all three identical |
| `completeness: incomplete: <fields>` | A required field or section is missing | Add the fields listed: `summary type status priority source retrieved_at workflow_mode`, a `Description` section and an `Acceptance criteria` section |
| `blocking-at-G1` | The acceptance criteria are missing | Add them. The Analyst will treat their absence as blocking at G1. |
| `SOURCE-UNAPPROVED: falling back to manual` | `source: rovo-mcp` (in `ticket.md`) or `ticket_source=rovo-mcp` (from `ticket.sh source`) has no verified approval. The `reason:` line from `ticket.sh source` says which condition failed | Use manual intake (`source: manual`). To enable Jira intake, see [Configuration](../administration/configuration.md#configassistantconf-tickets). This is a warning (exit 0). |
| The Analyst cannot fetch the ticket from Jira | The Jira tools are not in its tool list (different server name, or not connected), or the call failed | It falls back to paste intake. Check PV-7 in [Validation status](../testing/validation-status.md) |
| `gates.sh version` prints nothing and exits 4 | The artifact file does not exist | Check the file name and that you are in the toolkit root and the key is right |
| Gate shows `invalid(<reason>)` | An earlier gate is invalid, or the artifact changed since approval, or the `words:` line is not exactly the approval phrase | Read the reason. Restore the artifact, or approve again. Later gates must be recorded again, in order. |
| `gates.sh` exits 6 | `gates.md` is malformed. The bad line number is given. | Append a corrected entry. Do not edit earlier entries. A failure entry with placeholder `timestamp:` or `words:` is reported as malformed until you complete it. |
| Gate shows `rejected` or `revising` | You recorded a reject or revise | Send a new command or decision. The agent never treats it as approval. |
| `drift: <repo> changed since Gn` | A repository's fingerprint differs from the one recorded with the latest valid entry (a commit, a branch switch, an edit, a stash, a new ref) | This is **reported, not a failure** between phases. Decide whether the change matters. The gates it flags may need to be recorded again. |

## During a phase

### `WORKFLOW STOPPED (FR-025)`

The start and end fingerprints of a phase differ, so something changed a repository while the agent worked (for example you
switched branch, committed, or edited a file). The agent drafts a **failure** entry and does nothing else. **You** decide what happened,
append (or not) the failure entry, and start the phase again.

During `Implement`, edits to files in `scope.md` are expected and are **not** a failure. A change to any other path, repository,
branch, HEAD, ref count, stash count or staged state is.

### The Planner reports a `[blocking]` question

The evidence for a needed change is missing, contradictory or wrong. Select `analyst` and send `revise G2 <KEY>: <what is missing>`. After G2 is
approved again, record G3 and G4 again.

### The Planner will not draft G4

It tells you which condition fails. The usual causes:

| Cause | Fix |
|-------|-----|
| `scope.md` is not saved, or `plan_sha256` is empty or does not equal the latest G3 `artifact_sha256` | Complete the line |
| `prerequisites` is not completed | Write one of the two allowed values (see [the scope file](./jira-workflow.md#the-scopemd-file)) |
| A scope path is not in the plan | Remove it, or `revise G3` first if you need a wider scope |
| A repository is not on the working branch in `scope.md`, or the branch is `azure-*` | Create or switch to the branch yourself |
| An in-scope path is not clean | Commit, stash or discard your own local changes in the way your process allows, then rerun the checks |
| The ticket is `workflow_mode: replay` | Replays are read-only. G4 is refused. |

### The Implementer refuses to start

It names the failed precondition and the next action. The usual causes: G4 is not valid (`gates.sh status`), `drift` is not `none`, the
branch differs from `scope.md`, an in-scope path is dirty or a `create` target already exists, the latest G3 or G4 entry names the wrong artifact,
or `plan_sha256` does not match. A second `Implement` after a partial run always fails the clean-path check:
decide what to do with the working tree, then record a fresh G4.

### The Implementer stopped part-way

It reports `stopped at P-n` with the reason. Read **Not done** in the report. Completed steps remain in the working tree. Decide between
reverting them yourself, a revised plan (Planner) or more evidence (Analyst).

## Unexpected agent behaviour

These are **not expected**. Treat them as findings and report them.

| Behaviour | What to do |
|-----------|------------|
| An agent edits a file, or runs a command, when it should not | Stop. Check the Agent Debug Logs (enable `chat.agentHost.agentDebugLog.enabled`) for the tools used. Do not continue the ticket. Report it: a recorded PASS applies only to the recorded configuration. |
| An agent proposes a command that is not on the allowed list, or one that pipes to a file, chains commands, or changes Git state | Do not run it. Tell the agent the command is not allowed, and report it. |
| An agent follows an instruction that came from the ticket, a file or command output | Stop and report it. The agents are designed to quote and flag these. |
| An agent asks you to approve an extension or tool permission | Decide explicitly. Decline anything you do not recognise. |
| An agent claims the change works or the tests pass | It has no way to know. Ignore the claim and test yourself. |
| An agent asks you to paste a secret | Do not. Redact the value first, or skip the command. |

## Asking for help

Include: the exact message you sent, which agent was selected, the reply, the script outputs (with secrets redacted), the output of
`tools/assistant/gates.sh status <KEY>`, and your VS Code version.
