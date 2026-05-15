#!/bin/bash
# 环境检测与依赖安装模块

# 定义颜色
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

echo -e "${CYAN}==== 开始环境配置 ====${NC}"

# 1. 检查 Termux 环境
if [ -z "$PREFIX" ] || [[ "$PREFIX" != *"/com.termux/"* ]]; then
    echo -e "${RED}错误：请在 Termux 环境中运行此脚本！${NC}"
    exit 1
fi

# 2. 申请存储权限
STORAGE_DIR="$HOME/storage/shared"
if [ ! -d "$STORAGE_DIR" ]; then
    echo -e "${YELLOW}>> 正在请求存储权限，请在手机弹窗中点击“允许”...${NC}"
    termux-setup-storage
    # 给用户一点时间点允许
    sleep 5 
else
    echo -e "${GREEN}>> 存储权限已就绪。${NC}"
fi

# 3. 更新包管理器（增加国内清华源加速配置，防止官方源卡顿）
echo -e "${CYAN}>> 正在更新 Termux 包管理器...${NC}"
# 备份并替换为清华源 (如果还没替换的话)
if ! grep -q "mirrors.tuna.tsinghua.edu.cn" $PREFIX/etc/apt/sources.list; then
    sed -i 's@^\(deb.*stable main\)$@#\1\ndeb https://mirrors.tuna.tsinghua.edu.cn/termux/termux-packages-24 stable main@' $PREFIX/etc/apt/sources.list 2>/dev/null
fi
pkg update -y && pkg upgrade -y -o Dpkg::Options::="--force-confnew"

# 4. 安装基础依赖
echo -e "${CYAN}>> 正在检查并安装基础依赖 (git, curl, nodejs)...${NC}"
for dep in git curl; do
    if ! command -v $dep >/dev/null 2>&1; then
        echo -e "${YELLOW}>> 安装 $dep ...${NC}"
        pkg install -y $dep
    else
        echo -e "${GREEN}>> $dep 已安装。${NC}"
    fi
done

# Node.js 优先安装 LTS（长期支持版），如果失败则安装普通版
if ! command -v node >/dev/null 2>&1; then
    echo -e "${YELLOW}>> 正在安装 Node.js...${NC}"
    pkg install -y nodejs-lts || pkg install -y nodejs
else
    echo -e "${GREEN}>> Node.js 已安装。${NC}"
fi

# 5. 配置 npm 国内源加速
echo -e "${CYAN}>> 配置 npm 淘宝镜像源以加速后续下载...${NC}"
npm config set registry https://registry.npmmirror.com
npm config set prefix "$PREFIX"

echo -e "${GREEN}==== 环境配置成功！ ====${NC}"
