# SillyTavern Installation

一个面向 Android Termux 的 SillyTavern（酒馆）安装与管理脚本。

本项目不是 SillyTavern 本体，而是一个交互式 Bash 管理面板，用于在 Termux 中准备运行环境、安装和更新 SillyTavern，并提供配置、插件、备份和卸载功能。

## 功能概览

- 检查是否运行在 Termux 环境。
- 请求访问 Android 共享存储。
- 更新 Termux 软件包，并配置清华 Termux 镜像源。
- 安装 Git、curl、Node.js LTS（失败时回退到普通 Node.js）。
- 配置 npm 镜像源 `https://registry.npmmirror.com`。
- 从官方 SillyTavern GitHub 仓库选择发行版本并浅克隆到 `~/SillyTavern`。
- 安装生产环境 npm 依赖。
- 启动、更新 SillyTavern。
- 修改局域网监听、用户账户、白名单和 Node.js 内存设置。
- 安装或更新若干第三方扩展。
- 备份酒馆数据或完整目录，恢复 ZIP 备份，以及删除酒馆目录。
- 可选地在 Termux 启动时自动进入管理面板。

## 目录结构

```text
.
├── install.sh             # 首次安装脚本，并配置 Termux 启动入口
├── st_termux_main.sh      # 主菜单
└── modules/
    ├── env_setup.sh       # Termux 环境和依赖准备
    ├── install_st.sh      # 克隆 SillyTavern 和安装 npm 依赖
    ├── tavern_config.sh   # 网络监听、内存等配置
    ├── tavern_plugins.sh  # 第三方插件安装、更新、卸载
    └── tavern_maintenance.sh # 备份、恢复、卸载
```

## 环境要求

- Android 手机或平板。
- 已安装 Termux。建议使用 F-Droid 或 Termux 官方发布渠道的版本。
- 能够访问 GitHub、npm 镜像和相关插件仓库。
- 足够的存储空间。完整安装包含 Node.js 依赖，完整备份还会额外占用较多空间。

脚本会拒绝在非 Termux 环境中运行。仓库本身不包含 SillyTavern 源码，安装时才会从官方仓库下载。

## 安装

推荐在 Termux 中使用网络容错引导脚本安装。引导脚本体积很小，会自动重试管理器仓库下载，并处理已有或残缺目录：

```bash
pkg update -y && pkg install git curl -y
curl -fsSL --retry 5 --retry-all-errors \
  https://raw.githubusercontent.com/lc913/SillyTavern-Installation/main/bootstrap.sh \
  -o "$PREFIX/tmp/st-bootstrap.sh"
ST_INSTALL_DIR="$HOME/SillyTavern-Installation" bash "$PREFIX/tmp/st-bootstrap.sh"
```

该引导脚本会：

- 强制单次 Git 操作使用 HTTP/1.1，连接持续低速时主动超时，并在网络中断后最多重试 3 次。
- 先克隆到临时目录，完整下载成功后才移动到正式目录。
- 复用并更新已有的目标 Git 仓库。
- 遇到未提交修改时跳过自动更新，避免覆盖本地改动。
- 遇到同名普通目录或其他仓库时，先重命名为带时间戳的备份。

如果管理器已经成功克隆，可以直接运行：

```bash
cd ~/SillyTavern-Installation
bash bootstrap.sh
```

也可以通过环境变量指定仓库地址、安装目录或重试次数：

```bash
ST_INSTALL_REPO_URL=https://github.com/lc913/SillyTavern-Installation.git \
ST_INSTALL_DIR="$HOME/SillyTavern-Installation" \
ST_INSTALL_RETRIES=5 \
bash bootstrap.sh
```

安装 SillyTavern 本体时也使用相同的保护机制：最多重试 3 次、在临时目录克隆，并在成功后才写入 `~/SillyTavern`。异常或不完整的旧目录会被改名为 `~/SillyTavern.failed.时间戳`，不会直接删除。可通过 `ST_CLONE_RETRIES` 调整重试次数。

### 使用本机代理

脚本不会内置或自动选择第三方公共代理。如果手机上的代理应用提供本地 HTTP 端口，例如 `127.0.0.1:7890`，可以这样安装：

```bash
PROXY_URL="http://127.0.0.1:7890"
curl -fsSL --retry 5 --retry-all-errors --proxy "$PROXY_URL" \
  https://raw.githubusercontent.com/lc913/SillyTavern-Installation/main/bootstrap.sh \
  -o "$PREFIX/tmp/st-bootstrap.sh"
ST_GIT_PROXY="$PROXY_URL" \
ST_INSTALL_DIR="$HOME/SillyTavern-Installation" \
bash "$PREFIX/tmp/st-bootstrap.sh"
```

如果代理应用提供的是 SOCKS5 端口，则改用：

```bash
ST_GIT_PROXY="socks5h://127.0.0.1:7891"
```

端口必须以代理应用显示的实际端口为准。`ST_GIT_PROXY` 只对本次脚本运行生效，不会写入全局 Git 配置。

首次运行时，脚本可能会：

