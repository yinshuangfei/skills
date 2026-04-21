---
name: test-infra-release
description: Use when a user wants to create a TCMS release, inspect a release, filter release executions by status, or operate on selected release executions through the tcctl release command tree, especially when the request should prefer release names over IDs and require explicit execution IDs for recreate or remove.
---

# Test Infra Release

## Overview

Use the `tcctl release` command tree for TCMS release operations.

Core principle: follow the same user journey as the TCMS release UI:

1. locate or create the release
2. inspect the release details
3. inspect executions for that release
4. filter executions by status
5. remove only explicitly selected execution IDs
6. recreate only explicitly selected execution IDs

Prefer user-friendly inputs:
- release name
- repeated `--status` flags for execution filtering

Support `--release-id` only when the user explicitly provides a release ID.

Prefer installed `tcctl`. If it is unavailable, fall back to:

```bash
go run ./tools/tcctl ...
```

## When To Use

- User asks to create a release trigger through TCMS
- User asks for the CLI equivalent of the TCMS `/releases` or `/releases/:id` flow
- User asks to inspect a release or list releases
- User asks to filter release executions by status
- User asks to remove selected executions from a release
- User asks to recreate selected release executions in batch

Do not use when:

- The task is about adding plans to an existing release trigger; that flow is not in this command tree yet
- The task is about editing release definitions beyond creation
- The task is about implicit remove-by-status instead of explicit execution IDs
- The task is about implicit recreate-by-status instead of explicit execution IDs

## Command Selection

| Need | Command |
| --- | --- |
| Find releases | `tcctl release list [--branch <branch>] [--creator <email>]` |
| Inspect one release by name | `tcctl release get <release-name>` |
| Inspect one release by explicit ID | `tcctl release get --release-id <id>` |
| Create a release | `tcctl release new <name> --branch <branch>` |
| List executions for a release | `tcctl release executions list <release-name> [--status <status> ...]` |
| Remove selected executions | `tcctl release executions remove <release-name> --execution-id <id> ...` |
| Recreate selected executions | `tcctl release executions recreate <release-name> --execution-id <id> ...` |

## Default Workflow

### 1. Resolve or create the release

Prefer release name over ID.

The command handles the `release-` prefix automatically, so both of these are valid:

```bash
tcctl release get v8.5.0
tcctl release get release-v8.5.0
```

To create a new release:

```bash
tcctl release new v8.5.0 --branch release-8.5
```

Enable automatic inclusion of plans only when explicitly requested:

```bash
tcctl release new v8.5.0 --branch release-8.5 --auto-include-release-plans
```

### 2. Inspect the release before operating on executions

Useful commands:

```bash
tcctl release list --branch release-8.5
tcctl release get release-v8.5.0
tcctl release get --release-id 12345
```

Use `list` when the user is unsure of the exact release name. Use `--release-id` only when the user already has the explicit ID.

### 3. Filter executions by status

Use `release executions list` for the executions table under a release.

Supported status values:
- `PENDING`
- `RUNNING`
- `SUCCESS`
- `FAILURE`
- `SKIPPED`
- `TIMEOUT`
- `CANCELLED`
- `ERROR`

Examples:

```bash
tcctl release executions list release-v8.5.0 --status FAILURE
tcctl release executions list release-v8.5.0 --status RUNNING --status FAILURE
tcctl release executions list --release-id 12345 --count 10
```

### 4. Remove only explicit execution IDs

Remove is intentionally a two-step flow:

1. list executions to identify the exact execution IDs
2. detach only those IDs explicitly

Example:

```bash
tcctl release executions remove release-v8.5.0 --execution-id 123 --execution-id 456
```

Important safety notes:

- remove detaches the selected executions from the release; it does not delete the executions themselves
- the backend rejects removals for executions older than 3 days
- do not turn a status filter directly into remove; the skill must first resolve explicit execution IDs and then call `remove`

### 5. Recreate only explicit execution IDs

Recreate is intentionally a two-step flow:

1. list executions to identify the exact execution IDs
2. rerun only those IDs explicitly

Example:

```bash
tcctl release executions recreate release-v8.5.0 --execution-id 123 --execution-id 456
```

Do not turn a status filter directly into recreate. The skill must first resolve explicit execution IDs and then call `recreate`.

## Operating Rules

- Prefer release name over `--release-id` unless the user already gives the release ID.
- Prefer `tcctl release ...` over raw trigger or plan-execution API calls.
- `tcctl release new` only creates the release trigger in this version; do not invent a plan-add command.
- `tcctl release executions list` is the command for status filtering.
- `tcctl release executions remove` requires explicit `--execution-id` values.
- `tcctl release executions recreate` requires explicit `--execution-id` values.
- Never collapse “filter by status” and “remove” into one implicit dangerous command.
- Never collapse “filter by status” and “recreate” into one implicit dangerous command.

## Common Mistakes

- Asking for a release ID before trying the release name
- Using raw trigger terminology instead of the user-facing `release` command tree
- Assuming `release new` also adds plans to the release
- Trying to remove all executions matching a status without first selecting explicit execution IDs
- Trying to recreate all executions matching a status without first selecting explicit execution IDs
- Skipping `release get` or `release list` when the target release is ambiguous

## Quick Response Patterns

If the user says “create release v8.5.0 on release-8.5”:

1. run `tcctl release new v8.5.0 --branch release-8.5`
2. add `--auto-include-release-plans` only if the user explicitly wants it

If the user says “show this release”:

1. run `tcctl release get <release-name>`
2. use `tcctl release get --release-id <id>` only when the user already has the ID

If the user says “show failed executions for this release”:

1. run `tcctl release executions list <release-name> --status FAILURE`

If the user says “remove these executions from the release”:

1. if the exact IDs are not known yet, list executions first to get explicit IDs
2. run `tcctl release executions remove <release-name> --execution-id ...`

If the user says “recreate the failed executions”:

1. list executions first to get explicit IDs
2. run `tcctl release executions recreate <release-name> --execution-id ...`
