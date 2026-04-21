---
name: test-infra-workflow
description: Use when a user wants to inspect, select runners for, or run an existing TCMS workflow through the tcctl workflow command tree, especially when the request should prefer workflow or runner names over IDs but still support IDs when explicitly provided.
---

# Test Infra Workflow

## Overview

Use the `tcctl workflow` command tree for requests about existing TCMS workflows.

Core principle: follow the same user journey as the TCMS workflow run UI:

1. discover the workflow
2. inspect required params
3. find a runner
4. run the workflow

Prefer natural keys:
- workflow name
- runner name
- `rms/name`

Support IDs when the user explicitly provides `workflow ID` or `runner ID`.

Do not use `tcctl run scenario` for this skill. That path is for local workflow files, not for running an existing TCMS workflow definition.

Prefer installed `tcctl`. If it is unavailable, fall back to:

```bash
go run ./tools/tcctl ...
```

## When To Use

- User asks to run an existing workflow in TCMS
- User asks what parameters a workflow needs
- User asks which runners are available for a workflow
- User describes the TCMS UI run flow and wants the CLI equivalent

Do not use when:

- The task is about editing workflow definitions
- The task is about local scenario YAML execution
- The task is about workflow plans as a separate product flow unless the user is still ultimately trying to run a workflow through `tcctl workflow`

## Command Selection

| Need | Command |
| --- | --- |
| Find workflows by keyword | `tcctl workflow list --search <keyword>` |
| Inspect workflow params and defaults | `tcctl workflow inspect <workflow-name>` |
| Inspect by explicit ID | `tcctl workflow inspect --workflow-id <id>` |
| List candidate runners | `tcctl workflow runners [--rms <rms-name>]` |
| Run by workflow name | `tcctl workflow run <workflow-name> ...` |
| Run by explicit workflow ID | `tcctl workflow run --workflow-id <id> ...` |

## Default Workflow

### 1. Resolve the workflow

Default to workflow name.

Use `--workflow-id` only when:
- the user already gives the workflow ID
- the user explicitly wants to operate by ID

Useful commands:

```bash
tcctl workflow list --search sysbench
tcctl workflow inspect testbed_create_and_sysbench
tcctl workflow inspect --workflow-id 120015
```

### 2. Inspect parameters before running

Unless the user already gave known-good parameter names and values, inspect first.

The source of truth is the workflow `startNodeParams` shown by:

```bash
tcctl workflow inspect <workflow-name>
```

From this output, collect:
- parameter name
- required vs optional
- default value

Do not guess parameter names.

### 3. Resolve the runner

Default to names.

Preferred input order:
1. `--runner <rms/name>`
2. `--runner <name>` plus `--rms <rms-name>`
3. `--runner-id <id>` only if the user explicitly gives a runner ID

Useful commands:

```bash
tcctl workflow runners
tcctl workflow runners --rms aws-us-west-2
```

If a bare runner name may be ambiguous across RMSes, list runners first and switch to `rms/name`.

### 4. Run the workflow

Pass parameters with repeated `--param key=value` flags or `--param-file`.

Typical name-based flow:

```bash
tcctl workflow run testbed_create_and_sysbench \
  --runner aws/default \
  --param version=v8.5.0
```

Explicit ID flow:

```bash
tcctl workflow run --workflow-id 120015 \
  --runner-id 33 \
  --param version=v8.5.0
```

When the user wants a custom execution name:

```bash
tcctl workflow run testbed_create_and_sysbench \
  --runner aws/default \
  --name testbed_create_and_sysbench_20260324_120000 \
  --param version=v8.5.0
```

## Operating Rules

- Prefer workflow name over workflow ID unless the user explicitly prefers ID.
- Prefer `rms/name` over runner ID unless the user explicitly prefers ID.
- Inspect before running when parameter names are incomplete or uncertain.
- If the user says “same as TCMS UI”, map that to `list` -> `inspect` -> `runners` -> `run`.
- When the run succeeds, report the execution ID and URL from command output.
- If the workflow or runner cannot be resolved by name, tell the user what lookup command you used and what it returned.

## Common Mistakes

- Using `tcctl run scenario` instead of `tcctl workflow run`
- Asking the user for IDs first when names are easier to obtain
- Skipping `inspect` and inventing parameter names
- Using a bare runner name when the same runner name exists in multiple RMSes
- Treating workflow plan flow as a separate API when the real target is still a workflow run

## Quick Response Patterns

If the user says “run workflow X with params Y”:

1. inspect the workflow if params are not fully verified
2. resolve or list runners
3. run with `tcctl workflow run`

If the user says “what params does workflow X need”:

1. run `tcctl workflow inspect`
2. summarize required and defaulted params

If the user says “which runner should I use”:

1. run `tcctl workflow runners [--rms ...]`
2. recommend `rms/name`
