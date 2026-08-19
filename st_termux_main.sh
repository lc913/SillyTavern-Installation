#!/bin/bash
# =========================================================================
# 我的 SillyTavern Termux 一键管理脚本 (模块化完整版)
# =========================================================================

# 定义颜色变量
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m'

# 脚本所在目录
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MOD_DIR="$SCRIPT_DIR/modules"

# 给所有模块赋予执行权限
chmod +x "$MOD_DIR"/*.sh 2>/dev/null

while true; do
    clear
    
    echo -e "${CYAN}==================================${NC}"
    echo -e "${CYAN}    SillyTavern 管理面板 (模块化) ${NC}"
    echo -e "${CYAN}==================================${NC}"
    echo -e "${MAGENTA} 🌟 交流反馈 QQ群: 1080351941 🌟${NC}"
    echo -e "${CYAN}==================================${NC}"
    echo -e "${GREEN} 1. 一键安装环境与酒馆本体${NC}"
    echo -e "${BLUE} 2. 启动 SillyTavern${NC}"
    echo -e "${PURPLE} 3. 更新 SillyTavern (Git Pull)${NC}"
    echo -e "${YELLOW} 4. 酒馆配置 (局域网/内存)${NC}"
    echo -e "${CYAN} 5. 酒馆插件 (下载/更新/卸载)${NC}"
    echo -e "${MAGENTA} 6. 备份与维护 (数据备份/清理等)${NC}"
    echo -e "${RED} 0. 退出脚本${NC}"
    echo -e "${CYAN}==================================${NC}"
    
    read -p "请选择操作 (0-6) : " choice
    
    case $choice in
        1)
            echo -e "\n${GREEN}>>> 开始执行安装流程...${NC}"
            bash "$MOD_DIR/env_setup.sh"
            if [ $? -eq 0 ]; then
                bash "$MOD_DIR/install_st.sh"
            fi
            read -p "按回车键返回主菜单..."
            ;;
        2)
            echo -e "\n${BLUE}>>> 正在启动 SillyTavern...${NC}"
            if [ -d "$HOME/SillyTavern" ]; then
                cd "$HOME/SillyTavern" || exit
                node server.js
            else
                echo -e "${RED}错误：未找到 SillyTavern 文件夹，请先执行选项 1 进行安装！${NC}"
            fi
            read -p "按回车键返回主菜单..."
            ;;
        3)
            echo -e "\n${PURPLE}>>> 正在更新 SillyTavern...${NC}"
            if [ -d "$HOME/SillyTavern" ]; then
                cd "$HOME/SillyTavern" || exit
                git pull
                echo -e "${YELLOW}>> 正在更新 npm 依赖...${NC}"
                npm install --no-audit --no-fund --omit=dev
                echo -e "${GREEN}更新完成！${NC}"
            else
                echo -e "${RED}错误：未找到 SillyTavern 文件夹！${NC}"
            fi
            read -p "按回车键返回主菜单..."
            ;;
        4)
            bash "$MOD_DIR/tavern_config.sh"
            ;;
        5)
            bash "$MOD_DIR/tavern_plugins.sh"
            ;;
        6)
            bash "$MOD_DIR/tavern_maintenance.sh"
            ;;
        0)
            echo -e "${GREEN}退出脚本，祝你使用愉快！${NC}"
            exit 0
            ;;
        *)
            echo -e "${RED}无效选项，请输入 0-6 之间的数字。${NC}"
            sleep 1
            ;;
    esac
done
