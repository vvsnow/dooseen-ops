# nginx-proxy-manager — 反向代理与 HTTPS

容器 `nginx-proxy-manager`（`jc21/nginx-proxy-manager:2.17.1`）：

- `80`、`443`：对外提供 HTTP/HTTPS（反向代理入口，绑定所有网卡）
- `127.0.0.1:81`：管理界面（只监听本机，建议通过 SSH 隧道访问：`ssh -L 8181:127.0.0.1:81 <host>` 后浏览器打开 `http://127.0.0.1:8181`）
- 共享网络 `dooseen-net`：可以反代同一网络里的容器（如 `logging-grafana:3000`、`updates-nginx:80`），在 NPM 里填服务名即可

## 启动

```bash
cd nginx-proxy-manager
./up.sh          # 首次会生成 .env（随机管理员密码）；之后等价于 docker compose up -d
```

## 密钥

| 变量 | 用在哪 | 什么时候生效 |
| --- | --- | --- |
| `NPM_ADMIN_EMAIL` / `NPM_ADMIN_PASSWORD` | 容器环境变量 `INITIAL_ADMIN_EMAIL` / `INITIAL_ADMIN_PASSWORD` | **只在数据库里还没有用户时**（首次初始化）创建管理员。之后改 `.env` 不会改已有密码；改密码请在管理界面里改 |
| 证书（Let's Encrypt） | 存放在 `data/letsencrypt` | 首次申请证书时由 NPM 写入；备份数据目录时一并备份 |

- `NPM_ADMIN_PASSWORD` 必须设置，未设置时 `docker compose up` 直接报错退出。
- 不设置这两个变量时，NPM 会进入首次访问的「创建管理员」向导；本项目要求显式设置，避免部署后暴露一个未设密码的管理入口。
- `.env` 不入库，仓库只提交 `.env.example`。

## 数据目录

- 默认 `./data`（`/data`）和 `./data/letsencrypt`（`/etc/letsencrypt`），可用 `OPS_DATA_DIR` 指向仓库外（如 `/srv/dooseen/ops-data/nginx-proxy-manager`）。
- 容器内以 root（uid 0）运行，`./up.sh` 会自动创建数据目录并保持属主为 root。

## 端口占用

`80`、`443` 是宿主机全局端口，同一台机器上不要同时运行其他占用 80/443 的 Web 服务器。

## 停止

```bash
docker compose down      # 不删数据
```
