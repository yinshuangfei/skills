# Check
## Get info
Get info from local file 'output', you can get:
- All the pod info

## Check Reader

### Check mmap
Use command as fellow:

```
KUBECONFIG=kubeconfig.yml kubectl exec -it <reader-pod-name> -- cat /proc/sys/vm/max_map_count
```

Which <reader-pod-name> is the real reader pod name.
Make sure the value of command returned should great then 65530. 

## Check Meta


## Check Worker
### 检查步骤
- 1.询问 shard id，以及它所在 table 对应的 S3 目录中的最后一个文件;
- 2.根据指定的 shard 查询对应 tici.tici_shard_meta 表中的 process 进度，对比是否一致;
- 3.对比该进度;
