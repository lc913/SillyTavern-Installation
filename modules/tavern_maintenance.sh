#!/bin/bash
# 酒馆备份与维护模块

RED='\033[1;31m'
GREEN='\033[1;32m'
YELLOW='\033[1;33m'
CYAN='\033[1;36m'
NC='\033[0m'

ST_DIR="$HOME/SillyTavern"
BACKUP_DIR="/storage/emulated/0/SillyTavern"

press_any_key() { echo -e "${CYAN}>> 按回车键返回...${NC}"; read; }

# 1. 检测是否有 zip 命令
if ! command -v zip >/dev/null 2>&1; then
    echo -e "${YELLOW}>> 正在安装压缩工具...${NC}"
    pkg install zip unzip -y
fi

while true; do
    clear
    echo -e "${CYAN}===== 备份与维护 =====${NC}"
    echo -e "${GREEN} 1. 备份 酒馆数据 (角色卡/聊天记录/设置)${NC}"
    echo -e "${YELLOW} 2. 备份 酒馆完整本体 (包含代码依赖)${NC}"
    echo -e "${RED} 3. 恢复 酒馆数据 (从压缩包)${NC}"
    echo -e "${CYAN} 4. 彻底卸载清理 酒馆${NC}"
    echo -e "${CYAN} 0. 返回主菜单${NC}"
    echo -e "${CYAN}======================${NC}"
    read -p "请选择操作 (0-4) : " choice
    
    case $choice in
        1)
            mkdir -p "$BACKUP_DIR" 2>/dev/null
            if [ -d "$ST_DIR/data" ] || [ -d "$ST_DIR/public" ]; then
                now=$(date +%Y%m%d_%H%M%S)
                echo -e "${CYAN}>> 正在打包数据...${NC}"
                cd "$ST_DIR" && zip -r "ST_Data_${now}.zip" data public 2>/dev/null
                mv "ST_Data_${now}.zip" "$BACKUP_DIR/" 2>/dev/null
                echo -e "${GREEN}>> 备份成功！文件已保存至手机根目录下的 SillyTavern 文件夹！${NC}"
            else
                echo -e "${RED}>> 未找到需要备份的数据。${NC}"
            fi
            press_any_key
            ;;
        2)
            mkdir -p "$BACKUP_DIR" 2>/dev/null
            if [ -d "$ST_DIR" ]; then
                now=$(date +%Y%m%d_%H%M%S)
                echo -e "${CYAN}>> 正在打包完整本体 (文件较大，请耐心等待)...${NC}"
                cd "$HOME" && zip -r "ST_Full_${now}.zip" SillyTavern 2>/dev/null
                mv "ST_Full_${now}.zip" "$BACKUP_DIR/" 2>/dev/null
                echo -e "${GREEN}>> 备份成功！文件已保存至手机根目录下的 SillyTavern 文件夹！${NC}"
            else
                echo -e "${RED}>> 未找到酒馆本体。${NC}"
            fi
            press_any_key
            ;;
        3)
            echo -e "${CYAN}>> 请确保您的备份包(zip)放在了手机根目录的 SillyTavern 文件夹中！${NC}"
            if [ -d "$BACKUP_DIR" ]; then
                files=($BACKUP_DIR/*.zip)
                if [ ${#files[@]} -gt 0 ] && [ "${files[0]}" != "$BACKUP_DIR/*.zip" ]; then
                    echo "找到以下备份："
                    for i in "${!files[@]}"; do
                        echo "$((i+1)). $(basename "${files[$i]}")"
                    done
                    read -p "请输入要恢复的备份序号(输入 0 取消): " file_idx
                    if [[ "$file_idx" =~ ^[1-9][0-9]*$ ]] && [ "$file_idx" -le "${#files[@]}" ]; then
                        target_zip="${files[$((file_idx-1))]}"
                        echo -e "${YELLOW}>> 正在覆盖解压数据...${NC}"
                        unzip -o "$target_zip" -d "$HOME/" >/dev/null 2>&1
                        echo -e "${GREEN}>> 数据恢复成功！${NC}"
                    fi
                else
                    echo -e "${RED}>> 备份目录下没有 zip 文件。${NC}"
                fi
            else
                echo -e "${RED}>> 备份目录不存在。${NC}"
            fi
            press_any_key
            ;;
        4)
            echo -e "${RED}警告：即将彻底删除 SillyTavern 本体与数据！${NC}"
            read -p "确认卸载？(y/n) " confirm
            if [[ "$confirm" =~ [yY] ]]; then
                rm -rf "$ST_DIR"
                echo -e "${GREEN}>> 已彻底卸载清理酒馆！${NC}"
            fi
            press_any_key
            ;;
        0) break ;;
        *) echo -e "${RED}无效选项！${NC}"; sleep 1 ;;
    esac
done
