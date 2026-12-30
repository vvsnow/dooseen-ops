# redis — 共享 Redis

一个容器 `redis`（`redis:8.6.10-alpine`），监听宿主机 `127.0.0.1:6379`，在 `dooseen-net` 内以 `redis:6379` 可达；开启 AOF 持久化（`--appendonly yes`）。

## 启动

```bash
cd redis
./up.sh          # 首次会生成 .env（随机密码）；之后等价于 docker compose up -d
```

其他服务连 Redis：

- 同网络容器：`redis:6379`，密码为 `REDIS_PASSWORD`
- 宿主机：`127.0.0.1:6379`
- 连接串示例：`redis://:<REDIS_PASSWORD>@redis:6379/0`

## 密钥

| 变量 | 用在哪 | 什么时候生效 |
| --- | --- | --- |
| `REDIS_PASSWORD` | 容器环境变量，启动命令用它设置 `--requirepass` | **每次容器启动时生效**；改 `.env` 后 `docker compose up -d` 重建容器即换密码 |

- 必须设置，未设置时 `docker compose up` 直接报错退出。
- 密码通过容器环境变量传入，不会写进镜像或配置文件；`docker inspect` 能看到环境变量，属于宿主机管理范围。
- `.env` 不入库，仓库只提交 `.env.example`。

## 数据目录

- 默认 `./data`，可用 `OPS_DATA_DIR` 指向仓库外。
- `./up.sh` 会自动创建数据目录并把属主设为 uid 999（直接 `docker compose up -d` 时需自行 `chown -R 999:999 ...`）。

## 停止

```bash
docker compose down      # 不删数据
```
