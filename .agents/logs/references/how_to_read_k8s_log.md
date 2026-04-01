# 日志操作说明
- 执行 KUBECONFIG=kubeconfig.yml kubectl get pods 可以查看所有 pod;
- 我们关心所有的 tici-worker, tiflash 和 tici-meta;
- 日志的内容可以通过 kubectl 获取，为了高效，尽量不要选择用 cat 的方式获取，用 grep|egrep 等方式；
- 这里以 cat 获取日志举例：执行 KUBECONFIG=kubeconfig.yml kubectl exec -it tici-worker-0 -- cat /data/tici-worker.log 可以读取 worker pod 里面的日志;

## 日志位置
- tici-worker* 的日志位于 /data/tici-worker.log;
- tici-meta 的日志位于 /data/tici-meta.log;
- tiflash-* 的日志位于 /data0/tici_searchlib.log

## tidb 其他日志(按需使用)
- tidb 的 pod 名字格式为: tc-tidb-*
- tc-tidb-* 的日志位于 /var/lib/tidb/log/tidb.log


# 时间窗口
- 时间窗口范围: 待用户指定;


# 轮转日志文件
- 日志可能有轮转；
- 轮转日志文件以时间戳命名，从文件名可以判断时间范围，从而根据时间窗口范围过滤不需要扫描的文件；
- 轮转日志命名规则：例如轮转文件的名称为 tici-worker_2026-02-26_15-54-01.log.gz，其中 2026-02-26 为年月日，15-54-01 为时分秒；
- 先浏览日志文件的名称，若时间范围在窗口内，再把时间窗口内可能覆盖指定范围的这些轮转文件也一起扫描并汇总;否则不扫描轮转文件；
- 扫描的日志内容要尽可能准确，可能在多个日志文件中；
- 抓取覆盖时间窗口的全量数据；


# role
## worker
- 包含 submit, upload, commit_ms 的值;
- 包含 submit 过程中，frag 的个数，大小等信息；
- 包含 submit count 的信息;
- 包含 fragment 的类型（Some, None）、数目、size 的分布, 占比；
- 包含 shard_dispatch 的时间消耗；
- 包含 import write 的 build 情况信息；
- 包含 meta 回复的心跳信息；


## meta
- 包含 compaction, split, warmup 等 shard 变迁的指标信息；
- 包含 Import into 的分配信息；
- 包含 Worker add_shard 的信息；
- 包含 Reader cache 分布的信息；
- 包含 Worker 和 Reader 的主动发送的心跳信息；


## tiflash
- tiflash 的日志也成为 reader 日志；
- 包含 warmup 下载情况的详细信息；
- 包含 query 信息和查询结果的信息；
- 包含 meta 回复的心跳信息；
