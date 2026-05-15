#!/bin/bash
# SillyTavern 本体拉取与安装模块

# 定义颜色
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

ST_DIR="$HOME/SillyTavern"

echo -e "${CYAN}==== 开始安装 SillyTavern ====${NC}"

# 1. 克隆 GitHub 仓库前选择版本
if [ -d "$ST_DIR/.git" ]; then
    echo -e "${YELLOW}>> SillyTavern 仓库已存在，跳过克隆。如需重新克隆，请先删除 $ST_DIR。${NC}"
else
    echo -e "${CYAN}>> 正在从 GitHub 获取最近发布的版本列表...${NC}"
    # 使用 curl 调用 GitHub API 获取 releases，通过 grep 简单解析出最新的 10 个 tag
    tags=$(curl -s "https://api.github.com/repos/SillyTavern/SillyTavern/releases?per_page=10" | grep '"tag_name":' | awk -F '"' '{print $4}')
    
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
    
    clone_cmd="git clone --depth=1"
    # 如果用户选择了特定版本，追加 -b 参数
    if [ -n "$target_branch" ]; then
        clone_cmd="$clone_cmd -b $target_branch"
    fi
    clone_cmd="$clone_cmd https://github.com/SillyTavern/SillyTavern \"$ST_DIR\""
    
    if eval "$clone_cmd"; then
        echo -e "${GREEN}>> 克隆成功。${NC}"
    else
        echo -e "${RED}>> 克隆失败！请检查网络或尝试开启代理后重试。${NC}"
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
