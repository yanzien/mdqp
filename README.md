# mdqp — Markdown 云剪贴板

> 粘上就走，拿链接就能分享。不登录也能用，登录后不限量且只有你能改自己的内容。

线上地址：<https://mdqp.pages.dev>

用 Cloudflare Pages + D1 + KV 跑的单 Worker 应用，前端是原生 SPA（无框架、无构建），登录走 cpoauth OAuth 2.0。

---

## 能做什么

- **免登录可用**：游客直接新建，最多 5 个，且这些剪贴板默认任何人可编辑。
- **登录用户**：cpoauth 登录，自己的剪贴板不限量、随时改；每天新建 5 个 / 每月 50 个。
- **Markdown 原生**：实时预览，支持标题 / 列表 / 代码 / 表格 / 引用，带语法高亮和目录大纲。
- **双主题**：浅色 / 深色一键切换，记住偏好。
- **单篇增强**：定时过期、阅读次数上限、访问密码、自定义短链、`/raw/<id>` 原文直链。
- **单人每日阅读上限**：全站开关 + 单篇开关，VIP / 管理员豁免。
- **互动**：评论（Markdown + @用户）、单聊 / 群聊、公告置顶。
- **VIP 与邀请**：专属标识、字数豁免；邀请码好友注册双方得奖励。
- **快捷建站（qsites）**：普通用户可建 3 个静态站，文件存 KV，独立域名 `qsites.pages.dev`。
- **管理后台**：封禁 / 删号、改限额、授权功能、设 VIP、授予管理员、站点管控、配额刹车、开发者重置密码。

完整功能与规则见 [`docs/help.md`](docs/help.md)。版本变动见 [`CHANGELOG.md`](CHANGELOG.md)。

---

## 技术栈

| 层 | 方案 |
|---|---|
| 前端 | 原生 HTML / CSS / JS，原生 SPA（`showView` + `data-link` + `pushState`），无构建 |
| 后端 | 单个 Cloudflare Worker，Hono 路由，入口 `src/worker.js` |
| 数据库 | Cloudflare D1（SQLite） |
| 文件存储 | Cloudflare KV（用户站点、缓存、配额计数） |
| 身份 | cpoauth OAuth 2.0（Authorization Code + PKCE），另有密码登录兜底 |
| 部署 | Cloudflare Pages，`pages-build/` 里是构建产物 + `_worker.js` |

本机无需装全局工具，依赖都锁在 `node_modules/`，Node 用 20+（当前开发用 22）。

---

## 本地开发

```bash
npm install
npm run db:init:local     # 首次：初始化本地 D1（.wrangler/ 下）
npm run dev               # 先构建 pages-build，再起 Pages 本地服务
```

打开 <http://localhost:8788>（`wrangler pages dev` 默认端口，可用 `--port` 改）。

本地测试接口（另开一个终端，需 dev 已启动）：

```bash
npm run test:local        # 游客创建 / 限额 / 协作 / 密码 / 短链 / 鉴权等核心逻辑
```

说明：

- 游客身份靠请求头 `X-Guest-Id` 区分，浏览器端用 localStorage 生成固定 UUID。
- 本地 OAuth 回调需要在 cpoauth 后台配置，且回调地址一旦建应用就不能改。省事的做法是**本地不测 OAuth**，直接访问线上站测登录；详见下方「OAuth 回调」。
- 改前端样式 / 脚本后要重新 `npm run build`，`wrangler pages dev` 不会自动打包 worker。

---

## 发布

日常发布按这个顺序，脚本都在 `package.json` 里：

```bash
npm run docs:sync         # 把 CHANGELOG.md → app.js，docs/help.md → D1 的 pages.help
npm run build             # 打包 src/worker.js → pages-build/_worker.js，复制 public/
npm run deploy:prod       # 部署到生产项目 mdqp，必须带 --skip-caching
```

`docs:sync` / `docs:check` 都要 Cloudflare 凭证（要读写 D1），没配 token 会直接报错。只有改了 CHANGELOG 或 `docs/help.md` 时才必须跑；纯前端样式改动只需 `build` + `deploy:prod`。

几点必须知道：

- **必须先 `npm run build` 再部署**。`pages-build/` 是产物目录，`build` 会先清空它再重新生成。
- **部署命令要带 `--skip-caching`**，否则 Pages 可能发旧版本。`deploy:prod` 已经带上。
- `docs:sync` 里的帮助页写 D1 需要 Cloudflare 凭证（见下）；只有改了 `docs/help.md` 才必须跑它。更新日志同步是纯本地文件写入，不需要凭证。
- `docs:sync` 打印「已是最新无需写入」**不一定可信**，直接用 `grep` 查 `public/app.js` 和 D1 确认。
- 加新数据库列必须先跑迁移再部署，否则 worker 查列会 500。

文档自检（可选，同样要凭证）：

```bash
npm run docs:check        # 检查 CHANGELOG / help 是否落后，没同步则退出码 1
```

部署后冒烟检查（只读，25 项，失败退出码 1，不需要凭证）：

```bash
npm run smoke                                  # 检查生产站
node scripts/smoke.mjs https://xxx.pages.dev     # 检查指定预览地址
```

---

