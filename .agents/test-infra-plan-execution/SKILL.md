---
name: test-infra-plan-execution
description: Use when a user wants to inspect, run, rerun, triage, subscribe to, or operate TCMS plan executions through the tcctl plan-execution command tree, especially when a plan execution is stuck in PREPARING and a TiDB Cloud or TiDB Cloud NextGen data plane resource is not becoming ready.
---

# Test Infra Plan Execution

## Overview

Use the `tcctl plan-execution` command tree for the TCMS `executions/plan` list page and `executions/plan/:id` detail page.

Core principle: stay on the plan-execution journey:

1. resolve the target execution by ID or by plan selector
2. inspect the summary or current output
3. run, rerun, wait, cancel, or inspect detail-page state
4. use triage, blocked-by, subscribe, and testbed actions from the execution page

If the user is operating the execution-maker parent object or its attached plan list, switch to `test-infra-execution-maker` instead.

Prefer user-friendly selectors:

- `<plan-exec-id>` when the user already has it
- `--plan <name> --latest` when they do not
- `<testbed-name>` for execution testbed actions

Prefer installed `tcctl`. If it is unavailable, fall back to:

```bash
go run ./tools/tcctl ...
```

## When To Use

- User asks for the CLI equivalent of the TCMS `executions/plan` pages
- User wants to inspect recent executions or the latest execution of a plan
- User wants to run or rerun a plan execution
- User wants execution output, cases, history, blocked-by, triage, or subscription actions
- User wants plan-execution-scoped testbed actions such as retain or collect
- User wants root cause for `PREPARING` or `PREPAREBACKOFF` executions
- A TiDB Cloud or TiDB Cloud NextGen data plane resource is not becoming ready

Do not use when:

- The task is about creating, initiating, or mutating an execution-maker parent object; use `test-infra-execution-maker`
- The task is only about browsing candidate plans before any execution exists; use `tcctl plan`
- The task is about generic RMS testbed management not tied to a plan execution page

## Command Selection

| Need | Command |
| --- | --- |
| List recent executions | `tcctl plan-execution list` |
| Keep latest per plan | `tcctl plan-execution list --latest-per-plan` |
| Inspect one execution | `tcctl plan-execution get <id>` |
| Inspect latest of a plan | `tcctl plan-execution get --plan <name> --latest` |
| Wait for final result | `tcctl plan-execution wait <id>` |
| Run by plan name | `tcctl plan-execution run <plan-name> ...` |
| Run from spec file | `tcctl plan-execution run --spec-file plan.yaml` |
| Rerun an execution | `tcctl plan-execution rerun <id> ...` |
| Cancel by explicit IDs | `tcctl plan-execution cancel <id...>` |
| Cancel by selector | `tcctl plan-execution cancel --plan <name> --status PENDING --all-matched --yes` |
| Show output | `tcctl plan-execution output <id>` |
| Show cases | `tcctl plan-execution cases <id>` |
| Show history | `tcctl plan-execution history <id>` |
| Show blocked-by graph | `tcctl plan-execution blocked-by <id>` |
| Subscribe to notifications | `tcctl plan-execution subscribe <id>` |
| List case-level auto-triage details | `tcctl plan-execution triage case list <id>` |
| Show only root auto-triage cases | `tcctl plan-execution triage case list <id> --root-only` |
| Update case-level auto-triage correction | `tcctl plan-execution triage case update <case-exec-id> ...` |
| Apply one correction to the full same-root chain | `tcctl plan-execution triage case update <case-exec-id> --apply-same-root ...` |
| Operate execution testbeds | `tcctl plan-execution testbed ...` |
| Show testbed items and kubeconfig hints | `tcctl plan-execution testbed get <id> <testbed> --items` |
| Auto-get the only data plane kubeconfig | `tcctl testbed get-kubeconfig -p <id> --auto` |

## Default Workflow

### 1. Resolve the target execution

Prefer the shortest stable selector first:

```bash
tcctl plan-execution list --plan tidb_ha_dailyrun@main --latest-per-plan
tcctl plan-execution get --plan tidb_ha_dailyrun@main --latest
```

If the user already has the execution ID, use it directly:

```bash
tcctl plan-execution get 123456
```

### 2. Run or rerun

Run an existing plan by name:

```bash
tcctl plan-execution run tidb_ha_dailyrun@main \
  --resource-pool aws-default \
  --variant AWS \
  --var cluster_version=nightly \
  --wait
```

