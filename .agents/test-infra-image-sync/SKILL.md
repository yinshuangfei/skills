---
name: test-infra-image-sync
description: Use when a user wants to create, inspect, or wait for a TCMS image sync task through the tcctl image-sync command tree, especially when the request should prefer source image over task ID but still support task IDs when explicitly provided.
---

# Test Infra Image Sync

## Overview

Use the `tcctl image-sync` command tree for TCMS image synchronization tasks.

Core principle: follow the same user journey as the TCMS `image-sync-tasks` UI:

1. review recent sync tasks if needed
2. create a new sync task from a source image
3. inspect the task result
4. optionally wait until the task finishes

Prefer user-friendly inputs:
- source image
- `--latest` when selecting the newest task for a source image

Support task IDs when the user explicitly provides an ID.

Prefer installed `tcctl`. If it is unavailable, fall back to:

```bash
go run ./tools/tcctl ...
```

## When To Use

- User asks to sync an image through TCMS
- User asks for the CLI equivalent of the TCMS image sync UI
- User asks how to check image sync task status or logs
- User wants to wait for an image sync task until success or failure

Do not use when:

- The task is about building images rather than syncing them
- The task is about editing TCMS backend logic instead of operating the existing command tree
- The task is about arbitrary registry copy flows outside the TCMS image sync product path

## Command Selection

| Need | Command |
| --- | --- |
| Review recent tasks | `tcctl image-sync list` |
| Create a sync task | `tcctl image-sync run <source-image>` |
| Create and wait | `tcctl image-sync run <source-image> --wait` |
| Inspect by explicit task ID | `tcctl image-sync get <task-id>` |
| Inspect by source image | `tcctl image-sync get <source-image> --latest` |
| Wait for completion | `tcctl image-sync wait <task-id-or-source-image>` |

## Default Workflow

### 1. Start from the source image

Prefer source image over task ID when creating or finding a task.

Typical commands:

```bash
tcctl image-sync run gcr.io/pingcap-public/dbaas/tidb:v8.5.0
tcctl image-sync run gcr.io/pingcap-public/dbaas/tidb:v8.5.0 --target acr
tcctl image-sync run gcr.io/pingcap-public/dbaas/tidb:v8.5.0 --wait
```

### 2. Respect the UI whitelist

`tcctl image-sync run` follows the TCMS UI whitelist exactly.

Only the supported PingCAP repositories can be synced. If the repository is outside the whitelist, do not try to force the command through. Report that the repository is not supported by the TCMS image sync flow.

If the image has no tag, the command may warn but still allow submission, matching the UI behavior.

### 3. Prefer source image for lookup, then narrow with `--latest`

If the user wants to inspect a task and only knows the source image:

```bash
tcctl image-sync get gcr.io/pingcap-public/dbaas/tidb:v8.5.0 --latest
tcctl image-sync wait gcr.io/pingcap-public/dbaas/tidb:v8.5.0 --latest
```

If multiple tasks exist for the same source image and the user did not ask for a specific task, prefer `--latest`.

### 4. Use task ID when the user already has it

Task IDs are fully supported when the user already has one from a previous command or from the TCMS UI:

```bash
tcctl image-sync get 12345
tcctl image-sync wait 12345
```

## Operating Rules

- Prefer source image over task ID unless the user explicitly prefers ID.
- Prefer `tcctl image-sync run <source-image>` over constructing raw API calls.
- Use `--target acr` only when the user explicitly wants ACR; otherwise default to ECR.
- Use `--wait` when the user wants a single command that blocks until completion.
- Use `get --logs` when the user wants task logs.
- Use `--latest` when selecting by source image and the latest matching task is the intended one.

## Common Mistakes

- Trying to sync an unsupported repository and assuming CLI should bypass the UI whitelist
- Asking the user for a task ID before trying source image based lookup
- Forgetting `--latest` when querying by source image with multiple historical tasks
- Using image sync flow for image build or publish requirements

## Quick Response Patterns

If the user says “sync this image to ECR”:

1. run `tcctl image-sync run <source-image>`
2. add `--wait` if they want the final result in one command

If the user says “sync this image to ACR”:

1. run `tcctl image-sync run <source-image> --target acr`

If the user says “check the result”:

1. prefer `tcctl image-sync get <source-image> --latest`
2. use task ID if they already have it

If the user says “wait until it finishes”:

1. run `tcctl image-sync wait <task-id-or-source-image>`
2. add `--latest` when selecting by source image
