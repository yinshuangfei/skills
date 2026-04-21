---
name: test-infra-plan
description: Use when a user wants to browse, filter, inspect, or check execution history for existing TCMS test plans through the tcctl plan command tree, especially when the request starts from branch, taxonomy, case coverage, or partial plan-name hints instead of a known plan ID.
---

# Test Infra Plan

## Overview

Use the `tcctl plan` command tree for requests about existing TCMS test plans.

Core principle: follow the same user journey as the TCMS plan browse UI:

1. choose the branch
2. discover taxonomy filters
3. discover case coverage
4. list matching plans
5. inspect one exact plan
6. inspect execution history

Prefer natural inputs:
- exact plan name
- taxonomy `PATH`
- case coverage `PATH`

Support numeric plan IDs when the user explicitly provides an ID or when the
user is already operating by ID.

Do not use `tcctl get plan` for this skill. That is the legacy direct-fetch
path, not the browse flow this skill is for.

Prefer installed `tcctl`. If it is unavailable, fall back to:

```bash
cd tools/tcctl && go run . plan ...
```

## When To Use

- User asks to browse existing TCMS plans through the `tcctl plan` flow
- User asks for candidate `testing-type`, `customer-category`, `product-type`,
  or `case-coverage` values
- User gives only partial hints like branch, taxonomy keyword, coverage
  keyword, or plan-name keyword
- User wants exact plan details or recent execution history for an existing plan

Do not use when:

- The task is about editing plan definitions
- The task is about running or rerunning a plan
- The task is a legacy `tcctl get plan --tags|--case-tags|--status|--vars|--params`
  lookup
- The user explicitly wants the legacy `tcctl get plan` path

## Command Selection

| Need | Command |
| --- | --- |
| Discover taxonomy candidates | `tcctl plan taxonomy --branch <branch>` |
| Narrow taxonomy to one category | `tcctl plan taxonomy --branch <branch> --category <testing-type\|customer-category\|product-type>` |
| Discover case coverage candidates | `tcctl plan coverage --branch <branch> ...` |
| List matching plans | `tcctl plan list --branch <branch> ...` |
| Inspect plan by exact name | `tcctl plan inspect <plan-name>` |
| Inspect after non-`main` browse | `tcctl plan inspect <plan-id>` |
| Inspect by explicit ID | `tcctl plan inspect <plan-id>` |
| List executions after non-`main` browse | `tcctl plan executions <plan-id>` |
| List recent executions for one plan | `tcctl plan executions <plan-name\|plan-id>` |
| Get structured data for agent use | add `-o json` or `-o yaml` |

## Default Workflow

### 1. Resolve the branch and starting scope

Default `--branch` is `main`.

If the user names a branch, pass it explicitly to every browse command in the
flow. Do not let taxonomy or coverage discovery silently drift back to `main`
when the user asked for another branch.

Useful commands:

```bash
tcctl plan taxonomy --branch main
tcctl plan list --branch main --search nightly
```

### 2. Discover taxonomy before guessing paths

Use `tcctl plan taxonomy` when the user only knows a category label or partial
taxonomy keyword.

Default to all categories. Use `--category` only when the user wants to narrow
to one of:
- `testing-type`
- `customer-category`
- `product-type`

Important:
- reuse the returned `PATH` value in later filters
- do not guess from a leaf label like `Feature Test` alone when the command
  returned `Testing Type/Feature Test`
- middle nodes are valid selections, not only leaves

Useful commands:

```bash
tcctl plan taxonomy --branch main --search Feature
tcctl plan taxonomy --branch main --category testing-type --search "Feature Test"
```

### 3. Discover case coverage after taxonomy narrowing

Use `tcctl plan coverage` after applying any known taxonomy filters.

Coverage discovery is for candidate selection, not for listing plans directly.
Reuse the returned `PATH` value in `tcctl plan list`.

Preserve `untagged` when it appears. It is a valid coverage value.

Useful commands:

```bash
tcctl plan coverage \
  --branch main \
  --testing-type "Testing Type/Feature Test" \
  --search Transaction
```

### 4. List matching plans

Use `tcctl plan list` after you have enough scope to narrow the result set.

`--search` here means plan-name search, not taxonomy search.