Rerun the latest failed execution of a plan:

```bash
tcctl plan-execution rerun \
  --plan tidb_ha_dailyrun@main \
  --latest \
  --only-failed
```

Advanced plan-spec flow:

```bash
tcctl plan-execution plan-spec 123456 --original > plan.yaml
tcctl plan-execution run --spec-file plan.yaml
```

### 3. Inspect detail-page actions

Summary and raw output:

```bash
tcctl plan-execution get 123456
tcctl plan-execution output 123456
tcctl plan-execution cases 123456 --status FAILURE
tcctl plan-execution history 123456
```

Blocked-by and notification watch:

```bash
tcctl plan-execution blocked-by 123456
tcctl plan-execution subscribe 123456
tcctl plan-execution subscribe 123456 --mode custom --event failed --event timeout
```

Case auto-triage:

```bash
tcctl plan-execution triage case list 123456
tcctl plan-execution triage case list 123456 --root-only
tcctl plan-execution triage case update 234567 \
  --conclusion PRODUCT \
  --failed-reason "import job failed at importing" \
  --note "manual correction from tcctl" \
  --issue-link https://github.com/pingcap/tidb/issues/12345
tcctl plan-execution triage case update 234567 \
  --conclusion PRODUCT \
  --issue-link https://github.com/pingcap/tidb/issues/12345 \
  --apply-same-root
```

Use the case-scoped commands for dashboard-style auto-triage correction, especially when the user wants to inspect or update a linked GitHub issue on a failed case execution. In `triage case update 234567 ...`, `234567` is the case-execution ID, not the plan-execution ID.

### 4. Use plan-execution-scoped testbed actions

```bash
tcctl plan-execution testbed list 123456
tcctl plan-execution testbed get 123456 tb-alpha
tcctl plan-execution testbed get 123456 tb-alpha --items
tcctl plan-execution testbed retain 123456 tb-alpha --duration 24h
tcctl plan-execution testbed collect list 123456 tb-alpha
tcctl plan-execution testbed collect create 123456 tb-alpha --timeout 30m
```

### 5. Get a data plane kubeconfig

Prefer the shortest path first:

```bash
tcctl testbed get-kubeconfig -p 123456 --auto
```

If `--auto` reports multiple kubeconfig-capable items, discover the item names from the plan-execution page flow and then retry with the explicit item:

```bash
tcctl plan-execution testbed get 123456 tb-alpha --items
tcctl testbed get-kubeconfig -p 123456 tc
```

## Operating Rules

- Use `test-infra-execution-maker` if the task is about the execution-maker parent object or attached plan list.
- Prefer `--plan <name> --latest` over asking the user for a plan execution ID.
- If the user already has the execution ID, do not force them back to names.
- When the user wants case-level issue links, conclusion, failed reason, or note from the execution detail page, prefer `tcctl plan-execution triage case ...` over the legacy manual case triage APIs.
- `triage case list` accepts a plan execution selector; `triage case update` accepts a concrete case-execution ID.
- Use `triage case list --root-only` when the user wants only root-cause cases and does not need every same-as descendant row.
- Use `triage case update --apply-same-root` when the target case is the root cause owner and the same correction should fan out through the full `A <- B <- C` chain.
- `--apply-same-root` resolves the root first, then updates the whole transitive same-root family, not just direct children.
- Keep TCMS page-owned testbed flows under `tcctl plan-execution testbed ...`.
- For a data plane kubeconfig, prefer `tcctl testbed get-kubeconfig -p <id> --auto` first.
- If `--auto` is ambiguous, use `tcctl plan-execution testbed get <id> <testbed> --items` to discover item names and the suggested explicit kubeconfig commands.
- Use `blocked-by` for the schedule graph instead of asking the user to inspect HTML.
- Use `subscribe` default mode `all` unless the user explicitly wants `ignore` or a custom event allow-list.
- Use `wait` when the user wants the command to block until completion.
- Use selector cancel only with `--all-matched --yes`.
- If TCMS still shows `INITIATING` but the RMS testbed API already has populated `items`, trust the live RMS and data plane state for root cause analysis.

## TiDB Cloud Diagnosis Fast Path

Use this when the execution is stuck in `PREPARING` and the living testbed has a `tc` item that stays not ready. The same flow applies to both `TIDBCLOUD_CLUSTER` and `TIDBCLOUD_NEXTGEN_CLUSTER`.

