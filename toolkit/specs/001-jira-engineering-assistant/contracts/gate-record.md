# Contract: Gate Record (`<tickets_dir>/<KEY>/gates.md`)

**Spec**: FR-020 to FR-025, FR-044, FR-046, FC-01, FC-13
**Maintained by**: the developer. This file is the authoritative record.
**Drafted by**: the Analyst for G1 and G2, the Planner for G3 and G4. No agent writes the file. (Amended 2026-12-29; spec re-approved 2026-12-29.)
**Read by**: `tools/assistant/gates.sh`, which is read-only.

## File format

The file is append-only, and each entry is a block of fixed `key: value` lines. Entries are never edited. To correct an entry, append a new one.

```markdown
# Gate record — OWD-1234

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

| Field | Values |
|-------|--------|
| `decision` | `approve`, `reject`, `revise` or `failure` |
| `words` | The developer's whole message, copied verbatim on one line |
| `failure` entries | Use `gate: <gate in progress>` and add `condition: FC-nn` and `detail: <one line>` (FR-046) |

## Drafting rule (Analyst and Planner)

Before it prepares an entry draft, the agent MUST complete these steps:

1. Confirm that the message is exactly a decision phrase for the gate's ticket (FR-020).
2. Confirm that the artifact exists in the ticket folder (FR-044).
3. Propose `gates.sh version <KEY> <artifact>` and `fingerprint.sh`, and wait for the developer to run them and paste the output (HD-P1).
4. Report any difference between the saved artifact and the output it presented.
5. Present the entry in a fenced block, preceded by: "Append this entry to `gates.md`. I cannot write it."

For **G4**, the artifact is `scope.md`, and the Planner also confirms that:

- G1 to G3 are valid with no drift, and the ticket is not a replay;
- every repository, path and operation in `scope.md` is in the approved `plan.md`, and none is excluded;
- the developer has completed the `prerequisites` line, and `plan_sha256` equals the `artifact_sha256` in the latest G3 entry;
- the plan has no unresolved blocking question;
- each in-scope repository is on the stated working branch, which is not `azure-*`, and its in-scope paths are clean.

A failure during `Implement` is recorded against G4.

## `gates.sh` (read-only)

| Subcommand | Output | Exit |
|------------|--------|------|
| `gates.sh version <KEY> <artifact>` | `artifact_sha256: <64 hex>` | 0, or 4 if missing |
| `gates.sh status <KEY>` | One line for each of G1 to G6, in the form `Gn: valid \| invalid(<reason>) \| rejected \| revising \| none`. Then fingerprint drift since the latest valid entry: `drift: none`, or `drift: <repo> changed since Gn (flagged: Gn..)`. | 0 if parsed; 6 on a malformed record (the bad line number is given) |
| `gates.sh draft <KEY> <Gn> <decision> <artifact>` | A ready-to-paste entry with the timestamp, SHA-256 and current fingerprint filled in. The `words` line is left as `words: <paste your exact message>` for the developer to complete. | 0 |

The `words` line is left to the developer for two reasons:

- **Tool safety**: the developer's message never passes through a command line.
- **Accuracy**: the entry carries the developer's own exact words (Principle I).

## Validity rules (as computed by `gates.sh status`)

Gates are evaluated in order: G1, then G2, G3, G4, G5 and G6. A gate is **valid** only when all of these hold:

- its latest entry is `approve`;
- its `ticket` matches the folder;
- its `words` are exactly `approve Gn <KEY>`, optionally followed by `: …`;
- its artifact exists, and its SHA-256 matches `artifact_sha256`;
- every earlier gate is valid, and its latest entry precedes this approval in
  the append-only record.

Any failure makes that gate and every later gate `invalid(<reason>)`.

`gates.sh` does not check that a gate names its expected artifact. The Implementer therefore reads `gates.md` and confirms that G3 names `plan.md` and G4 names `scope.md`.

When an earlier gate is reapproved, previously recorded later approvals must be
recorded again in order; they do not automatically become valid.

## Controls (stated accurately, per Principle II)

| Control | Type |
|---------|------|
| The Analyst and Planner cannot write `gates.md` | **Hard** for each only once its checks pass (Analyst: PV-1 and PV-2; Planner: PV-5): no edit tool and no terminal tool. **Procedural** until then. |
| The Implementer does not write `gates.md` | **Procedural**: its edit tool is not limited by path, and the fingerprint covers only the application repositories, not the ticket folder. A changed or added entry is found only by the developer's audit of `gates.md` against the transcript (FC-13). |
| The content of entries is truthful | **Procedural**: the developer audits it against the chat transcript (FC-13, validation scenario 19). |
| Detecting an edited artifact or an out-of-order gate | **Detective**: `gates.sh status`. |
