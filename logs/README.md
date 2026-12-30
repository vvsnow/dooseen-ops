# logs — 日志栈（Loki + Grafana）

两个容器一起启动、一起停止：`logging-loki`（3100）和 `logging-grafana`（3000）。

## 启动

```bash
cd logs
./up.sh          # 首次会生成 .env（随机 Grafana 密码）；之后等价于 docker compose up -d
```

访问：

- Grafana：`http://127.0.0.1:3000`（用户 `admin`，密码在 `logs/.env` 的 `GRAFANA_ADMIN_PASSWORD`）
- Loki：`http://127.0.0.1:3100`（本机）；对外推送地址 `http://<公网IP>:3100`（绑定 `0.0.0.0:3100`，**无鉴权**，需在云安全组放行 3100；任何能连上的人都能读/写日志，请自行控制来源）

## 密钥

| 变量 | 用在哪 | 什么时候生效 |
| --- | --- | --- |
| `GRAFANA_ADMIN_PASSWORD` | Grafana 容器环境变量 `GF_SECURITY_ADMIN_PASSWORD` | 只在**首次初始化 Grafana 数据库**时写入；之后改 `.env` 不会改已有密码，要改密码请登录 Grafana 改，或删掉 `data/grafana` 重新初始化 |

- `logs/.env` 不入库（`.gitignore` 忽略 `.env`），仓库只提交 `.env.example`。
- `.env` 缺失或没设 `GRAFANA_ADMIN_PASSWORD` 时 `docker compose up` 会直接报错退出，不会用默认密码起来。

## 数据目录

- 默认 `./data/loki`、`./data/grafana`，可用 `.env` 里的 `OPS_DATA_DIR` 指向仓库外（如 `/srv/dooseen/ops-data/logs`）。
- `./up.sh` 会自动创建 `loki`、`grafana` 子目录并把属主设为 Loki uid 10001、Grafana uid 472（直接 `docker compose up -d` 时需自行 `chown -R 10001:10001 .../loki`、`chown -R 472:472 .../grafana`）。
- 日志保留 30 天（`loki-config.yaml` 的 `retention_period: 720h`）。

## 网络

两个容器都挂在共享网络 `dooseen-net`（由 `scripts/install-docker.sh` 创建，外部网络）。Grafana 通过服务名 `loki:3100` 连 Loki；Nginx Proxy Manager 也可以把 Grafana 挂到 `dooseen-net` 后反代。

## 停止

```bash
docker compose down      # 不删数据
```