### 1. Confirm the stuck layer

Start from the execution page flow:

```bash
tcctl plan-execution get 123456
tcctl plan-execution blocked-by 123456
tcctl plan-execution testbed list 123456
tcctl plan-execution testbed get 123456 <testbed-name> --items
```

Interpretation:

- `blocked-by` shows no upstream dependency and execution is still `PREPARING`: this is not a scheduler graph problem.
- `sdkserver` and `toolset` are ready but `tc` is not: the bottleneck is inside the TiDB Cloud data plane resource, regardless of whether the item type is `TIDBCLOUD_CLUSTER` or `TIDBCLOUD_NEXTGEN_CLUSTER`.

### 2. Check whether this is a repeat failure

Look at recent executions of the same plan:

```bash
tcctl plan-execution list --plan <plan-name> --latest-per-plan
tcctl plan-execution get <older-exec-id>
tcctl plan-execution output <older-exec-id>
```

If older runs already failed with `resource is not ready: tc: Timeout`, treat the current execution as the same failure chain until the data plane proves otherwise.

### 3. Enter the data plane directly

Get the kubeconfig from the plan execution:

```bash
tcctl testbed get-kubeconfig -p 123456 --auto
kubectl --kubeconfig <saved-kubeconfig> config view --minify
kubectl --kubeconfig <saved-kubeconfig> get tidbclusters
kubectl --kubeconfig <saved-kubeconfig> get pods
```

The kubeconfig often uses a namespace-scoped service account. `Forbidden` on cluster-scoped list operations such as `get ns`, `get nodes`, or `get pods -A` is expected. Continue with namespace-scoped reads. This is normal for both classic and NextGen TiDB Cloud data planes.

### 4. Pull the root cause from the failing component

Once you see a `TidbCluster`, inspect its readiness reason and the broken pods:

```bash
kubectl --kubeconfig <saved-kubeconfig> describe tidbcluster <cluster-name>
kubectl --kubeconfig <saved-kubeconfig> describe pod <failing-pod>
kubectl --kubeconfig <saved-kubeconfig> logs <failing-pod> --previous
kubectl --kubeconfig <saved-kubeconfig> get events --sort-by=.lastTimestamp
```

For TiKV-led startup failures, also inspect the generated config:

```bash
kubectl --kubeconfig <saved-kubeconfig> get configmap <cluster-name>-tikv -o yaml
kubectl --kubeconfig <saved-kubeconfig> get pod <tikv-pod> -o jsonpath='{.spec.containers[0].resources.limits.memory}{"\n"}'
```

### 5. Conclusion patterns you can state directly

- `TidbCluster Ready=False` with reason `TiKVStoreNotUp`, plus TiKV pods in `CrashLoopBackOff`, means `tc` is not ready because the data plane cluster itself failed to bootstrap. This conclusion is valid for both `TIDBCLOUD_CLUSTER` and `TIDBCLOUD_NEXTGEN_CLUSTER` when they expose the same TiDB data plane objects.
- If TiKV logs contain `failed to validate config` with a concrete config/value mismatch, that mismatch is the root cause. Do not frame it as generic timeout.
- If the TiKV configmap sets `memory-usage-limit` above the pod memory limit, conclude:
  `tc` is blocked by invalid TiKV config, the `TidbCluster` cannot become ready, and the plan execution will stay `PREPARING` or later fail with `resource is not ready: tc: Timeout`.
- If older executions of the same plan already ended with the same `tc: Timeout`, call out that the new execution is reproducing an existing TiDB Cloud bootstrap issue rather than a new scheduler issue.

## Common Mistakes

- Using `tcctl execution-maker` for execution detail-page actions
- Asking for IDs first when `--plan <name> --latest` is enough
- Forgetting `--latest` when a plan has many historical executions
- Using `run --spec-file` as if it edits the original plan instead of creating a one-shot execution
- Cancelling by selector without an explicit confirmation flow
- Updating same-root descendants case by case when `--apply-same-root` can fan the same correction out from the root case
- Using `tcctl testbed get -p <id>` just to discover testbed item names for kubeconfig retrieval
- Treating cluster-scoped `kubectl` `Forbidden` responses as the root cause when the kubeconfig is namespace-scoped
- Stopping at `tc not ready` instead of entering the data plane and naming the failing component and fatal log line
