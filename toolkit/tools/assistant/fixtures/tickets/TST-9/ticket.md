# Ticket record

key: TST-9
summary: Ticket with rovo-mcp source
type: Task
status: Open
priority: Medium
components_labels: test,source
fix_version: none
linked_issues: none
source: rovo-mcp
retrieved_at: 2026-12-07T17:00:00-05:00
workflow_mode: live

## Description

This ticket has source set to rovo-mcp. In this slice (M3-M4), rovo-mcp sources are unapproved and should fall back to manual. The ticket check should report SOURCE-UNAPPROVED: falling back to manual.

## Acceptance criteria

- ticket.sh check TST-9 reports SOURCE-UNAPPROVED with fallback to manual
- Exit code remains 0
- Workflow continues with source treated as manual
