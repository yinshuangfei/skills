---
name: test-infra-execution-maker
description: Use when a user wants to create, inspect, initiate, or operate a TCMS execution-maker through the tcctl execution-maker command tree, especially when the flow starts from selected plans or the user needs to list, add, or remove plans attached to an execution-maker.
---

# Test Infra Execution Maker

## Overview

Use the `tcctl execution-maker` command tree for the TCMS `/execution-makers`, `/execution-makers/new`, and `/execution-makers/:id` journey.

Core principle: follow the same user journey as the TCMS execution-maker UI:

1. discover candidate plans with `tcctl plan`
2. create or inspect the execution-maker parent object
3. inspect the currently attached plans
4. mutate plans or grouped meta params on the execution-maker
5. inspect or mutate the execution-maker-scoped executions
6. switch to `tcctl plan-execution` only when the user needs execution detail-page actions

Prefer user-friendly inputs:

- `<execution-maker-name>`
- `--plan <name>`
- `--resource-pool <name>`

Support explicit IDs when the user already has them:

- `--execution-maker-id`
- `--execution-id`
- `--plan-id`

Prefer installed `tcctl`. If it is unavailable, fall back to:

```bash
go run ./tools/tcctl ...
```

## When To Use

- User asks for the CLI equivalent of the TCMS `/execution-makers` pages
- User wants to create an execution-maker from selected plans
- User wants to create an empty inactive execution-maker and attach plans later
- User wants to initiate an inactive execution-maker
- User wants to inspect the plans currently attached to an execution-maker
- User wants to add or remove attached plans
- User wants to inspect or update grouped execution-maker meta params
- User wants to list or mutate executions under one execution-maker

Do not use when:

- The task is only about plan discovery before an execution-maker exists; use `tcctl plan`
- The task is about deep execution-detail actions such as output, triage, blocked-by, subscribe, or execution testbeds; use `test-infra-plan-execution`
- The task is about generic trigger APIs rather than the execution-maker UI flow

## Command Selection

| Need | Command |
| --- | --- |
| Browse execution-makers | `tcctl execution-maker list` |
| Inspect one execution-maker | `tcctl execution-maker get <execution-maker-name>` |
| Inspect one execution-maker by explicit ID | `tcctl execution-maker get --execution-maker-id <id>` |
| Create from selected plans | `tcctl execution-maker new --from-plans --name <name> --plan <plan> ...` |
| Create an empty inactive maker | `tcctl execution-maker new --empty --inactive --name <name>` |
| Initiate an inactive maker | `tcctl execution-maker initiate <execution-maker-name>` |
| List attached plans | `tcctl execution-maker plans list <execution-maker-name>` |
| Add plans | `tcctl execution-maker plans add <execution-maker-name> --plan <plan> ...` |
| Remove plans | `tcctl execution-maker plans remove <execution-maker-name> --plan <attached-plan-or-base-name> ...` |
| Inspect grouped meta params | `tcctl execution-maker meta-params get <execution-maker-name>` |
| Update grouped meta params | `tcctl execution-maker meta-params update <execution-maker-name> --meta-param <metafile>:<key>=<value> [--meta-param ...]` |
| List executions under a maker | `tcctl execution-maker executions list <execution-maker-name> [--status <status> ...]` |
| Rerun selected executions | `tcctl execution-maker executions rerun <execution-maker-name> --execution-id <id> ...` |
| Recreate selected executions | `tcctl execution-maker executions recreate <execution-maker-name> --execution-id <id> ...` |
| Cancel selected executions | `tcctl execution-maker executions cancel <execution-maker-name> --execution-id <id> ...` |
| Remove selected execution refs | `tcctl execution-maker executions remove <execution-maker-name> --execution-id <id> ...` |

## Default Workflow

### 1. Discover the plans first

Keep plan discovery in `tcctl plan`.

Examples:

```bash
tcctl plan list --branch release-8.5 --search nightly
tcctl plan inspect nightly-main
```

### 2. Create the execution-maker parent object

