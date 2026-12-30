# postgres — 共享 PostgreSQL 实例

一个容器 `postgres`（`postgres:18`），监听宿主机 `127.0.0.1:5432`，同时在共享网络 `dooseen-net` 内以 `postgres:5432` 可达。

## 启动

```bash
cd postgres
./up.sh          # 首次会生成 .env（随机密码）；之后等价于 docker compose up -d
```

其他服务连库：

- 同网络（`dooseen-net`）的容器：`Host=postgres;Port=5432;Database=dooseen;Username=dooseen;Password=<POSTGRES_PASSWORD>`
- 宿主机上：`127.0.0.1:5432`

## 密钥

| 变量 | 用在哪 | 什么时候生效 |
| --- | --- | --- |
| `POSTGRES_PASSWORD` | 容器环境变量，官方 entrypoint 用它初始化超级用户密码 | **只在数据目录第一次初始化时生效**（`data/` 为空）。之后改 `.env` 不会改数据库里的密码，要在库里改（`ALTER USER dooseen PASSWORD '新密码';`）或删掉数据目录重新初始化 |

- 必须设置，未设置时 `docker compose up` 直接报错退出。
- 密码同时会出现在 `docker inspect postgres` 的 `Config.Env` 里；能执行 `docker` 命令的人本来就能看容器，按宿主机权限管理即可。
- `.env` 不入库，仓库只提交 `.env.example`。

## 数据目录

- 默认 `./data`，可用 `OPS_DATA_DIR` 指向仓库外（如 `/srv/dooseen/ops-data/postgres`）。
- `postgres:18` 的 PGDATA 是 `/var/lib/postgresql/18/docker`，所以挂载点是 `/var/lib/postgresql`。
- `./up.sh` 会自动创建数据目录并把属主设为 uid 999（直接 `docker compose up -d` 时需自行 `chown -R 999:999 ...`）。

## 多库 / 多用户

默认只有一个库、一个用户。多个应用共用一个实例时，进容器用 `psql` 建库建用户：

```bash
docker exec -it postgres psql -U dooseen -d dooseen
CREATE DATABASE backend OWNER dooseen;
```

## 停止

```bash
docker compose down      # 不删数据
```
