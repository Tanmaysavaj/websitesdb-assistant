# Ticket record

key: TST-99
summary: Ticket with mismatched key
type: Subtask
status: Open
priority: Medium
components_labels: test,mismatch
fix_version: none
linked_issues: none
source: manual
retrieved_at: 2026-12-07T15:00:00-05:00
workflow_mode: live

## Description

This ticket has a key mismatch: the header contains TST-99 but the folder is TST-5. The ticket.sh check command should detect this and exit with code 5 (KEY-MISMATCH).

## Acceptance criteria

- ticket.sh check TST-5 must return KEY-MISMATCH exit code
- The key in the header must not match the folder name or the command argument
