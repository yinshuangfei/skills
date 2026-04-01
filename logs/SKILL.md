---
name: log-analyzer
description: Analyze service logs for errors, latency, and time-window-based incidents. Use when the user asks to inspect rotated logs or summarize error patterns.
---

# Log Analyzer

## When to use
Use this skill when the user wants log analysis in a time window.

## Workflow
1. 使用 how_to_read_k8s_log.md 提供的方法读取 k8s 中集群的日志，或者使用 how_to_read_local_log.md 提供的方法读取本地集群中的日志.
2. List candidate log files first.
3. Filter files by timestamp in filename.
4. Scan all files that may overlap the time window.
5. Summarize errors and latency metrics.

## Output
- Show scanned log files
- 延迟等时间信息按 avg, p50, p99 的形式输出;
- 时间信息按时间单位输出，例如 ms, s 等;
- Show results queried by user

## Resources
- references/how_to_read_k8s_log.md
- references/how_to_read_local_log.md
