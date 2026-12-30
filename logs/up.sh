#!/usr/bin/env bash
# 启动日志栈（Loki + Grafana）。可重复执行：没有 .env 会先生成随机密码。
set -euo pipefail
cd "$(dirname "$0")"
source ../scripts/ensure-docker.sh
ensure_docker
if [[ ! -f .env ]]; then
  ../scripts/gen-env.sh logs
fi
source ../scripts/prepare-data.sh
prepare_data_dir "loki:10001" "grafana:472"
docker compose up -d
docker compose ps