The list output should contain plans only. Taxonomy and coverage nodes are
selectors, not result rows.

If the branch is not `main`, record the plan ID from `list` output and carry
that ID into both `inspect` and `executions`.

Useful commands:

```bash
tcctl plan list \
  --branch main \
  --search nightly \
  --testing-type "Testing Type/Feature Test" \
  --case-coverage "TiDB/Transaction"
```

### 5. Inspect one exact plan

Default to exact plan name on `main` browse flows.

If you reached the plan from a non-`main` `tcctl plan list --branch ...` result,
carry the plan ID forward into `inspect`. That command does not accept
`--branch`, so the ID is the safe follow-up key after non-`main` browsing.
Never switch back to plan name for this follow-up.

Use plan ID only when:
- the user already gives the ID
- the user explicitly wants to operate by ID
- you resolved the plan from a non-`main` list result

Inspect first with the default summary. Use structured output when the next step
needs machine-readable fields.

Useful commands:

```bash
tcctl plan inspect nightly-main
tcctl plan inspect nightly-main -o yaml
tcctl plan inspect 12345
```

### 6. Inspect execution history

Use `tcctl plan executions <plan-name|plan-id>` after resolving the exact plan.

Default behavior is browse-only history lookup. Add `--status` only when the
user wants a filtered execution state.

If the browse flow was on a non-`main` branch, use the plan ID from `list`
instead of the name for the same reason as `inspect`.
Never switch back to plan name for this follow-up.

Useful commands:

```bash
tcctl plan executions nightly-main
tcctl plan executions nightly-main --status success --count 20
```

## Operating Rules

- Prefer `tcctl plan` over legacy `tcctl get plan` for plan browse flows.
- Prefer exact plan name over plan ID unless the user explicitly gives an ID.
- After non-`main` `list` results, prefer the returned plan ID for `inspect`
  and `executions`.
- Treat the non-`main` `list` result as the handoff point: once selected, keep
  using that plan ID for the rest of the browse flow.
- On non-`main` browse flows, never pass plan name to `inspect` or
  `executions`.
- Prefer taxonomy and coverage discovery over guessing filter paths.
- Reuse returned `PATH` values, not raw leaf labels.
- Keep branch handling consistent across `taxonomy`, `coverage`, and `list`.
- Use `-o json` or `-o yaml` when the result will be consumed by another agent
  step.
- If exact name resolution fails, fall back to `tcctl plan list --search ...`
  and report what you used to look it up.
- `taxonomy --search` and `coverage --search` filter candidate values. `list
  --search` filters plan names.
- Use `inspect` for full plan details and `executions` for run history. Do not
  expect `list` to replace them.

## Common Mistakes

- Starting with `tcctl get plan` instead of the `tcctl plan` browse flow
- Forgetting `--branch` on `taxonomy` or `coverage`, then mixing candidates from
  `main` with another branch
- Reusing `Feature Test` instead of the returned taxonomy `PATH`
- Jumping straight to plan ID on `main` browse flows when an exact plan name is
  available
- Switching back from the non-`main` `list` result to plan name for
  `inspect` or `executions`
- Treating taxonomy or coverage discovery as if it returned plans
- Using `list --search` when the real need is taxonomy or coverage candidate
  discovery

## Quick Response Patterns

If the user says "show candidate testing types for main":

1. run `tcctl plan taxonomy --branch main --category testing-type`
2. refine with `--search` if the result is too large

If the user says "I know the branch and rough coverage, find the plan":

1. run `tcctl plan taxonomy` if taxonomy paths are incomplete
2. run `tcctl plan coverage` with known taxonomy filters
3. run `tcctl plan list`
4. on `main`, run `tcctl plan inspect <exact-plan-name>`
5. on non-`main`, copy the selected `ID` from `list`
6. on non-`main`, run `tcctl plan inspect <plan-id>`
7. on non-`main`, run `tcctl plan executions <plan-id>`

If the user says "show recent runs of plan X":

1. on `main`, use the exact plan name if available
2. if not exact, resolve it with `tcctl plan list --search ...`
3. on non-`main`, use the plan ID from `tcctl plan list --branch ...`
4. run `tcctl plan executions <exact-plan-name|plan-id>`
