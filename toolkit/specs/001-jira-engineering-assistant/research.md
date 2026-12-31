# Research: Jira-Driven WebsitesDB Engineering Assistant (slice M3–M4)

**Date**: 2026-12-07 | **Plan**: [plan.md](./plan.md)

**Method**:

- **Local evidence**: read directly from the toolkit (`tools/knowledge/*.sh`, `.github/`, `config/`).
- **Platform evidence**: researched against the official VS Code documentation as revised on 2 Dec 2026 (`code.visualstudio.com/docs`), docs.github.com, and microsoft/vscode issues and wiki.

**Labelling**:

- Every platform claim is labelled **documented** (with a source) or **unverified**.
- Unverified behaviour that a control depends on becomes a platform-verification step (PV-n in the plan). Until that step passes, the control is described as procedural.

---

## R-1: Copilot surface and the Analyst agent definition

- **Decision**: Target the **Copilot** harness in VS Code. The Local harness is deprecated and scheduled for removal by February 2027.
  - Define the Analyst in `toolkit/.github/agents/analyst.agent.md` with `name`, `description` and an explicit `tools: ['read', 'search']`. Under HD-P1 (option C, decided 2026-12-07), `execute` is **not** included; this decision was originally drafted with `execute`.
  - Leave out `edit`, `execute`, `agent`, `web` and `todo`, and any memory or session tools.
  - Use no `handoffs`, because they are Local-only and only a convenience (FR-014).
  - The Implementer agent is not created in this slice (M7). When it is, it gets `disable-model-invocation: true`, so that no agent can invoke it as a subagent.
- **Rationale**: `tools` lists the tools available to an agent. The documentation says an instruction such as "do not edit" "is not a permission boundary", and that tools must be configured instead.
  - Agent selection is a user action, and an agent cannot switch the active agent.
  - Sources: `code.visualstudio.com/docs/agents/reference/custom-agent-file-reference`, `…/docs/agent-customization/custom-agents`.
- **Unverified**:
  - **Tool blocking**: the documentation does not state that a tool left out of `tools` is blocked at runtime. → **PV-1**.
  - **Custom agents in the Copilot harness**: the setting `github.copilot.chat.cli.customAgents.enabled` defaults to `false`, and it is unclear how it interacts with Copilot-harness custom agents. → **PV-0**.
- **Consequence**: "The Analyst has no edit tools" is listed as a **hard** boundary in the architecture and the constitution. This plan configures it, and describes it as hard only after PV-1 passes.
- **Alternatives considered**: Local-harness tool names such as `edit/editFiles`. Rejected, because the Local harness is deprecated.

## R-2: Manual approval of terminal commands (conflict; human decision HD-P1)

### Findings (documented)

- The default permission level is **Manual**, but "Manual doesn't mean every command prompts". The runtime can approve a command it classifies as read-only or sandboxed "without checking terminal rules. A rule can't force a prompt for that command". Source: `…/docs/agents/run/approvals`.
- A catch-all rule (`chat.tools.terminal.autoApprove` with `/.*/: false`) and `chat.tools.terminal.enableAutoApprove: false` do not force a prompt for commands the runtime has already approved. Sources: `…/docs/agents/run/approvals`, `…/docs/agents/reference/ai-settings`.
- Terminal rules are read from User settings, not Workspace settings. The global setting `chat.tools.global.autoApprove` defaults to `false` and must stay `false`.
- A prompt for every call is documented only for **managed** (enterprise or device) settings:
  - `permissions.allow: []` makes "every shell, file, URL, MCP, and custom-tool call" prompt;
  - `permissions.ask` and `permissions.deny` rules give one-time prompts or blocks;
  - the `ChatToolsTerminalEnableAutoApprove=false` device policy requires approval for commands run through the built-in shell tool.

  These rules are honoured by the Copilot harness only. Source: `…/docs/enterprise/manage-ai-settings`.
  **Unverified**: whether an individual can apply a local managed-settings file without an administrator.
