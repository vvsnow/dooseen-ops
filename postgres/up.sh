#!/usr/bin/env bash
# 启动共享 PostgreSQL。可重复执行：没有 .env 会先生成随机密码。
set -euo pipefail
cd "$(dirname "$0")"
source ../scripts/ensure-docker.sh
ensure_docker
if [[ ! -f .env ]]; then
  ../scripts/gen-env.sh postgres
fi
source ../scripts/prepare-data.sh
prepare_data_dir ":999"
docker compose up -d
docker compose ps
