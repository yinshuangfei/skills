---
name: tici-test
description: Generate statistics of tici test.
---

# Analyze log

## Workflow

1. Find log in directory 'log/'.
2. Analyze log content.
3. Generate statistics.

## Step 1: Find all the logs

The names are like 'freshness_result_*.log', for example 'freshness_result_20260420_134616.log'.

You should find all log files.

## Step 2: Analyze logs

The content of each line is like:

```
[2026-04-20 11:46:22] [test.hdfs_log_1876] freshness reached elapsed=17.1s baseline_row_count=49000 imported_rows=10000 visible_rows=10000 total_rows=59000
```

The explanation is as follows:

- test.hdfs_log_1876: 'test' is database name, and hdfs_log_1876 is table name.
- freshness reached elapsed=17.1s baseline_row_count=49000 imported_rows=10000 visible_rows=10000 total_rows=59000:
  - elapsed=17.1s: time elapsed during freshness wait in seconds.
  - baseline_row_count=49000: the rows already exist before freshness start.
  - imported_rows=10000: the rows will be wait at this freshness wait process.
  - visible_rows=10000: the rows we insert at this time.
  - total_rows=59000: the final rows we get at the end of freshness.

If total_rows != baseline_row_count + imported_rows, this line is invalide, record it.

If the line content format is bad, ignore it.


## Step 3: Generate statistics
The `baseline_row_count` column with the same unit of measurement (in ten thousand) is grouped together. For example, 13000 and 19344 are in one group, and 26000 and 21344 are in another.

### Generate statistics for each file and output
- The group name is `group-<num>`, where `num` is the unit of measurement, e.g., 13000. Note, it isn't group-1, group-2.

- Accumulate the `elapsed` values of entries within a group, calculate the average, and record it as `avg_elapsed`.

- Accumulate the `visible_rows` values of entries within a group, calculate the average, and record it as `avg_inserted`.

- Record the number of entries within a group, recorded as `lines`.

- The final output is categorized by file.

- Output records, in the following format (markdown table format):
  - File name
  - Head: '起始行数量级' '平均插入行数' '统计条目数' ‘平均耗时(s)’
  - group, avg_inserted, lines, avg_elapsed

### Generate statistics for Summarize and output
Summarize the statistics from all files and merge identical groups. If two groups are identical, the merging rules are as follows:

- Sum the lines of each group to get g_lines

- Calculate visible_rows * lines for each group, then sum them up. Divide the sum by g_lines, and denote it as g_avg_inserted

- Calculate elapsed * lines for each group, then sum them up. Divide the sum by g_lines, and denote it as g_avg_elapsed

- Output summarize records, in the following format (markdown table format):
  - 'Summarize'
  - Head: '起始行数量级' '平均插入行数' '统计条目数' ‘平均耗时(s)’
  - group, avg_inserted, lines, avg_elapsed 