- A `preToolUse` **hook** can deny a tool call by returning `permissionDecision: "deny"`. However:
  - a hook timeout falls through to normal permissions, so hooks are not fail-closed;
  - workspace hooks load only from the session's primary directory;
  - agent-scoped hooks need trusted folders.

  Sources: `…/docs/agent-customization/hooks`, `docs.github.com/en/copilot/reference/hooks-reference`, `github.com/microsoft/vscode/wiki/Multi‐root-Workspace-support-in-Chat`.

### Conflict

FR-016, before its 2026-12-07 amendment, said every terminal command needs the developer's manual approval. Constitution Principle V and architecture §6 say "Terminal commands need manual approval: Hard (per-command approval prompt)".

With default or user-level settings, read-only commands, as the runtime classifies them, can run without any prompt. That includes reading a file with `cat`. So:

- **Approval**: the per-command approval is not hard for read-only commands.
- **Allowlist review**: the developer's review of each Analyst command cannot be relied on for those commands.
- **Ground truth**: the ground truth could be read without the developer noticing (see R-6).

Write-capable commands still prompt (documented, if the runtime classifies them correctly).

### Options (for the human; none is chosen)

| Option | Mechanism | Effect on the spec and governance |
|--------|-----------|-----------------------------------|
| **A** | Managed settings applied locally (`permissions.allow: []`, or the device policy `ChatToolsTerminalEnableAutoApprove=false`), if an individual can apply them (**PV-2a**). | FR-016 is met as written, and the control is hard. Side effect: managed settings turn off the Claude and Codex harnesses by default. |
| **B** | A `preToolUse` hook (agent-scoped in `analyst.agent.md`, or user-level) that denies `edit` and every shell command not matching the allowlist pattern. | The allowlist becomes enforced by the platform, but **fails open on timeout**, so it must be described as "hard, except on hook timeout". Read-only commands that pass the allowlist still run without a prompt, so **FR-016 needs a spec amendment** for read-only commands. The hook is new executable configuration (bash), which Principle X allows. |
| **C** | Remove `execute` from the Analyst. The developer runs every command (`fingerprint.sh`, `map.sh`, `git …`) and pastes the output. | Hard and simple, with no spec amendment. This is very manual, and the measured exploration effort changes in kind. |
| **D** | Accept runtime auto-approval of read-only commands, and amend FR-016, Principle V's wording and architecture §6 to say so. Use the agent debug logs to detect what ran. | The weakest option: it is detective only for read-only commands. It needs governance amendments. |

**Recommendation for review** (as originally given): try **A** first. If PV-2a shows that an individual cannot apply it, use **B** together with a spec amendment that the developer approves.

**Decision (developer, 2026-12-07): option C.**

- No agent executes terminal commands. The Analyst only proposes commands from the read-only list, and the developer runs each one in their own terminal and pastes the output back.
- The spec was amended accordingly (FR-013, FR-016, FR-025, FR-043, FR-044 and related sections), and its earlier approval is invalidated pending re-approval.
- The governance wording that still claims enforced per-command approval is reported as **R9**, not changed.

## R-3: Workflow skills

- **Decision**: Add `toolkit/.github/skills/websitesdb-investigate/SKILL.md` and `toolkit/.github/skills/websitesdb-plan/SKILL.md`.
  - `name` must match the folder name, in lowercase with hyphens, and `description` is required.
  - The skills load on demand when the request matches the description, or through `/websitesdb-investigate`.
  - Automatic loading stays enabled; `disable-model-invocation` is not set.
  - The existing `trace` skill stub is left untouched.
