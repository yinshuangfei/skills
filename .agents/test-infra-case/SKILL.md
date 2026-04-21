---
name: test-infra-case
description: Use when a user wants to browse or inspect TCMS cases through the tcctl case command tree, especially when matching the dashboard/cases navigation flow with `tcctl case list --tag` and `tcctl case get`, without delete operations.
---

# Test Infra Case

## Overview

Use the `tcctl case` command tree for requests about browsing cases in TCMS.

Core principle: follow the same user journey as the TCMS `dashboard/cases` page:

1. start from the root case taxonomy
2. inspect child tags and cases in the current scope
3. drill down with a single tag path
4. inspect an exact case by name or ID

Prefer user-friendly inputs:
- case tag path, for example `TiDB/Transaction`
- case name

Support case IDs when the user explicitly provides an ID.

Do not use delete operations in this skill.

Prefer installed `tcctl`. If it is unavailable, fall back to:

```bash
go run ./tools/tcctl ...
```

## When To Use

- User asks for the CLI equivalent of browsing `dashboard/cases`
- User wants to browse cases by taxonomy tag
- User wants to inspect `untagged` cases
- User wants to drill down through case tags and then inspect a specific case

Do not use when:

- The task is about editing or deleting cases
- The task is about syncing case tag v2 data instead of browsing it
- The user explicitly wants the legacy flat tag filter semantics of `tcctl case get --tags`

## Command Selection

| Need | Command |
| --- | --- |
| Browse the root scope | `tcctl case list` |
| Browse a tag scope | `tcctl case list --tag <tag-path>` |
| Search within a tag scope | `tcctl case list --tag <tag-path> --search <keyword>` |
| Inspect untagged cases | `tcctl case list --tag untagged` |
| Inspect one case | `tcctl case get <case-id-or-name>` |

## Default Workflow

### 1. Start from the root scope

Use `tcctl case list` first unless the user already gave a specific tag path.

```bash
tcctl case list
```

Read both sections from the output:

- `Children` shows the next tag scopes you can drill into
- `Cases` shows the cases already visible in the current scope

### 2. Drill down with `--tag`

Use exactly one tag path at a time.

```bash
tcctl case list --tag TiDB
tcctl case list --tag TiDB/Transaction
tcctl case list --tag untagged
```

Treat `untagged` as a special path for cases that do not have case tag v2 rows.

### 3. Search only inside the current scope

When the user wants to narrow by case name, keep the current tag scope and add `--search`.

```bash
tcctl case list --tag TiDB/Transaction --search gc
```

Do not guess child tags. Use the `Children` section from the previous command.

### 4. Use `case get` for exact details

After the target case is identified, switch to `tcctl case get`.

```bash
tcctl case get txn-gc
tcctl case get 101
```

## Operating Rules

- Prefer `tcctl case list` over `tcctl case get --tags` when the user is following the `dashboard/cases` browsing flow.
- Treat `--tag` as one taxonomy path, not a comma-separated tag list.
- Keep drilling down with the full child tag path shown by `Children`.
- Use `tcctl case get` only when the target case is already known.
- Do not use delete operations in this skill.

## Common Mistakes

- Using `tcctl case get --tags` as if it were the same as `dashboard/cases` browsing
- Guessing a nested tag path instead of reading it from `Children`
- Treating `--tag` like a multi-select filter
- Trying to delete cases from this skill

## Quick Response Patterns

If the user says “show me cases like dashboard/cases”:

1. run `tcctl case list`
2. inspect `Children` and `Cases`
3. drill down with `--tag` as needed

If the user says “show me untagged cases”:

1. run `tcctl case list --tag untagged`

If the user says “find cases under TiDB/Transaction with gc in the name”:

1. run `tcctl case list --tag TiDB/Transaction --search gc`
2. use `tcctl case get` if exact case details are needed
