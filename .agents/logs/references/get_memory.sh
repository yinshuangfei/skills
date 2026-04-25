  for p in tc-tiflash-0 tc-tiflash-1; do
    echo "=== $p cgroup ==="
    KUBECONFIG=kubeconfig.yml kubectl -n fts-tps-8115576-1-712 exec "$p" -c tiflash -- sh -lc '
      printf "memory.current="; cat /sys/fs/cgroup/memory.current 2>/dev/null || cat /sys/fs/cgroup/memory/memory.usage_in_bytes 2>/dev/null
      printf "memory.max="; cat /sys/fs/cgroup/memory.max 2>/dev/null || cat /sys/fs/cgroup/memory/memory.limit_in_bytes 2>/dev/null
      printf "memory.events="; cat /sys/fs/cgroup/memory.events 2>/dev/null || true
      printf "memory.pressure="; cat /sys/fs/cgroup/memory.pressure 2>/dev/null || true
    '
    echo
  done

  for p in tc-tiflash-0 tc-tiflash-1; do
    echo "=== $p process ==="
    KUBECONFIG=kubeconfig.yml kubectl -n fts-tps-8115576-1-712 exec "$p" -c tiflash -- sh -lc '
      for x in /proc/[0-9]*; do
        cmd=$(tr "\0" " " < "$x/cmdline" 2>/dev/null)
        case "$cmd" in
          *tiflash*|*proxy*)
            pid=${x#/proc/}
            rss=$(awk "/VmRSS/ {print \$2\" \"\$3}" "$x/status" 2>/dev/null)
            vms=$(awk "/VmSize/ {print \$2\" \"\$3}" "$x/status" 2>/dev/null)
            th=$(awk "/Threads/ {print \$2}" "$x/status" 2>/dev/null)
            fds=$(ls "$x/fd" 2>/dev/null | wc -l | tr -d " ")
            echo "pid=$pid rss=$rss vms=$vms threads=$th fds=$fds cmd=$cmd"
            ;;
        esac
      done
    '
    echo
  done

  for p in tc-tiflash-0 tc-tiflash-1; do
    echo "=== $p meminfo ==="
    KUBECONFIG=kubeconfig.yml kubectl -n fts-tps-8115576-1-712 exec "$p" -c tiflash -- sh -lc '
      grep -E "MemTotal|MemFree|MemAvailable|Cached|Buffers|SwapTotal|SwapFree|Slab|SReclaimable|Shmem" /proc/meminfo
    '
    echo
  done