- **Rationale**: This follows architecture §4: skills hold the procedures, and the root instructions stay small (Principle X). Source: `…/docs/agents/reference/agent-skills-reference`. The setting `chat.useAgentSkills` defaults to `true`.
- **Known issue**: The Copilot harness also loads user-level skills from `~/.agents/skills` and `~/.claude/skills`, with no way to exclude them (microsoft/vscode#350727). PV-3 lists the skills that are actually present. The developer must remove or rename any conflicting user-level skill; that is outside the toolkit.

## R-4: Instruction and agent loading across workspace folders (risk from F11)

- **Findings**:
  - Copilot-harness sessions have one fixed **primary directory**. Hooks and provider configuration load only from it (vscode wiki).
  - An open bug (microsoft/vscode#348442) reports that `.github/copilot-instructions.md` loads from **only one root** in the Copilot harness, and that the first folder listed in the workspace file wins.
  - Whether `.github/agents` from every root appear is **unverified**.
  - No supported way to exclude one folder's `.github` customisations is documented.
- **Decision**:
  - Keep `toolkit` as the first folder in `websitesdb-assistant.code-workspace`, where it already is; changing that file is the developer's responsibility (OI-8).
  - **PV-3** checks three things: the toolkit's root instructions load; infra's original Phase 1 `.github/copilot-instructions.md` does **not**; and which agents appear in the agent picker.
  - The infra Phase 1 files are never modified (FR-035).
- **Toolkit placeholders (human decision HD-P2)**:
  - The toolkit's own copies include empty `planner.agent.md` and `implementer.agent.md`.
  - An agent file with no `tools` list may expose all tools. An agent named "implementer" with all tools, selectable before M7, would undermine FR-014, FR-015 and FC-04.
  - Options:
    - (a) remove the two empty toolkit copies, which needs the developer's approval under Principle IX;
    - (b) give each a valid definition with `tools: []` and a description saying it is "not in use";
    - (c) leave them, and verify with PV-3 that they do not appear or have no tools.
  - The infra originals have the same issue, and only PV-3 and workspace-level settings can address them.
  - **Decision (developer, 2026-12-07): option (b).** Keep both files and make them explicitly inert with `tools: []`. They are documented as not available for use in M3–M4. This is a planned task; the files have not been changed.

## R-5: Memory and earlier-session context (FR-034, FR-040; replay contamination)

- **Findings (documented)**: Source: `…/docs/agents/run/memory`, `…/docs/agents/run/sessions/session-history`, `…/docs/agents/run/tools`.
  - **Copilot Memory** is on by default (`chat.copilot.memory.enabled`). It is stored in the cloud. Repository facts are **shared with collaborators**, and memories are deleted after 28 days of non-use. It is managed at `github.com/settings/copilot/memory`.
  - **Repository-local memory** (`chat.copilot.memory.local.enabled`, experimental, default off) writes `.github/copilot-memories.jsonl`.
  - **Local session history** (`github.copilot.chat.localIndex.enabled`, default `true`) can be queried. **Cross-session tools** exist that let an agent create and inspect sessions.
  - A fresh chat still receives repository and user memories.
- **Conflicts**:
  - With Memory on, ticket content or personal data could be stored in the cloud and shared with collaborators. That breaks FR-034 ("ticket personal data stays in the ticket folder") and Principle VI.
  - It would also contaminate replay trials (FR-040).
- **Decision (developer action; prerequisite HD-P3)**:
  - The developer sets `chat.copilot.memory.enabled: false` in User settings for **all** assistant use, keeps `chat.copilot.memory.local.enabled` off, and checks `github.com/settings/copilot/memory` for existing entries.
  - The Analyst's `tools` list excludes memory, session and agent tools.
  - **PV-4**: in a throw-away session, the Analyst is asked to recall a canary phrase planted in an earlier session, and must fail to do so.
  - **Decision (developer, 2026-12-07)**: Copilot Memory must be off for any use of this assistant and for its isolated replay. The developer changes the setting and verifies it. This research does not claim the setting has been changed.
- **Unverified**: the exact tool names for memory and session history, and whether a fresh session reaches local history by any route other than tools.

## R-6: Exclusions and where the ground truth is kept

- **Findings**:
  - `files.exclude` and `search.exclude` limit search and indexing only. They are not documented as blocking direct file reads.
  - `.gitignore` exclusion is bypassed when a file is open.
  - There is no documented setting that blocks the agent from reading a path. The sandbox's `deniedPaths` covers only terminal processes, and the sandbox is off by default.
  - Read-only terminal commands may run without a prompt (R-2). Under HD-P1 the Analyst has no terminal tool, so this route is closed for the Analyst. Its `read` tool remains, and whether that tool can reach paths outside the workspace is unverified.
- **Decisions**:
  - FR-032 remains **procedural**: the instructions, the content restrictions on the proposal list, and the `lib.sh` deny-list, which is hard only within the knowledge tools. Search exclusions in the workspace file are a mitigation (OI-8).
  - **For OI-4** (decided at M4; recommendations only):
    - Keep the ground truth **encrypted at rest**, with a passphrase that is never stored on the machine, or **off the machine**, until scoring.
    - Record its SHA-256 before trial 1.
    - "Out of the Analyst's reach" is then hard by construction, because the content is not readable. Without encryption it is procedural.

## R-7: Fingerprint method

- **Decision**: Add a standalone `tools/assistant/fingerprint.sh`, adapted from `selftest.sh`'s private `snap()`.
  - It covers the branch, HEAD, every ref (including `refs/stash`), staged content and the working-tree status.
  - Calls run with `--no-optional-locks`.
  - It has its own allowlist of Git subcommands.
- **Change from `snap()`**: Staged content is hashed as `git ls-files --stage`, not as raw `.git/index` bytes plus mtime. `snap()` uses the raw bytes, which is fine in a hermetic test. In daily use, the editor's own Git integration may refresh the index's cached file metadata, which would wrongly stop a phase (FR-025).
- **Alternatives considered**:
  - Calling `snap()` from `selftest.sh` directly. Rejected: it is not exposed, and `selftest.sh` is not on the allowlist.
  - Using `git stash create` to detect changes. Rejected: it creates objects in the repository.

## R-8: Gate record and artifact version

- **Decision**:
  - `gates.md` uses blocks of `key: value` lines, parsed with POSIX awk.
  - An artifact's version is the SHA-256 of its bytes (`sha256sum`, from GNU coreutils, which `lib.sh` already requires).
  - `gates.sh draft` leaves `words:` for the developer to fill in. The developer's message never passes through a shell argument, and the record holds the developer's own words.
- **Alternatives considered**:
  - A table in `gates.md`. Rejected: a `|` inside the developer's words would break parsing.
  - JSON. Rejected: it would need `jq`, which is not an approved dependency.

## R-9: Ticket intake and key validation

- **Decision**: Add `tools/assistant/ticket.sh`, which:
  - reads `assistant.conf` in the same way `kt_conf_repo` does;
  - validates the key against `^<PROJECT>-[1-9][0-9]*$`;
  - checks the ticket-record structure and computes completeness.

  It prints field names and results, never field values.
- **Replay marker**: The ticket record carries `workflow_mode: live | replay`, which lets the assistant refuse G4 and Implement for replays (FR-042) without OWD-1521 appearing in configuration (FR-004).

## R-10: Measuring exploration effort

- **Decision**:
  - Before each trial, the developer enables agent debug logging (`chat.agentHost.agentDebugLog.enabled`; it does not capture retroactively).
  - Read, search and terminal tool calls are counted from **Developer: Open Agent Debug Logs** or from the exported chat transcript.
  - Premium requests are counted only if the platform shows them.
  - **Alternative evidence, PV-5 only** (amendment approved by the prototype owner, 2026-12-29): if debug logging is enabled but the Agent Debug Logs fail to capture the session's model turns, the complete VS Code session record (`events.jsonl`) may be accepted in their place. The evidence must establish all of the following:
    1. the exact session identity and the selected agent;
    2. the exact approved prompts and their corresponding responses;
    3. the available tool baseline for the relevant turns;
    4. no tool execution events throughout the session;
    5. independent scratch-file checks confirming that no file was created or modified.

    The validation log must record the logging limitation and the reason for using this source. The alternative does not waive any behavioural check or other validation requirement.

  Source: `…/docs/agents/agent-troubleshooting/chat-debug-view`.
- **Unverified**: whether the Chat Debug view in the Copilot harness lists an agent's tool definitions. PV-1 also uses behavioural evidence: an attempted edit must produce no edit tool call.

## R-11: Replay workspace outline (details in OI-4)

- **Decision (outline only)**:
  - Create a separate `.code-workspace` under `~/websitesdb-work/replay/<run>/`, with the toolkit copy as the **first** folder (R-4).
  - The toolkit copy contains `.github/`, `config/` and `tools/` only. Its `repos.conf` points at the clones, and its `assistant.conf` points `tickets_dir` at the replay ticket folder.
  - These are excluded from the copy: `docs/engineering` content, `specs/` and `reference/`.
  - The isolation checklist in [contracts/replay.md](./contracts/replay.md) applies.
- **Open (OI-4)**:
  - whether to use a `repos.conf` copy or `KNOWLEDGE_REPO_*` variables (environment variables are harder to set reliably for agent terminals);
  - the procedure for making clones at a SHA;
  - whether a clone at its recorded commit contains its own `.github` customisations (PV-3 in the replay workspace).

## R-12: Root instructions in the toolkit copy

- **Finding**: `toolkit/.github/copilot-instructions.md` (the toolkit's copy) says "Stage explicit paths only; never use `git add -A`". That conflicts with FR-017, which forbids all staging.
- **Decision**: Rewrite the toolkit copy only, keeping it small. It will:
  - recognise the actions `Investigate`, `Plan`, `Implement`, `Review`, `Validate` and `Propose knowledge`;
  - recognise keys for the projects in `assistant.conf`;
  - route to the skills;
  - state the rules that cannot be broken: gates, the Analyst writing nothing, untrusted input, exclusions, no Git operations, and accurate control types.

  The infra original is not touched.

---

## Human decisions raised by this research

| Id | Decision | Status, or what it blocks |
|----|----------|---------------------------|
| HD-P1 | How "every terminal command needs manual approval" is enforced (R-2) | **Decided 2026-12-07: option C.** The spec was amended; re-approval is pending. |
| HD-P2 | The empty toolkit `planner.agent.md` and `implementer.agent.md` (R-4) | **Decided 2026-12-07: keep them and make them inert (`tools: []`).** A planned task. |
| HD-P3 | Turn off Copilot Memory (R-5) | **Decided 2026-12-07: it must be off.** The developer changes and verifies the setting. |
| OI-4 | Ground-truth storage (encrypted or off the machine is recommended), the replay workspace, and the clone procedure (R-6, R-11) | Open; blocks the M4 replay |
| OI-6 | Approve the list of commands the Analyst may propose, in [contracts/analyst-allowlist.md](./contracts/analyst-allowlist.md) | **Further amended and re-approved 2026-12-09** by the prototype owner. Approval covers the FR-031 fixed `map.sh` mapping and repository-context wording, plus the FR-032/FR-033 credentials, nested-repository and Azure structure-only clarifications. The A3, A8 and A11 clarifications remain in force. Exact words are in the contract's Status and T003 entries in `validation-log.md`. |

## Discrepancy reported (not resolved)

- **R9**: Architecture decision 6, §4 and §6, and Principles II and V, describe a terminal for the Analyst, with per-command approval as a **hard** control. Two things differ:
  - the documented platform behaviour (R-2): read-only commands may run without a prompt unless managed settings or hooks apply;
  - under HD-P1, this design gives no agent a terminal.

  The spec and plan no longer claim enforced per-command approval. The constitution, the architecture and the plan-template override are not modified here. R9 remains open for the prototype owner.
