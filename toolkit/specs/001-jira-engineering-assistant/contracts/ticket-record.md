# Contract: Ticket Record (`<tickets_dir>/<KEY>/ticket.md`)

**Spec**: FR-006 to FR-009, FR-012, FR-042 | **Written by**: the developer, or by the Analyst during intake as a new file only (amendment 2026-12-30b in `analyst-allowlist.md`) | **Checked by**: `tools/assistant/ticket.sh check <KEY>`, which is read-only. The Analyst proposes it and the developer runs it (HD-P1).

## Format

The file uses a header block of `key: value` lines, then fixed second-level sections. Values are copied verbatim from Jira. Whatever the source, the result is the same normalised record (FR-009).

```markdown
# Ticket record

key: OWD-1234
summary: <verbatim>
type: <verbatim>
status: <verbatim>
priority: <verbatim>
components_labels: <verbatim or none>
fix_version: <verbatim or none>
linked_issues: <KEY list or none>
source: manual
retrieved_at: 2026-12-07T12:00:00-05:00
workflow_mode: live

## Description

<verbatim>

## Acceptance criteria

<verbatim>

## Comments (untrusted)

<optional, verbatim>
```

The header has no `completeness` field. `ticket.sh` computes completeness, because a value written in the file cannot be trusted.

## `ticket.sh` checks

`ticket.sh` prints a result and exits with a code. It writes nothing.

| Check | Result |
|-------|--------|
| The key matches the grammar, and its project is in `ticket_project_keys` | Otherwise `KEY-REFUSED` (exit 3) |
| `<tickets_dir>/<KEY>/ticket.md` exists | Otherwise `TICKET-MISSING` (exit 4); the required fields are listed, then `ticket_path: <tickets_dir>/<KEY>/ticket.md` with `tickets_dir` expanded and, under WSL (`WSL_DISTRO_NAME` set and `wslpath` available), `ticket_path_windows: <wslpath -w of the same path>`. These name the only file the Analyst may create |
| The header `key` equals the folder name and the argument | Otherwise `KEY-MISMATCH` (exit 5) |
| Required header fields are present: `summary`, `type`, `status`, `priority`, `source`, `retrieved_at`, `workflow_mode` | A missing field gives `completeness: incomplete: <fields>` (exit 0) |
| The `Description` and `Acceptance criteria` sections are present and non-empty | A missing section gives `incomplete`. Missing acceptance criteria are flagged `blocking-at-G1`. |
| `source` is `manual`, or `rovo-mcp` with a verified approval record | `rovo-mcp` without one gives `SOURCE-UNAPPROVED: falling back to manual` (exit 0, with a warning). It is accepted without a warning only when `ticket.sh source` would report `rovo-mcp: approved` (below) |
| `workflow_mode` is `live` or `replay` | Otherwise `incomplete` |

`ticket.sh` prints field names, the completeness result and the `workflow_mode`, but no field values. The Analyst reads the content of `ticket.md` itself with its read tool, and treats it as untrusted.

## `ticket.sh source`

Reports which intake the Analyst may use. It reads only the configuration and the decision record it names, and prints no ticket data. It exits 0 for any loadable configuration, including every fallback; an invalid configuration exits 64, as for `key` and `check`. The optional `rovo_mcp_approval` and `jira_site` never make the configuration invalid: a bad value only causes the fallback.

The approval is valid only when all of these hold:

- `ticket_source=rovo-mcp` and `rovo_mcp_approval` names a readable file;
- the file starts with a `---` line and closes its front matter with another; each of `id`, `class`, `kind`, `status`, `approved_by`, `approved_date` appears at most once, only as an unquoted, unindented `key:` line in lower case (a quoted, indented, list, `? key` or other-case spelling is refused), and no indented line continues one of them; every other unindented line is a plain `name:` key (letters, digits, `_`, `-`) or a `- ` list item, so escaped, quoted, anchored or tagged keys and `...` lines are refused;
- after removing a `# comment` and one pair of matching quotes, `id` matches `A-decision-<n>-<slug>`, `class` is `A`, `kind` is `decision` and `status` is `verified`;
- `approved_by` starts with a letter, uses only letters, digits, spaces and `. , ; : & / @ ( ) ' -`, and, after splitting on everything but letters, contains no placeholder word (`none`, `tbd`, `tbc`, `tba`, `todo`, `pending`, `awaiting`, `placeholder`, `unknown`, `null`), no placeholder formed by any contiguous run of one- or two-letter words (`T.B.D.`, `To Do`, `N / A`, `n/a`, also inside a longer value), and no phrase `to be determined|confirmed|announced|decided` or `not applicable|available|approved|yet`. This is a heuristic for an unfinished template, not proof of approval;
- `approved_date` is a real `YYYY-MM-DD` date, not in the future;
- `jira_site` is a lower-case `<site>.atlassian.net` host name.

The check confirms that a human recorded the approval in the expected form. It does not confirm the approval itself.

| Configuration | Output |
|---------------|--------|
| `ticket_source=manual` | `ticket_source: manual` |
| `ticket_source=rovo-mcp`, approval valid | `ticket_source: rovo-mcp`, `rovo-mcp: approved (<decision id>)`, `jira_site: <site>.atlassian.net` |
| `ticket_source=rovo-mcp`, anything else | `SOURCE-UNAPPROVED: falling back to manual`, `reason: <fixed text>`, `ticket_source: manual` |

Manual intake is always available. With either source the result is the same normalised `ticket.md` (FR-009). With paste intake the Analyst formats the pasted text and sets `source: manual`; with Jira intake it reads the ticket through read-only Jira tools and sets `source: rovo-mcp`. Either way it creates the file at `<KEY>/ticket.md` in the configured tickets folder (or at the `ticket_path` that `TICKET-MISSING` printed, when that output is in the chat), or presents it for the developer to save if it cannot.

## `preflight.sh <KEY>` (A16, Analyst only)

`tools/assistant/preflight.sh <KEY>` runs the Analyst's start checks in one read-only run (allowlist amendment 2026-12-30c), in this order:

1. `ticket.sh key <KEY>`
2. `ticket.sh source`
3. `ticket.sh check <KEY>`
4. `gates.sh version <KEY> ticket.md`
5. `fingerprint.sh`
6. `gates.sh status <KEY>`

For each step it prints `== <command>`, the command's output with standard error merged in, `-- exit <n>` and a blank line. At the first non-zero exit it prints `preflight: stopped at <command> (exit <n>)` and exits with that code, so a refused key exits 3 and a missing ticket exits 4 with the `ticket_path` lines shown. Otherwise its last line is `preflight: complete` and it exits 0. A wrong number of arguments exits 64. It reads nothing beyond what the six commands read and writes nothing.

On `Investigate <KEY>` with no `ticket.md`, the Analyst checks `ticket_source`, `jira_site` and the approval record's front matter itself before a Jira read (procedural). Preflight confirms this afterwards: `ticket.sh check` prints `SOURCE-UNAPPROVED` for a `source: rovo-mcp` record without a valid approval, and the Analyst then does not use the record.

## Exit codes

| Code | Meaning |
|------|---------|
| 0 | Usable; `completeness` may be `incomplete` |
| 3 | Key refused |
| 4 | Ticket missing |
| 5 | Key mismatch |
| 64 | Usage error |