1. 请求 Android 共享存储权限。
2. 修改 Termux APT 源并执行 `pkg update`、`pkg upgrade`。
3. 安装 Git、curl 和 Node.js。
4. 从 SillyTavern 官方仓库选择版本并安装 npm 依赖。
5. 将当前目录写入 `$HOME/.bashrc`、`$HOME/.bash_profile` 或 `$HOME/.profile`，使后续打开 Termux 时进入管理菜单。

如果不希望自动进入菜单，可以在上述 shell 配置文件中删除以下由脚本添加的两行：

```bash
# SillyTavern 管理面板自启动
cd "/path/to/SillyTavern-Installation" && bash st_termux_main.sh
```

## 主菜单

运行以下命令可以再次打开管理面板：

```bash
cd /path/to/SillyTavern-Installation
bash st_termux_main.sh
```

菜单选项包括：

| 选项 | 作用 |
| --- | --- |
| 1 | 准备环境、选择 SillyTavern 版本并安装依赖 |
| 2 | 在 `~/SillyTavern` 中运行 `node server.js` |
| 3 | 执行 `git pull` 并重新安装生产依赖 |
| 4 | 修改网络监听、获取局域网地址、修改 Node.js 内存参数 |
| 5 | 安装、更新或卸载预设第三方插件 |
| 6 | 备份、恢复或删除 SillyTavern |
| 0 | 退出管理面板 |

默认启动地址通常是：

```text
http://127.0.0.1:8000
```

## 局域网访问

“开启网络监听”会修改 SillyTavern 的 `config.yaml`，使服务监听局域网地址，并把白名单调整为 `0.0.0.0/0`。这意味着所有能够连接到该端口的来源都可能访问服务，不应把它理解为只允许某一台设备访问。

建议：

- 只在可信 Wi-Fi 下开启。
- 开启后立即配置强密码和用户账户。
- 不要将 8000 端口暴露到公网或进行路由器端口转发。
- 使用完毕后恢复为仅本机监听。

## 插件

脚本预置了以下插件仓库：

- [JS-Slash-Runner](https://github.com/N0VI028/JS-Slash-Runner)
- [st-memory-enhancement](https://github.com/muyoou/st-memory-enhancement)
- [SillyTavern-CustomModels](https://github.com/LenAnderson/SillyTavern-CustomModels)
- [ST-Amily2-Chat-Optimisation](https://github.com/Wx-2025/ST-Amily2-Chat-Optimisation)

插件会被克隆到：

```text
~/SillyTavern/public/scripts/extensions/third-party/
```

这些插件由各自作者维护，不属于本项目。安装前应单独审查插件代码和许可证。

## 备份与恢复

备份文件默认保存到 Android 共享存储中的：

```text
/storage/emulated/0/SillyTavern/
```

可用备份类型：

- 数据备份：尝试打包 `data` 和 `public`。
- 完整备份：打包整个 `~/SillyTavern`，包括代码和依赖。

恢复操作会覆盖目标路径中的同名文件。只应恢复自己生成且确认可信的 ZIP 文件，并在恢复前关闭正在运行的 SillyTavern。

## 已知限制和注意事项

当前脚本是个人维护的 Bash 工具，不是官方安装器。使用前请注意：

1. 数据备份的 ZIP 结构与恢复目标路径并不完全匹配，数据备份恢复后可能需要手动移动文件到 `~/SillyTavern/` 下。
2. 内存设置修改的是 `~/SillyTavern/start.sh`，但主菜单启动选项直接执行 `node server.js`，因此该设置可能不会在菜单启动路径中生效。
3. APT 源、npm registry 和 shell 启动配置会被修改。执行前应确认自己接受这些变更。
4. 安装和更新过程会直接获取 GitHub、npm 和第三方插件的最新内容，没有固定提交哈希或完整性校验。
5. 卸载选项会递归删除 `~/SillyTavern`，请先确认备份可用。
6. 项目没有附带许可证。除非获得原作者或相关上游项目的授权，否则不要把它当作可以自由再分发的独立软件包。

## 故障排查

### 提示不是 Termux 环境

请确认是在 Termux 内执行，而不是 Windows PowerShell、Linux 终端或 Termux:API 外部环境。

### GitHub 或 npm 下载失败

检查网络、代理和 DNS。脚本依赖以下外部服务：

- `github.com`
- `api.github.com`
- `registry.npmmirror.com`
- SillyTavern 及第三方插件仓库

### 找不到 `config.yaml`

先从菜单启动一次 SillyTavern，让它完成初始配置后再使用配置模块。

### 更新后运行异常

先在 `~/SillyTavern` 中执行：

```bash
npm install --no-audit --no-fund --omit=dev
```

如果仍然异常，查看 SillyTavern 官方文档和对应版本的变更说明。

## 来源

本项目基于公开仓库 [yfhgdb/my_st_termux](https://github.com/yfhgdb/my_st_termux) 迁移，并保留原有 Git 提交历史。SillyTavern 本体来自其官方仓库：[SillyTavern/SillyTavern](https://github.com/SillyTavern/SillyTavern)。

使用本项目即表示你理解并接受：脚本会在本地执行包管理、网络下载、配置修改和文件删除操作。请先阅读脚本内容，再在自己的设备上运行。
