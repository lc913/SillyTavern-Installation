#!/usr/bin/env bash
# Idempotent clone/update wrapper for the Termux installer.

set -u

REPO_URL="${ST_INSTALL_REPO_URL:-https://github.com/lc913/SillyTavern-Installation.git}"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

# When invoked from an existing checkout, operate on that checkout directly.
if [ -d "$SCRIPT_DIR/.git" ] && [ -f "$SCRIPT_DIR/install.sh" ]; then
    TARGET_DIR="$SCRIPT_DIR"
else
    TARGET_DIR="${ST_INSTALL_DIR:-"$PWD/my_st_termux"}"
fi

die() {
    printf '错误：%s\n' "$1" >&2
    exit 1
}

command -v git >/dev/null 2>&1 || die "未找到 git，请先执行 pkg install git -y。"

normalize_url() {
    printf '%s' "${1%.git}" | sed 's#/$##'
}

clone_repo() {
    git clone "$REPO_URL" "$TARGET_DIR" || die "无法克隆仓库。"
}

backup_existing_dir() {
    local backup_dir="${TARGET_DIR}.backup.$(date +%Y%m%d_%H%M%S)"
    local suffix=0

    while [ -e "$backup_dir" ]; do
        suffix=$((suffix + 1))
        backup_dir="${TARGET_DIR}.backup.$(date +%Y%m%d_%H%M%S).$suffix"
    done

    printf '目标路径需要更换，正在保留备份：%s\n' "$backup_dir"
    mv -- "$TARGET_DIR" "$backup_dir" || die "无法移动原目录，已停止以避免覆盖文件。"
    clone_repo || die "克隆失败；原目录仍保存在：$backup_dir"
}

if [ -d "$TARGET_DIR/.git" ]; then
    printf '检测到已有 Git 仓库：%s\n' "$TARGET_DIR"

    current_remote="$(git -C "$TARGET_DIR" remote get-url origin 2>/dev/null || true)"
    if [ -z "$current_remote" ] || [ "$(normalize_url "$current_remote")" != "$(normalize_url "$REPO_URL")" ]; then
        printf '已有仓库的 origin 与目标地址不一致。\n'
        backup_existing_dir
    elif [ -n "$(git -C "$TARGET_DIR" status --porcelain 2>/dev/null)" ]; then
        printf '检测到未提交修改，跳过自动更新以避免覆盖本地改动。\n'
    else
        git -C "$TARGET_DIR" pull --ff-only || die "已有仓库更新失败，请检查网络或手动处理分支。"
    fi
elif [ -e "$TARGET_DIR" ]; then
    if [ -d "$TARGET_DIR" ] && [ -z "$(find "$TARGET_DIR" -mindepth 1 -maxdepth 1 -print -quit 2>/dev/null)" ]; then
        clone_repo
    else
        backup_existing_dir
    fi
else
    clone_repo
fi

[ -f "$TARGET_DIR/install.sh" ] || die "目标目录中没有 install.sh：$TARGET_DIR"
cd -- "$TARGET_DIR" || die "无法进入目标目录：$TARGET_DIR"
exec bash install.sh
