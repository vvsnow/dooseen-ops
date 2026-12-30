#!/usr/bin/env bash
# 启动客户端更新分发站点（nginx 静态源）。
set -euo pipefail
cd "$(dirname "$0")"
source ../scripts/ensure-docker.sh
ensure_docker
docker compose up -d
docker compose ps