## Cloudflare 凭证

本项目部署与 D1 操作用 Cloudflare API Token，**不要写进任何文件或 git**。

脚本从环境变量 `CLOUDFLARE_API_TOKEN` 读取。本机把 token 存在 Windows 凭证管理器里，用的时候取出来注入环境变量，不落盘：

```bash
TOKEN=$(printf 'protocol=https\nhost=cloudflare.com\nusername=mdqp-deploy\n\n' \
  | git credential fill 2>/dev/null | grep '^password=' | sed 's/^password=//')
CLOUDFLARE_API_TOKEN="$TOKEN" npm run deploy:prod
```

注意：

- 没有 `user:read` 权限的 token，`/user/tokens/verify` 会报 `Invalid API Token`，但 D1 和 Pages 完全能用。别拿 verify 判断 token 死活，直接跑 `npm run deploy:prod` 试。
- 部署成功后 Cloudflare 会轮转作废 wrangler 配置里缓存的 token，之后直接 curl API 会报 `code:10000`。需要 API 操作要么放部署前做，要么重新授权。
- cpoauth 的 Client ID / Secret 是 Worker Secret，用 `wrangler pages secret put` 注入，绝不写进代码或本文件。

---

## 首次从零搭建

上面的命令假设项目已存在。换账号或全新部署时，按这个顺序来：

1. `npm install`
2. `npm run db:create` — 创建 D1，把输出的 `database_id` 填进 `wrangler.toml` 的 `[[d1_databases]]`。
   `wrangler.toml` 里 D1 / KV 的真实 ID 已经在文件里，换新账号要换。
3. `npm run db:init:remote` — 初始化远程 D1。
   ⚠️ `database_init.sql` 是基础表，历史新增的列靠 `migrate_*.sql` / `migrations/` 补。全新库要建到最新，用 `npm run db:schema:gen` 生成合并 schema 再导入，别只跑 `database_init.sql` 就以为完事。
4. 在 Cloudflare Pages 建项目 `mdqp`，绑定 D1 `db` 与 KV `SITE_KV`（名字要和 `wrangler.toml` 一致）。
5. 注入 cpoauth 两个 secret：`wrangler pages secret put CPOAUTH_CLIENT_ID --project-name mdqp`、`CPOAUTH_CLIENT_SECRET` 同理。
6. `npm run build && npm run deploy:prod`。
7. 在 cpoauth 后台配回调地址（见下）。

### OAuth 回调

cpoauth 建应用后 Redirect URI 不能改。每个稳定地址只建一次应用：

- 线上：`https://mdqp.pages.dev/api/auth/callback`
- 想用自定义域名，再单独建一个应用填那个域名的回调。

不设 `CPOAUTH_REDIRECT_URI` 时代码自动用「当前访问域名 + `/api/auth/callback`」，本地和线上通吃。回调不匹配时登录会跳回首页并报 `token_failed / redirect_uri`。

---

## 目录结构

```
mdqp/
├── wrangler.toml            # Pages 配置：产物目录、D1 / KV 绑定
├── wrangler.test.toml       # 测试站配置（独立 D1 / KV）
├── package.json             # 依赖与脚本
├── database_init.sql        # 基础建表（需配合 migrate_*.sql）
├── migrate_*.sql            # 历次结构迁移
├── migrations/              # 按版本归档的迁移
├── CHANGELOG.md             # 版本变动（面向用户）
├── DESIGN.md                # 设计说明书（改 UI 前先读）
├── src/
│   ├── worker.js            # 主入口：Hono 路由 / 权限 / SPA 回退
│   ├── auth.js              # JWT + 密码哈希
│   └── oauth.js             # cpoauth 登录回调（PKCE + state）
├── public/                  # 前端静态资源（无构建，直接拷贝）
│   ├── index.html           # SPA 外壳
│   ├── app.js               # 路由 / CRUD / 编辑器 / 管理页
│   ├── style.css            # 基础样式
│   ├── redesign.css         # 改版覆盖
│   ├── responsive.css       # 全端适配
│   ├── polish.css           # 视觉收口（去 AI 味 / 行楷标题）
│   └── vendor/              # 本地第三方库（不用 CDN）
├── scripts/
│   ├── build-pages.mjs      # 构建产物
│   ├── sync-docs.mjs        # CHANGELOG / help 同步
│   ├── smoke.mjs            # 线上冒烟检查
│   ├── gen-test-schema.mjs  # 生成合并后的建库 schema
│   └── sync-github.mjs      # 源码同步到 GitHub
├── docs/                    # help / about / roadmap 等
└── pages-build/             # 构建产物（gitignore，别手改）
```

---

## 已知约束

- 免费版 D1 每天 5M 行读配额，耗尽后所有 SELECT 接口 500（`/api/health` 不受影响）。后台有 80% 自动刹车，写 KV 关掉聊天入口。
- 站点配置有 300s KV 缓存，改 `site_settings` 后要删 `cache:site_config` 才立即生效。
- 前端第三方依赖全部本地放在 `public/vendor/`，不要改成 CDN（会被墙导致白屏）。
- 删用户数据要二次确认，D1 自带 30 天 Time Travel。

本作品为个人项目，仅供学习与交流。
