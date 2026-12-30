#!/usr/bin/env bash
# 启动前置检查（供各目录 up.sh source 后调用 ensure_docker）：
#   1. 没有 docker 命令 → 执行 scripts/install-docker.sh 安装（需要 root，自动用 sudo）
#   2. docker compose 插件可用
#   3. Docker 守护进程可连接（未运行时尝试 systemctl 启动）
#   4. 共享网络 dooseen-net 存在（不存在则创建）
# 用法：source ../scripts/ensure-docker.sh && ensure_docker

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

_ensure_root() {
  if [[ "$(id -u)" -eq 0 ]]; then
    "$@"
  elif command -v sudo >/dev/null 2>&1; then
    sudo "$@"
  else
    echo "需要 root 或 sudo 才能执行：$*" >&2
    exit 1
  fi
}

ensure_docker() {
  if ! command -v docker >/dev/null 2>&1; then
    echo "未检测到 docker，执行安装脚本：$ROOT/scripts/install-docker.sh"
    _ensure_root bash "$ROOT/scripts/install-docker.sh"
    if ! command -v docker >/dev/null 2>&1; then
      echo "安装后仍未找到 docker 命令，请重新登录后再试" >&2
      exit 1
    fi
  fi

  if ! docker compose version >/dev/null 2>&1; then
    echo "未检测到 docker compose 插件，请先安装 docker-compose-plugin（或重新运行 scripts/install-docker.sh）" >&2
    exit 1
  fi

  if ! docker info >/dev/null 2>&1; then
    echo "无法连接 Docker 守护进程，尝试启动 docker 服务..."
    _ensure_root systemctl start docker 2>/dev/null || true
    if ! docker info >/dev/null 2>&1; then
      echo "仍无法连接 Docker 守护进程：请确认服务已启动，或当前用户有 docker 权限（加入 docker 组后需重新登录）" >&2
      exit 1
    fi
  fi

  if ! docker network inspect dooseen-net >/dev/null 2>&1; then
    echo "创建共享网络 dooseen-net"
    docker network create dooseen-net >/dev/null
  fi
}
