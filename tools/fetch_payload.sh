#!/bin/bash
# 在服务器上抓取 FullWinRT 离线载荷（可重复执行；已完整的不再下载）
# 清单格式：文件名 <TAB> URL <TAB> 精确字节数
# 用法: fetch_payload.sh <清单.tsv> <输出目录> [并发数]
#
# 注意：服务器 curl 是 7.61.1，没有 --retry-all-errors（7.71 才有），
# 而 --retry 默认不重试 (56) SSL_ERROR_SYSCALL 这类链路重置，
# 因此重试必须在 bash 层做，不能依赖 curl。
set -u
LIST="$1"
OUT="$2"
PAR="${3:-6}"
MAXTRY="${4:-15}"
mkdir -p "$OUT"

fetch_one() {
  local name="$1" url="$2" want="$3"
  local dst="$OUT/$name" have try=0
  while :; do
    try=$(( try + 1 ))
    have=0
    [ -f "$dst" ] && have=$(stat -c%s "$dst" 2>/dev/null || echo 0)

    if [ "$have" = "$want" ]; then
      echo "$(date +%H:%M:%S) OK   $name $(( have / 1048576 ))MB (尝试 $try)"
      return 0
    fi
    if [ "$have" -gt "$want" ]; then
      echo "$(date +%H:%M:%S) OVER $name 现有 $have > 期望 $want，删除重下"
      rm -f "$dst"
      have=0
    fi
    if [ "$try" -gt "$MAXTRY" ]; then
      echo "$(date +%H:%M:%S) FAIL $name 已达 $MAXTRY 次，现有 $have / 期望 $want  ($url)"
      return 1
    fi

    [ "$have" -gt 0 ] && echo "$(date +%H:%M:%S) RESUME $name 第$try次 从 $(( have / 1048576 ))MB 续传"
    # -C - 断点续传；失败（含链路重置）就回到循环再试，最多 MAXTRY 次
    curl -fsSL -C - --connect-timeout 30 --max-time 3600 -o "$dst" "$url" || sleep 5
  done
}

for pass in 1 2 3; do
  echo "$(date +%H:%M:%S) ---- 第 $pass 轮 ----"
  while IFS=$'\t' read -r name url want; do
    [ -z "${name:-}" ] && continue
    fetch_one "$name" "$url" "$want" &
    while [ "$(jobs -rp | wc -l)" -ge "$PAR" ]; do sleep 2; done
  done < "$LIST"
  wait
done

echo "$(date +%H:%M:%S) ==== 全部结束 ===="
du -sh "$OUT"
echo "文件数: $(ls -1 "$OUT" | wc -l)"
