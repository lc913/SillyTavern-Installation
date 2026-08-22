#!/bin/bash
# SillyTavern 本体拉取与安装模块

# 定义颜色
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

ST_DIR="$HOME/SillyTavern"
ST_REPO_URL="https://github.com/SillyTavern/SillyTavern.git"
MAX_RETRIES="${ST_CLONE_RETRIES:-3}"
GIT_PROXY="${ST_GIT_PROXY:-}"

echo -e "${CYAN}==== 开始安装 SillyTavern ====${NC}"

if ! [[ "$MAX_RETRIES" =~ ^[1-9][0-9]*$ ]]; then
    echo -e "${RED}>> ST_CLONE_RETRIES 必须是大于 0 的整数。${NC}"
    exit 1
fi

case "$GIT_PROXY" in
    ""|http://*|https://*|socks5://*|socks5h://*) ;;
    *)
        echo -e "${RED}>> ST_GIT_PROXY 必须是 http、https、socks5 或 socks5h 代理地址。${NC}"
        exit 1
        ;;
esac

GIT_NETWORK_ARGS=(
    -c http.version=HTTP/1.1
    -c http.lowSpeedLimit=1024
    -c http.lowSpeedTime=60
)

if [ -n "$GIT_PROXY" ]; then
    GIT_NETWORK_ARGS+=(
        -c "http.proxy=$GIT_PROXY"
        -c "https.proxy=$GIT_PROXY"
    )
    echo -e "${GREEN}>> 已为本次安装启用代理（不会修改全局 Git 配置）。${NC}"
fi

run_clone_with_retry() {
    local destination="$1"
    local attempt=1
    shift

    while [ "$attempt" -le "$MAX_RETRIES" ]; do
        # destination 始终位于本模块刚创建的临时目录内。
        rm -rf -- "$destination"
        echo -e "${CYAN}>> Git 克隆：第 $attempt/$MAX_RETRIES 次尝试...${NC}"
        if GIT_TERMINAL_PROMPT=0 git "${GIT_NETWORK_ARGS[@]}" "$@" "$destination"; then
            return 0
        fi

        if [ "$attempt" -lt "$MAX_RETRIES" ]; then
            echo -e "${YELLOW}>> 网络连接中断，等待 $((attempt * 2)) 秒后重试...${NC}"
            sleep $((attempt * 2))
        fi
        attempt=$((attempt + 1))
    done

    rm -rf -- "$destination"
    return 1
}

backup_existing_st_dir() {
    local backup_dir="${ST_DIR}.failed.$(date +%Y%m%d_%H%M%S)"
    local suffix=0

    while [ -e "$backup_dir" ]; do
        suffix=$((suffix + 1))
        backup_dir="${ST_DIR}.failed.$(date +%Y%m%d_%H%M%S).$suffix"
    done

    echo -e "${YELLOW}>> 检测到不完整或异常的 SillyTavern 目录。${NC}"
    echo -e "${YELLOW}>> 正在保留备份：$backup_dir${NC}"
    mv -- "$ST_DIR" "$backup_dir" || {
        echo -e "${RED}>> 无法移动原目录，已停止以避免覆盖数据。${NC}"
        exit 1
    }
}

clone_sillytavern() {
    local target_branch="$1"
    local temp_dir
    local -a clone_args=(clone --depth=1)

    temp_dir="$(mktemp -d "$HOME/.sillytavern-clone.XXXXXX")" || {
        echo -e "${RED}>> 无法创建临时下载目录。${NC}"
        return 1
    }

    if [ -n "$target_branch" ]; then
        clone_args+=(--branch "$target_branch")
    fi
    clone_args+=("$ST_REPO_URL")

    if ! run_clone_with_retry "$temp_dir/repository" "${clone_args[@]}"; then
        rm -rf -- "$temp_dir"
        echo -e "${RED}>> 多次连接 GitHub 失败，请切换稳定网络或代理后重试。${NC}"
        echo -e "${YELLOW}>> 检查命令：git ls-remote $ST_REPO_URL${NC}"
        return 1
    fi

    if [ -e "$ST_DIR" ]; then
        rm -rf -- "$temp_dir"
        echo -e "${RED}>> 下载期间目标目录被重新创建，已停止以避免覆盖：$ST_DIR${NC}"
        return 1
    fi

    if ! mv -- "$temp_dir/repository" "$ST_DIR"; then
        rm -rf -- "$temp_dir"
        echo -e "${RED}>> 无法把下载完成的仓库移动到：$ST_DIR${NC}"
        return 1
    fi
    rmdir -- "$temp_dir" 2>/dev/null || true
    return 0
}