The common path is creation from selected plans:

```bash
tcctl execution-maker new --from-plans \
  --name main \
  --plan nightly-main \
  --plan weekly-main \
  --priority priority \
  --resource-pool nightly-main=aws-default \
  --meta-param meta-amd64.yaml:tidb_version=v8.5.0
```

If the user explicitly wants to stage the parent first, create it empty and inactive:

```bash
tcctl execution-maker new --empty --inactive --name main
```

### 3. Inspect the current execution-maker state

Useful commands:

```bash
tcctl execution-maker list
tcctl execution-maker get main
tcctl execution-maker get --execution-maker-id 12345
tcctl execution-maker plans list main
```

`plans list` mirrors the plan table in the detail page and works both before and after initiation.

### 4. Initiate or mutate the attached plans

If the maker is inactive, initiate it explicitly:

```bash
tcctl execution-maker initiate main
```

Attach more plans:

```bash
tcctl execution-maker plans add main \
  --plan nightly-main \
  --resource-pool nightly-main=aws-default
```

If the maker is still inactive and has never fired, remove a wrongly attached plan:

```bash
tcctl execution-maker plans remove main --plan nightly-main
```

### 5. Inspect or update grouped meta params

Inspect the current grouped values:

```bash
tcctl execution-maker meta-params get main
```

Update one or more values:

```bash
tcctl execution-maker meta-params update main \
  --meta-param meta-amd64.yaml:tidb_version=v8.5.1
```

Update multiple params across different metafiles in one command:

```bash
tcctl execution-maker meta-params update smoke-test-20260330 \
  --meta-param meta-dailyrun.yaml:on_failure_no_reserve=1h \
  --meta-param meta.yaml:on_failure_no_reserve=1h
```

### 6. Inspect or mutate maker-scoped executions

List the execution table first:

```bash
tcctl execution-maker executions list main
tcctl execution-maker executions list main --status FAILURE --status RUNNING
```

Mutate only explicitly selected execution IDs:

```bash
tcctl execution-maker executions rerun main --execution-id 123 --execution-id 456
tcctl execution-maker executions recreate main --execution-id 123 --execution-id 456
tcctl execution-maker executions cancel main --execution-id 123 --execution-id 456
tcctl execution-maker executions remove main --execution-id 123 --execution-id 456
```

### 7. Switch to plan-execution for detail-page actions

Once the user needs execution detail actions, switch to `test-infra-plan-execution`.

Examples:

```bash
tcctl plan-execution get 123456
tcctl plan-execution output 123456
tcctl plan-execution triage get 123456
tcctl plan-execution testbed list 123456
```

## Operating Rules

- Prefer execution-maker name over `--execution-maker-id` unless the user already has the explicit ID.
- Keep plan discovery in `tcctl plan`.
- Use `tcctl execution-maker new --from-plans` as the default creation path.
- Use `tcctl execution-maker new --empty --inactive` only when the user explicitly wants to stage the parent first.
- Use `tcctl execution-maker plans list` for the attached plan table instead of inferring plan membership from executions.
- Use `tcctl execution-maker plans remove` only for inactive, never-triggered execution-makers.
- Keep grouped meta params under `tcctl execution-maker meta-params ...`.
- Maker-scoped execution mutations require explicit `--execution-id` values.
- `tcctl execution-maker executions recreate` must reuse the execution-maker trigger meta params.
- `tcctl execution-maker executions remove` detaches execution refs from the maker; it does not delete the executions themselves.
- Switch to `test-infra-plan-execution` once the task is about a specific plan execution detail page.

## Common Mistakes

- Trying to browse candidate plans under `tcctl execution-maker` instead of `tcctl plan`
- Skipping `plans list` and guessing which plans are attached
- Creating an empty execution-maker without `--inactive`
- Trying to remove attached plans after the execution-maker has already been initiated or triggered
- Using `plans add` when the task is only to patch meta params
- Using `tcctl plan-execution` alone for parent-page actions such as initiate, attached-plan management, or maker-scoped recreate/remove
