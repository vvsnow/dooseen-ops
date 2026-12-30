#!/usr/bin/env bash
# 启动 Nginx Proxy Manager。可重复执行：没有 .env 会先生成随机管理员密码。
set -euo pipefail
cd "$(dirname "$0")"
source ../scripts/ensure-docker.sh
ensure_docker
if [[ ! -f .env ]]; then
  ../scripts/gen-env.sh nginx-proxy-manager
fi
source ../scripts/prepare-data.sh
prepare_data_dir ":0"
docker compose up -d
docker compose ps