# 1. 克隆 GitHub 仓库前选择版本
if [ -d "$ST_DIR/.git" ] && \
   git -C "$ST_DIR" rev-parse --verify HEAD >/dev/null 2>&1 && \
   [ -f "$ST_DIR/package.json" ]; then
    echo -e "${YELLOW}>> SillyTavern 仓库已存在，跳过克隆。如需重新克隆，请先删除 $ST_DIR。${NC}"
else
    if [ -e "$ST_DIR" ]; then
        backup_existing_st_dir
    fi

    echo -e "${CYAN}>> 正在从 GitHub 获取最近发布的版本列表...${NC}"
    # 使用 curl 调用 GitHub API 获取 releases，通过 grep 简单解析出最新的 10 个 tag
    curl_args=(-fsSL --retry 3 --retry-all-errors --connect-timeout 15)
    if [ -n "$GIT_PROXY" ]; then
        curl_args+=(--proxy "$GIT_PROXY")
    fi
    tags=$(curl "${curl_args[@]}" \
        "https://api.github.com/repos/SillyTavern/SillyTavern/releases?per_page=10" 2>/dev/null | \
        grep '"tag_name":' | awk -F '"' '{print $4}')
    
    if [ -z "$tags" ]; then
        echo -e "${RED}>> 获取版本列表失败，可能是网络问题。将默认安装 release 分支最新代码。${NC}"
        target_branch=""
    else
        echo -e "\n${YELLOW}可用版本列表：${NC}"
        echo -e "${GREEN} 0. 最新开发版 (release分支默认)${NC}"
        
        # 将获取到的 tags 变成数组
        IFS=$'\n' read -rd '' -a tag_array <<<"$tags"
        
        for i in "${!tag_array[@]}"; do
            echo -e "${CYAN} $((i+1)). ${tag_array[$i]}${NC}"
        done
        
        echo ""
        read -p "请选择你要安装的版本 (输入序号 0-10，直接回车默认 0): " version_choice
        
        if [[ -z "$version_choice" ]] || [[ "$version_choice" == "0" ]]; then
            target_branch=""
            echo -e "${GREEN}>> 已选择安装最新开发版 (release)。${NC}"
        elif [[ "$version_choice" =~ ^[1-9]$|^10$ ]] && [ "$version_choice" -le "${#tag_array[@]}" ]; then
            target_branch="${tag_array[$((version_choice-1))]}"
            echo -e "${GREEN}>> 已选择安装特定版本: ${target_branch}${NC}"
        else
            echo -e "${RED}>> 输入无效，将默认安装最新开发版。${NC}"
            target_branch=""
        fi
    fi

    echo -e "${CYAN}>> 正在从 GitHub 克隆仓库...${NC}"
    
    if clone_sillytavern "$target_branch"; then
        echo -e "${GREEN}>> 克隆成功。${NC}"
    else
        echo -e "${RED}>> 克隆失败！未向 $ST_DIR 写入残缺仓库。${NC}"
        exit 1
    fi
fi

# 2. 安装 npm 依赖 (带重试机制)
echo -e "${CYAN}>> 正在安装 Node.js 依赖包...${NC}"
cd "$ST_DIR" || { echo -e "${RED}>> 无法进入 $ST_DIR 目录！${NC}"; exit 1; }

# 设置为生产环境
export NODE_ENV=production

retry_count=0
max_retries=3
install_success=0

while [ $retry_count -lt $max_retries ]; do
    if [ $retry_count -gt 0 ]; then
        echo -e "${YELLOW}>> 安装失败，正在进行第 $retry_count 次重试...${NC}"
        rm -rf node_modules
        npm cache clean --force
        sleep 2
    fi

    if npm install --no-audit --no-fund --omit=dev; then
        install_success=1
        break
    else
        retry_count=$((retry_count + 1))
    fi
done

if [ $install_success -eq 1 ]; then
    echo -e "${GREEN}==== SillyTavern 依赖安装完成！ ====${NC}"
else
    echo -e "${RED}>> 依赖安装多次失败。请检查网络，或者检查 Termux 报错日志。${NC}"
    exit 1
fi
