---
name: test-infra-tidbx-resource-pool
description: Use when a user wants to list or inspect TiDBX resource pool instances through the tcctl tidbx-resource-pool command tree, especially when the request should prefer pool name or execution-context selectors over internal IDs.
---

# Test Infra TiDBX Resource Pool

## Overview

Use the `tcctl tidbx-resource-pool` command tree for TiDBX resource pool instance discovery and inspection.

Core principle: follow the same user journey as the TCMS `Resource Pool Instances` page:

1. discover candidate pools with filters
2. inspect one pool's metadata, references, and binding history

Prefer natural selectors:

- pool name
- `--plan-exec-id`
- `--tidbcloud-resource-pool-id`

Support `--pool-id` when the user explicitly gives the internal pool ID.

Prefer installed `tcctl`. If it is unavailable, fall back to:

```bash
cd tools/tcctl && go run . tidbx-resource-pool ...
```

## When To Use

- User asks to list TiDBX resource pool instances
- User asks for the CLI equivalent of the TCMS `Resource Pool Instances` page
- User asks which TiDBX resource pool a plan execution used
- User asks to inspect a pool's bindings, template reference, or TiDB Cloud pool ID

Do not use when:

- The task is about classic TCMS `resourcepool`
- The task is about testbed-local `tcctl testbed resource`
- The task is about creating, updating, or deleting TiDBX resource pool instances
- The task is about resource pool templates as the primary object rather than pool instances

## Command Selection

| Need | Command |
| --- | --- |
| Discover pools | `tcctl tidbx-resource-pool list ...` |
| Inspect one pool | `tcctl tidbx-resource-pool inspect ...` |

## Default Workflow

### 1. Discover with `list`

Start by narrowing the pool list with the same filters exposed in TCMS:

```bash
tcctl tidbx-resource-pool list
tcctl tidbx-resource-pool list --status active --status offline --provider aws
tcctl tidbx-resource-pool list --region us-west-2 --template-id 9
```

Useful filters:

- `--status`
- `--provider`
- `--region`
- `--template-id`
- `--template-name`
- `--plan-exec-id`
- `--org-id`
- `--tidbcloud-resource-pool-id`

### 2. Inspect with the best selector

Preferred selector order:

1. pool name
2. `--plan-exec-id`
3. `--tidbcloud-resource-pool-id`
4. `--pool-id`

Examples:

```bash
tcctl tidbx-resource-pool inspect tidbx-resourcepool-123
tcctl tidbx-resource-pool inspect --plan-exec-id 300007
tcctl tidbx-resource-pool inspect --tidbcloud-resource-pool-id tidbcloud-pool-123
tcctl tidbx-resource-pool inspect --pool-id 42
```

`inspect` returns:

- pool metadata
- related TCMS URLs for the plan execution and template
- binding history, including deleted bindings

## Operating Rules

- Prefer pool name or execution-context selectors over internal pool IDs.
- Use `inspect` when the user needs bindings, template references, or TiDB Cloud pool IDs.
- Use repeated `--status` flags rather than inventing local filtering logic.
- Do not switch to classic TCMS `resourcepool` commands for TiDBX pool instances.
- If the selector is ambiguous, report the candidate pools and refine with a stronger selector.

## Common Mistakes

- Mixing TiDBX resource pool instances with classic TCMS resource pools
- Asking for the internal pool ID first when the pool name or plan execution is already known
- Using template inspection when the real target is the concrete pool instance
- Forgetting that deleted bindings are part of the useful history for `inspect`

## Quick Response Patterns

If the user says “list TiDBX pools in us-west-2”:

1. run `tcctl tidbx-resource-pool list --region us-west-2`

If the user says “which pool did execution 300007 use”:

1. run `tcctl tidbx-resource-pool inspect --plan-exec-id 300007`

If the user says “show me this pool's bindings”:

1. prefer `tcctl tidbx-resource-pool inspect <pool-name>`
2. use `--pool-id` only if that is the only selector they have
