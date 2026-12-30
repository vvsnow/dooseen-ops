#!/usr/bin/env bash
# 为某个服务目录生成 .env：从 .env.example 复制，把每个 CHANGE_ME 替换成随机密码。
# 用法：scripts/gen-env.sh <目录>   例如：scripts/gen-env.sh logs
# 已存在 .env 时不覆盖，避免把正在使用的密码冲掉。
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
dir="${1:?用法: $0 <目录>（logs / postgres / redis / nginx-proxy-manager）}"
target="$ROOT/$dir"
example="$target/.env.example"
env="$target/.env"

[[ -d "$target" ]] || { echo "目录不存在：$target" >&2; exit 1; }
[[ -f "$example" ]] || { echo "缺少模板：$example" >&2; exit 1; }
if [[ -f "$env" ]]; then
  echo "$env 已存在，不覆盖"
  exit 0
fi

rand() {
  if command -v openssl >/dev/null 2>&1; then
    openssl rand -hex 24
  else
    head -c 24 /dev/urandom | od -An -tx1 | tr -d ' \n'
  fi
}

tmp="$(mktemp)"
while IFS= read -r line || [[ -n "$line" ]]; do
  while [[ "$line" == *CHANGE_ME* ]]; do
    line="${line/CHANGE_ME/$(rand)}"
  done
  printf '%s\n' "$line" >> "$tmp"
done < "$example"

mv "$tmp" "$env"
chmod 600 "$env"
echo "已生成 $env（权限 600），请查看并妥善保存密码：cat $env"
