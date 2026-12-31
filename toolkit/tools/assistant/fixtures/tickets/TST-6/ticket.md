# Ticket record

key: TST-6
summary: Replay-mode test ticket
type: Story
status: Open
priority: Medium
components_labels: test,replay
fix_version: none
linked_issues: none
source: manual
retrieved_at: 2026-12-07T16:00:00-05:00
workflow_mode: replay

## Description

This ticket has workflow_mode set to replay. When workflow_mode is replay, G4 and later gates should refuse the Implement command (FR-042). The ticket is otherwise complete.

## Acceptance criteria

- workflow_mode: replay prevents Implement from proceeding
- G4 must refuse with an appropriate error
- The ticket is valid through G3
