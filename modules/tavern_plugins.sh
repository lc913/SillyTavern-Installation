#!/bin/bash
# 酒馆插件管理模块

RED='\033[1;31m'
GREEN='\033[1;32m'
YELLOW='\033[1;33m'
BLUE='\033[1;34m'
CYAN='\033[1;36m'
NC='\033[0m'

PLUGIN_DIR="$HOME/SillyTavern/public/scripts/extensions/third-party"
press_any_key() { echo -e "${CYAN}>> 按回车键返回...${NC}"; read; }

install_plugin() {
    local name="$1"
    local repo="$2"
    local target="$PLUGIN_DIR/$name"
    
    echo -e "${CYAN}>> 正在安装 ${name} ...${NC}"
    mkdir -p "$PLUGIN_DIR"
    if [ -d "$target" ]; then
        echo -e "${YELLOW}>> 插件已存在，正在尝试拉取更新...${NC}"
        cd "$target" && git pull && cd - > /dev/null
    else
        if git clone "$repo" "$target"; then
            echo -e "${GREEN}>> 安装成功！${NC}"
        else
            echo -e "${RED}>> 安装失败，请检查网络。${NC}"
        fi
    fi
    press_any_key
}

while true; do
    clear
    echo -e "${CYAN}===== 插件管理 =====${NC}"
    echo -e "${GREEN} 1. 安装/更新 酒馆助手 (JS-Slash-Runner)${NC}"
    echo -e "${BLUE} 2. 安装/更新 记忆表格 (st-memory-enhancement)${NC}"
    echo -e "${YELLOW} 3. 安装/更新 自定模型 (SillyTavern-CustomModels)${NC}"
    echo -e "${CYAN} 4. 安装/更新 Amily2号助手 (ST-Amily2-Chat-Optimisation)${NC}"
    echo -e "${RED} 5. 卸载插件${NC}"
    echo -e "${CYAN} 0. 返回主菜单${NC}"
    echo -e "${CYAN}====================${NC}"
    read -p "请选择操作 (0-5) : " choice
    
    case $choice in
        1) install_plugin "JS-Slash-Runner" "https://github.com/N0VI028/JS-Slash-Runner" ;;
        2) install_plugin "st-memory-enhancement" "https://github.com/muyoou/st-memory-enhancement" ;;
        3) install_plugin "SillyTavern-CustomModels" "https://github.com/LenAnderson/SillyTavern-CustomModels" ;;
        4) install_plugin "ST-Amily2-Chat-Optimisation" "https://github.com/Wx-2025/ST-Amily2-Chat-Optimisation.git" ;;
        5)
            echo -e "\n${CYAN}已安装的插件目录列表：${NC}"
            if [ -d "$PLUGIN_DIR" ]; then
                ls -1 "$PLUGIN_DIR"
                echo ""
                read -p "请输入要卸载的插件文件夹名称 (留空取消): " p_name
                if [ -n "$p_name" ] && [ -d "$PLUGIN_DIR/$p_name" ]; then
                    rm -rf "$PLUGIN_DIR/$p_name"
                    echo -e "${GREEN}>> 插件 $p_name 已卸载！${NC}"
                else
                    echo -e "${RED}>> 取消或未找到该插件。${NC}"
                fi
            else
                echo -e "${YELLOW}尚未安装任何第三方插件。${NC}"
            fi
            press_any_key
            ;;
        0) break ;;
        *) echo -e "${RED}无效选项！${NC}"; sleep 1 ;;
    esac
done
