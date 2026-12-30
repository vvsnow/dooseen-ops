# updates — 客户端自动更新分发（Velopack）

所有客户端应用共用的一个静态更新站点：Velopack 生成的索引与安装包，按应用子目录存放，由 nginx 静态分发。

## 容器与命名

| 项 | 值 |
| --- | --- |
| compose 服务 | `updates` |
| 容器名 | `updates-nginx` |
| 镜像 | `nginx:alpine` |
| 端口 | 宿主机 `127.0.0.1:8092` → 容器 `80`（只监听本机，对外由 Nginx Proxy Manager 反代暴露） |
| 数据目录 | `${OPS_DATA_DIR:-./data}:/usr/share/nginx/html:ro`（默认 `./data`；生产用 `OPS_DATA_DIR` 指向仓库外目录） |
| 网络 | `dooseen-net`（外部共享网络） |

仓库只提交 `docker-compose.yml`、`nginx/default.conf` 和本文件；发布产物放在 `data/` 里，该目录已被 `.gitignore` 忽略，不入库。

## 启动

```bash
cd updates
./up.sh          # 等价于 docker compose up -d
```

验证：

```bash
curl -i http://localhost:8092/healthz   # 固定 200 ok
curl -i http://localhost:8092/          # 站点根，目录为空时 404
```

## 站点目录约定

一个应用一个子目录，再按平台 / 渠道分：

```text
/usr/share/nginx/html/
└── <app-code>/
    └── <channel>/            # 例如 windows
        ├── releases.win.json # Velopack 索引
        └── assets/...        # 安装包与资源
```

例如 `app-soak` 的 Windows 渠道地址：`http://<host>:8092/app-soak/windows/`。

## 发布产物

把产物直接放到宿主机数据目录（默认 `./data/`）下对应位置即可，例如：

```bash
mkdir -p data/app-soak/windows
# 将 releases.win.json、安装包等复制到 data/app-soak/windows/
```

放进去立即生效，不需要重启容器。

## 缓存策略

- `*.json` / `*.yml` / `*.yaml`：`no-cache`，保证客户端每次拉到最新索引。
- 其它静态文件（安装包、资源）：`public, max-age=31536000, immutable`，按版本号区分文件名即可长期缓存。
- `/.` 开头的隐藏文件拒绝访问。

## 数据持久化

- 产物直接存在宿主机数据目录，`docker compose down`、容器重启都不会丢产物。
- 备份 / 迁移直接复制数据目录即可。

## 密钥

本服务不需要任何密码 / 密钥。
