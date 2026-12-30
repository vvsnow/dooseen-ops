# dooseen-ops — 东信运维端

独立运维仓库：所有需要运维的容器（日志、更新分发、数据库、Redis、反向代理）各自一个文件夹，宿主机 `git clone` 后 `cd` 到对应目录 `docker compose up -d`（或 `./up.sh`）即可拉起。镜像全部是官方镜像，不在本仓库构建。

## 目录

| 目录 | 容器 | 端口 | 需要密钥 |
| --- | --- | --- | --- |
| `logs/` | `logging-loki`、`logging-grafana`（两个容器一个脚本） | 0.0.0.0:3100、127.0.0.1:3000 | `GRAFANA_ADMIN_PASSWORD` |
| `updates/` | `updates-nginx` | 127.0.0.1:8092 | 无 |
| `postgres/` | `postgres` | 127.0.0.1:5432 | `POSTGRES_PASSWORD` |
| `redis/` | `redis` | 127.0.0.1:6379 | `REDIS_PASSWORD` |
| `nginx-proxy-manager/` | `nginx-proxy-manager` | 80、443、127.0.0.1:81 | `NPM_ADMIN_PASSWORD` |
| `scripts/` | `install-docker.sh`、`gen-env.sh`、`ensure-docker.sh` | — | — |

## 首次部署（宿主机）

```bash
# 1. 安装 Docker、Compose 插件，创建共享网络 dooseen-net
#    用 apt 直接配置 Docker 官方源（download.docker.com）安装；直连不畅时可用 DOCKER_REPO_URL 换镜像源
sudo ./scripts/install-docker.sh

# 2. 按需启动，每个目录独立启停
cd postgres && ./up.sh
cd ../redis && ./up.sh
cd ../logs && ./up.sh
cd ../updates && ./up.sh
cd ../nginx-proxy-manager && ./up.sh
```

每个目录的 `./up.sh` 先做 Docker 前置检查（`scripts/ensure-docker.sh` 的 `ensure_docker`）：

1. 没有 `docker` 命令 → 自动用 root / `sudo` 执行 `scripts/install-docker.sh` 安装；
2. 检查 `docker compose` 插件可用；
3. 检查 Docker 守护进程可连接（连不上时尝试 `systemctl start docker`）；
4. `dooseen-net` 网络不存在则自动创建。

检查通过后，没有 `.env` 时调用 `scripts/gen-env.sh <目录>` 从 `.env.example` 生成 `.env`（`CHANGE_ME` 替换为 `openssl rand -hex 24` 随机值，权限 600）。随后 `scripts/prepare-data.sh` 的 `prepare_data_dir` 按 `OPS_DATA_DIR` 创建数据目录并设好容器运行用户的属主（Loki 10001、Grafana 472、Postgres/Redis 999；属主已正确时跳过），然后 `docker compose up -d`。Docker 检查失败时不会生成 `.env`。也可以直接 `docker compose up -d`，但需要自己先建 `.env` 和数据目录。

## 密钥怎么处理（重点）

**一句话：密钥只存在宿主机本地 `.env` 文件里，不入库；容器启动时由 Compose 读 `.env` 注入环境变量。**

### 1. 存在哪

- 每个需要密钥的目录有一个 `.env`（`logs/.env`、`postgres/.env`、`redis/.env`、`nginx-proxy-manager/.env`），**只在宿主机上存在，不提交 git**（根 `.gitignore` 忽略 `.env`，仓库只跟踪 `.env.example` 模板）。
- `.env` 里是 `KEY=value` 形式的明文环境变量；`./up.sh` 生成的权限是 600（仅属主可读）。
- 密钥不进 `docker-compose.yml`、不进镜像、不进 git 历史。

### 2. 什么时候注入

```text
git clone → cd <目录> → ./up.sh（或 docker compose up -d）
                              │
                              ▼
docker compose 读同目录 .env → 把 ${变量} 替换进容器 environment
                              │
                              ▼
容器启动时进程从环境变量拿到值
```

- **注入时机是「容器创建/启动时」**：Compose 读取 `.env` 做变量替换，结果写进容器的环境变量（`docker inspect <容器>` 的 `Config.Env` 可见）。
- 改了 `.env` 里的密码后，必须 `docker compose up -d`（或 `./up.sh`）重建容器，新值才生效；单纯 `docker compose restart` 不会重新读 `.env`。
- 不需要密钥的服务（`updates/`）没有 `.env`，也不需要生成。

### 3. 各服务密钥的生效时机（重要区别）

| 服务 | 变量 | 生效时机 | 之后怎么改 |
| --- | --- | --- | --- |
| logs | `GRAFANA_ADMIN_PASSWORD` | 只在**首次初始化 Grafana 数据库**时写入 | 登录 Grafana 改密码，或删 `data/grafana` 重新初始化 |
| postgres | `POSTGRES_PASSWORD` | 只在**首次初始化数据目录**时写入超级用户 | `docker exec -it postgres psql -U dooseen -d dooseen` 里 `ALTER USER dooseen PASSWORD '新密码';`，同时更新 `.env` |
| redis | `REDIS_PASSWORD` | **每次容器启动**都生效（`--requirepass`） | 改 `.env` 后 `docker compose up -d` 重建容器 |
| nginx-proxy-manager | `NPM_ADMIN_PASSWORD` | 只在**数据库里还没有用户**时创建管理员 | 在 NPM 管理界面里改密码 |
| updates | — | — | — |

> 数据库类密码（Grafana、PostgreSQL、NPM）是「首次初始化时写进数据库」的，之后改 `.env` 不会自动改库里的密码；`.env` 里要同步改成同一个值，免得下次重建时对不上。

### 4. 生产建议

- 生产环境把 `.env` 里的 `OPS_DATA_DIR` 指到仓库外（如 `/srv/dooseen/ops-data/<服务>`），数据与仓库分开备份；仓库可以随时 `git pull` 而不影响数据。
- `.env` 与数据目录一起备份（`.env` 里有密码，备份介质要受控）。
- 不要把 `.env` 拷进仓库目录之外的地方再提交；仓库里永远只有 `.env.example`。

## 容器与宿主机边界

- 除 `nginx-proxy-manager` 的 80/443 和 `logs` 的 Loki `0.0.0.0:3100`（对外日志推送，无鉴权）外，所有端口都绑定 `127.0.0.1`，外部访问统一走 NPM 反代。
- 所有服务都加入共享网络 `dooseen-net`（`external: true`），容器之间用服务名互访（如 `postgres:5432`、`redis:6379`、`loki:3100`）。
- 每个目录一个 Compose 项目（`name:`），独立 `up/down`；`docker compose down` 只删本目录容器，不会删共享网络。
