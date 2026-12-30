#!/usr/bin/env bash
# 启动前创建数据目录，并按容器内运行用户的 uid 设置属主。
# 由各目录 up.sh 在 docker compose up 之前 source 并调用：
#   prepare_data_dir "loki:10001" "grafana:472"     # 子目录:uid
#   prepare_data_dir ":999"                          # 空子目录 = OPS_DATA_DIR 本身

prepare_data_dir() {
  local base="./data" val
  if [[ -f .env ]]; then
    val="$(grep -E '^OPS_DATA_DIR=' .env | tail -n 1 | cut -d= -f2- | tr -d "\"'\r" || true)"
    [[ -n "$val" ]] && base="$val"
  fi

  local spec sub uid path
  for spec in "$@"; do
    sub="${spec%:*}"
    uid="${spec##*:}"
    if [[ -z "$sub" ]]; then
      path="$base"
    else
      path="$base/$sub"
    fi
    mkdir -p "$path"
    # 属主已经正确就跳过，避免每次递归 chown 大数据目录
    if [[ "$(stat -c %u "$path")" == "$uid" ]]; then
      continue
    fi
    if [[ "$(id -u)" -eq 0 ]]; then
      chown -R "$uid:$uid" "$path"
    elif command -v sudo >/dev/null 2>&1; then
      sudo chown -R "$uid:$uid" "$path"
    else
      echo "无权修改 $path 的属主（需要 root 或 sudo）" >&2
      exit 1
    fi
    echo "已设置 $path 属主为 $uid:$uid"
  done
}
