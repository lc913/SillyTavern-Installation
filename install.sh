#!/bin/bash
# =========================================================================
# SillyTavern Termux 一键安装与配置自启动脚本
# =========================================================================

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

echo -e "${CYAN}==== 初始化 SillyTavern Termux 管理面板 ====${NC}"

# 获取当前脚本所在目录
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MAIN_SCRIPT="$SCRIPT_DIR/st_termux_main.sh"

if [ ! -f "$MAIN_SCRIPT" ]; then
    echo -e "${RED}>> 错误：未找到主脚本 $MAIN_SCRIPT${NC}"
    echo -e "${YELLOW}>> 请确保克隆了完整的仓库代码。${NC}"
    exit 1
fi

# 赋予所有脚本执行权限
chmod +x "$SCRIPT_DIR"/*.sh 2>/dev/null
chmod +x "$SCRIPT_DIR/modules"/*.sh 2>/dev/null

# 查找 bash 配置文件以写入自启动逻辑
PROFILE_FILE=""
for pf in "$HOME/.bashrc" "$HOME/.bash_profile" "$HOME/.profile"; do
    if [ -f "$pf" ]; then
        PROFILE_FILE="$pf"
        break
    fi
done

# 如果都不存在，则默认创建 .bashrc
if [ -z "$PROFILE_FILE" ]; then
    PROFILE_FILE="$HOME/.bashrc"
    touch "$PROFILE_FILE"
fi

# 检查是否已经配置过自启动
if ! grep -q "bash .*st_termux_main\.sh" "$PROFILE_FILE"; then
    echo -e "${YELLOW}>> 正在配置 Termux 打开自动进入管理面板...${NC}"
    
    # 为了避免没有换行符导致命令粘连
    if [ -s "$PROFILE_FILE" ]; then
        echo '' >> "$PROFILE_FILE"
    fi
    
    echo '# SillyTavern 管理面板自启动' >> "$PROFILE_FILE"
    echo "cd \"$SCRIPT_DIR\" && bash st_termux_main.sh" >> "$PROFILE_FILE"
    
    echo -e "${GREEN}>> 自启动配置完成！下次打开 Termux 将直接进入面板。${NC}"
else
    echo -e "${GREEN}>> 自启动已配置，无需重复添加。${NC}"
fi

echo -e "\n${CYAN}>> 即将为你启动管理面板...${NC}"
sleep 2

# 直接启动主面板
cd "$SCRIPT_DIR" && bash st_termux_main.sh
