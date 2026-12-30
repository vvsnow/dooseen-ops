#!/usr/bin/env bash
# 在宿主机上安装 Docker Engine + Compose 插件，并创建共享网络 dooseen-net。
# 用法：sudo ./scripts/install-docker.sh
set -euo pipefail

if [[ "$(id -u)" -ne 0 ]]; then
  echo "请用 root 或 sudo 运行：sudo $0" >&2
  exit 1
fi

if command -v docker >/dev/null 2>&1; then
  echo "Docker 已安装：$(docker --version)"
else
  # 用 apt 直接配置 Docker 官方源（download.docker.com）；国内机器可设 DOCKER_REPO_URL 换镜像源
  # 国内链路偶发 Connection reset：下载密钥重试多次，apt 本身也带重试
  repo_url="${DOCKER_REPO_URL:-https://download.docker.com/linux}"
  retries="${DOCKER_RETRIES:-5}"
  distro="$(. /etc/os-release && echo "${ID:-ubuntu}")"
  codename="$(. /etc/os-release && echo "${VERSION_CODENAME:-$(lsb_release -cs 2>/dev/null || echo noble)}")"
  echo "开始安装 Docker（Docker 官方源：$repo_url/$distro）..."
  export DEBIAN_FRONTEND=noninteractive
  apt-get -qq -o Acquire::Retries=3 update
  apt-get -qq -o Acquire::Retries=3 install -y ca-certificates curl gnupg
  install -m 0755 -d /etc/apt/keyrings

  key_url="$repo_url/$distro/gpg"
  key_tmp="$(mktemp)"
  ok=0
  for i in $(seq 1 "$retries"); do
    if curl -fsSL --connect-timeout 10 -o "$key_tmp" "$key_url" && [[ -s "$key_tmp" ]]; then
      ok=1
      break
    fi
    echo "下载 GPG 密钥失败（第 $i/$retries 次），重试..."
    sleep 2
  done
  if [[ "$ok" -ne 1 ]]; then
    rm -f "$key_tmp"
    echo "无法从 $key_url 下载 GPG 密钥，请检查网络或设置 DOCKER_REPO_URL 换镜像源" >&2
    exit 1
  fi
  gpg --dearmor --yes -o /etc/apt/keyrings/docker.gpg "$key_tmp"
  rm -f "$key_tmp"
  chmod a+r /etc/apt/keyrings/docker.gpg
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] $repo_url/$distro $codename stable" \
    > /etc/apt/sources.list.d/docker.list
  apt-get -qq -o Acquire::Retries=3 update
  apt-get -qq -o Acquire::Retries=3 install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
fi

systemctl enable --now docker 2>/dev/null || true

# 把执行 sudo 的普通用户加入 docker 组，重新登录后免 sudo
if [[ -n "${SUDO_USER:-}" && "${SUDO_USER}" != "root" ]]; then
  if id -nG "$SUDO_USER" | grep -qw docker; then
    echo "$SUDO_USER 已在 docker 组"
  else
    usermod -aG docker "$SUDO_USER"
    echo "已把 $SUDO_USER 加入 docker 组，重新登录后生效"
  fi
fi

if docker compose version >/dev/null 2>&1; then
  echo "Docker Compose：$(docker compose version)"
else
  echo "未检测到 docker compose 插件，请先安装 docker-compose-plugin" >&2
  exit 1
fi

# 共享网络：所有服务都通过它互相访问（NPM 反代 logs/updates、应用连共享 PG/Redis）
if docker network inspect dooseen-net >/dev/null 2>&1; then
  echo "共享网络 dooseen-net 已存在"
else
  docker network create dooseen-net
  echo "已创建共享网络 dooseen-net"
fi

echo "完成。下一步：git clone 本仓库后 cd 到对应目录执行 ./up.sh"
