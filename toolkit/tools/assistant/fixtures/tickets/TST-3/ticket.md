# Ticket record

key: TST-3
summary: Incomplete ticket missing priority and retrieved_at
type: Task
status: In Progress
components_labels: none
fix_version: none
linked_issues: none
source: manual
workflow_mode: live

## Description

This ticket is incomplete because it is missing the priority and retrieved_at header fields. The ticket check should report these as incomplete.

## Acceptance criteria

- Priority field must be present
- retrieved_at timestamp must be present in ISO 8601 format
