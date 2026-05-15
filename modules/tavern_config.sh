#!/bin/bash
# 酒馆配置模块 (局域网、内存等)

# ==== 彩色输出定义 ====
RED='\033[1;31m'
GREEN='\033[1;32m'
YELLOW='\033[1;33m'
CYAN='\033[1;36m'
NC='\033[0m'

ST_DIR="$HOME/SillyTavern"
CONFIG_FILE="$ST_DIR/config.yaml"

press_any_key() { echo -e "${CYAN}>> 按回车键返回...${NC}"; read; }

# 获取内网IP的辅助函数
get_lan_ip() {
    local ip=""
    if command -v ip >/dev/null 2>&1; then
        ip=$(ip -4 -o addr show scope global 2>/dev/null | awk '!/ (lo|tun|ppp)/ {print $4}' | cut -d'/' -f1 | head -n1)
    elif command -v ifconfig >/dev/null 2>&1; then
        ip=$(ifconfig 2>/dev/null | grep -A 1 "wlan" | grep "inet " | awk '{print $2}' | head -n1)
    fi
    echo "$ip"
}

while true; do
    clear
    echo -e "${CYAN}===== 酒馆配置 =====${NC}"
    echo -e "${GREEN} 1. 开启网络监听 (允许局域网访问)${NC}"
    echo -e "${RED} 2. 关闭网络监听 (仅限本机访问)${NC}"
    echo -e "${YELLOW} 3. 获取内网地址${NC}"
    echo -e "${CYAN} 4. 修改 Node.js 内存限制${NC}"
    echo -e "${YELLOW} 0. 返回主菜单${NC}"
    echo -e "${CYAN}====================${NC}"
    read -p "请选择操作 (0-4) : " choice
    
    case $choice in
        1)
            if [ ! -f "$CONFIG_FILE" ]; then
                echo -e "${RED}错误：未找到 config.yaml，请确保你已经成功运行过一次酒馆！${NC}"
            else
                [ ! -f "$CONFIG_FILE.bak" ] && cp "$CONFIG_FILE" "$CONFIG_FILE.bak"
                sed -i 's/^listen: false$/listen: true/' "$CONFIG_FILE"
                sed -i 's/^enableUserAccounts: false$/enableUserAccounts: true/' "$CONFIG_FILE"
                sed -i 's/^enableDiscreetLogin: false$/enableDiscreetLogin: true/' "$CONFIG_FILE"
                sed -i 's/^  - 127\.0\.0\.1$/  - 0.0.0.0\/0/' "$CONFIG_FILE"
                echo -e "${GREEN}>> 网络监听已开启，允许同一局域网下的其他设备访问！${NC}"
            fi
            press_any_key
            ;;
        2)
            if [ ! -f "$CONFIG_FILE" ]; then
                echo -e "${RED}错误：未找到 config.yaml。${NC}"
            else
                sed -i 's/^listen: true$/listen: false/' "$CONFIG_FILE"
                sed -i 's/^enableUserAccounts: true$/enableUserAccounts: false/' "$CONFIG_FILE"
                sed -i 's/^enableDiscreetLogin: true$/enableDiscreetLogin: false/' "$CONFIG_FILE"
                sed -i 's/^  - 0\.0\.0\.0\/0$/  - 127.0.0.1/' "$CONFIG_FILE"
                echo -e "${RED}>> 网络监听已关闭，恢复为仅本机访问。${NC}"
            fi
            press_any_key
            ;;
        3)
            IP=$(get_lan_ip)
            if [ -n "$IP" ]; then
                echo -e "${GREEN}你的内网 IP 地址是：${IP}${NC}"
                echo -e "在同一 WiFi 下的电脑/手机浏览器中访问：${CYAN}http://${IP}:8000${NC}"
            else
                echo -e "${RED}无法获取内网 IP，请确认手机已连接 WiFi！${NC}"
            fi
            press_any_key
            ;;
        4)
            START_SH="$ST_DIR/start.sh"
            if [ ! -f "$START_SH" ]; then
                echo -e "${RED}错误：未找到 start.sh 文件，无法修改。${NC}"
            else
                read -p "请输入新的内存限制(MB)，建议设为 4096 或 8192: " mem_limit
                if [[ "$mem_limit" =~ ^[0-9]+$ ]]; then
                    [ ! -f "$START_SH.bak" ] && cp "$START_SH" "$START_SH.bak"
                    if grep -q 'node --max-old-space-size' "$START_SH"; then
                        sed -i "s/node --max-old-space-size=[0-9]\+/node --max-old-space-size=${mem_limit}/" "$START_SH"
                    else
                        sed -i "s/node \"server.js\"/node --max-old-space-size=${mem_limit} \"server.js\"/" "$START_SH"
                    fi
                    echo -e "${GREEN}>> 内存限制已成功修改为 ${mem_limit} MB。${NC}"
                else
                    echo -e "${RED}输入无效，只能输入数字！${NC}"
                fi
            fi
            press_any_key
            ;;
        0) break ;;
        *) echo -e "${RED}无效选项！${NC}"; sleep 1 ;;
    esac
done
