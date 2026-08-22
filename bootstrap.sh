#!/usr/bin/env bash
# Idempotent clone/update wrapper for the Termux installer.

set -u

REPO_URL="${ST_INSTALL_REPO_URL:-https://github.com/lc913/SillyTavern-Installation.git}"
MAX_RETRIES="${ST_INSTALL_RETRIES:-3}"
GIT_PROXY="${ST_GIT_PROXY:-}"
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

if ! [[ "$MAX_RETRIES" =~ ^[1-9][0-9]*$ ]]; then
    die "ST_INSTALL_RETRIES 必须是大于 0 的整数。"
fi

case "$GIT_PROXY" in
    ""|http://*|https://*|socks5://*|socks5h://*) ;;
    *) die "ST_GIT_PROXY 必须是 http、https、socks5 或 socks5h 代理地址。" ;;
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
    echo ">> 已为本次安装启用代理（不会修改全局 Git 配置）。"
fi

normalize_url() {
    printf '%s' "${1%.git}" | sed 's#/$##'
}

run_git_with_retry() {
    local attempt=1

    while [ "$attempt" -le "$MAX_RETRIES" ]; do
        echo ">> Git 操作：第 $attempt/$MAX_RETRIES 次尝试..."
        if GIT_TERMINAL_PROMPT=0 git "${GIT_NETWORK_ARGS[@]}" "$@"; then
            return 0
        fi

        if [ "$attempt" -lt "$MAX_RETRIES" ]; then
            echo ">> 网络连接中断，等待 $((attempt * 2)) 秒后重试..."
            sleep $((attempt * 2))
        fi
        attempt=$((attempt + 1))
    done

    return 1
}

run_clone_with_retry() {
    local destination="$1"
    local attempt=1
    shift

    while [ "$attempt" -le "$MAX_RETRIES" ]; do
        # destination 始终位于本脚本刚创建的临时目录内。
        rm -rf -- "$destination"
        echo ">> Git 克隆：第 $attempt/$MAX_RETRIES 次尝试..."
        if GIT_TERMINAL_PROMPT=0 git "${GIT_NETWORK_ARGS[@]}" "$@" "$destination"; then
            return 0
        fi

        if [ "$attempt" -lt "$MAX_RETRIES" ]; then
            echo ">> 网络连接中断，等待 $((attempt * 2)) 秒后重试..."
            sleep $((attempt * 2))
        fi
        attempt=$((attempt + 1))
    done

    rm -rf -- "$destination"
    return 1
}

print_network_help() {
    cat >&2 <<'EOF'
>> 多次连接 GitHub 失败。请切换稳定网络或代理后重试。
>> 可使用以下命令检查连接：
   curl -I https://github.com
   git ls-remote https://github.com/lc913/SillyTavern-Installation.git
>> 如果手机代理监听本地端口，可设置 ST_GIT_PROXY 后重试。
EOF
}

clone_repo() {
    local parent_dir temp_dir

    parent_dir="$(dirname -- "$TARGET_DIR")"
    mkdir -p -- "$parent_dir" || die "无法创建目标目录的父目录：$parent_dir"
    temp_dir="$(mktemp -d "$parent_dir/.st-manager-clone.XXXXXX")" || die "无法创建临时目录。"

    if ! run_clone_with_retry "$temp_dir/repository" clone --depth=1 "$REPO_URL"; then
        rm -rf -- "$temp_dir"
        print_network_help
        return 1
    fi

    # 只移除已经确认为空的目标目录。
    if [ -d "$TARGET_DIR" ]; then
        rmdir -- "$TARGET_DIR" 2>/dev/null || {
            rm -rf -- "$temp_dir"
            die "目标目录在克隆期间变为非空，已停止以避免覆盖：$TARGET_DIR"
        }
    fi

    if ! mv -- "$temp_dir/repository" "$TARGET_DIR"; then
        rm -rf -- "$temp_dir"
        die "无法将下载完成的仓库移动到：$TARGET_DIR"
    fi
    rmdir -- "$temp_dir" 2>/dev/null || true
    echo ">> 管理器仓库下载完成。"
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
        run_git_with_retry -C "$TARGET_DIR" pull --ff-only || {
            print_network_help
            die "已有仓库更新失败，请检查网络或手动处理分支。"
        }
    fi
elif [ -e "$TARGET_DIR" ]; then
    if [ -d "$TARGET_DIR" ] && [ -z "$(find "$TARGET_DIR" -mindepth 1 -maxdepth 1 -print -quit 2>/dev/null)" ]; then
        clone_repo || die "无法克隆管理器仓库。"
    else
        backup_existing_dir
    fi
else
    clone_repo || die "无法克隆管理器仓库。"
fi

[ -f "$TARGET_DIR/install.sh" ] || die "目标目录中没有 install.sh：$TARGET_DIR"
cd -- "$TARGET_DIR" || die "无法进入目标目录：$TARGET_DIR"
exec bash install.sh
