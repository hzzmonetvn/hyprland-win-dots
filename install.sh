#!/usr/bin/env bash
set -euo pipefail

REPO_URL="https://github.com/hzzmonetvn/hyprland-win-dots.git"
HYPR_PLUGINS_URL="https://github.com/hyprwm/hyprland-plugins.git"
HYPRBARS_057_COMMIT="d2427d4d15b36df40468f5a58bbd67cdba19835d"

log() {
    printf '\033[1;34m==>\033[0m %s\n' "$*"
}

warn() {
    printf '\033[1;33m[!]\033[0m %s\n' "$*" >&2
}

err() {
    printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2
}

# Resolve repository directory whether run locally or piped via curl | bash
REPO_DIR=""
if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "${BASH_SOURCE[0]}" ]; then
    CANDIDATE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    if [ -d "$CANDIDATE_DIR/config/hypr" ] && [ -d "$CANDIDATE_DIR/plugins" ]; then
        REPO_DIR="$CANDIDATE_DIR"
    fi
fi

# Check required tools
MISSING_CMDS=()
for cmd in git g++ make pkg-config jq python3 Hyprland; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        MISSING_CMDS+=("$cmd")
    fi
done

if [ "${#MISSING_CMDS[@]}" -gt 0 ]; then
    err "Thieu cong cu bat buoc: ${MISSING_CMDS[*]}"
    echo "Hay cai dat tren Arch/CachyOS bang lenh:"
    echo "  sudo pacman -S --needed base-devel git jq python hyprland pkgconf"
    exit 1
fi

if ! pkg-config --exists hyprland pixman-1 libdrm libinput libudev wayland-server xkbcommon; then
    err "Thieu header/pkg-config cua Hyprland hoac thu vien do hoa."
    echo "Hay cai dat tren Arch/CachyOS bang lenh:"
    echo "  sudo pacman -S --needed base-devel hyprland pixman libdrm libinput systemd-libs wayland libxkbcommon"
    exit 1
fi

if [ -z "$REPO_DIR" ]; then
    REPO_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/hyprland-win-dots"
    if [ -d "$REPO_DIR/.git" ]; then
        log "Cap nhat repo tai $REPO_DIR..."
        git -C "$REPO_DIR" pull --ff-only
    else
        log "Clone repo ve $REPO_DIR..."
        rm -rf "$REPO_DIR"
        mkdir -p "$(dirname "$REPO_DIR")"
        git clone --depth 1 "$REPO_URL" "$REPO_DIR"
    fi
fi

# Backup existing configs before overwriting
BACKUP_DIR="$HOME/.config-backup-$(date +%Y%m%d-%H%M%S)"
BACKED_UP=0
backup_item() {
    local src="$1"
    local rel="$2"
    if [ -e "$src" ]; then
        mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
        cp -a "$src" "$BACKUP_DIR/$rel"
        BACKED_UP=1
    fi
}

log "Sao luu cau hinh cu..."
backup_item "$HOME/.config/hypr" "config/hypr"
backup_item "$HOME/.config/illogical-impulse/config.json" "config/illogical-impulse/config.json"
backup_item "$HOME/.config/kitty" "config/kitty"
backup_item "$HOME/.config/quickshell/ii/modules/ii/sidebarRight/SidebarRightContent.qml" "config/quickshell/SidebarRightContent.qml"
if [ "$BACKED_UP" -eq 1 ]; then
    log "Da sao luu cau hinh cu tai: $BACKUP_DIR"
else
    rm -rf "$BACKUP_DIR" 2>/dev/null || true
    BACKUP_DIR="(khong co cau hinh cu)"
fi

# Install Hyprland configs
log "Cai dat cau hinh Hyprland..."
mkdir -p "$HOME/.config/hypr"
cp -a "$REPO_DIR/config/hypr/." "$HOME/.config/hypr/"
if [ -f "$HOME/.config/hypr/hyprlock/colors.conf" ]; then
    sed -i "s|__HOME__|$HOME|g" "$HOME/.config/hypr/hyprlock/colors.conf"
fi
find "$HOME/.config/hypr" -type f -name '*.sh' -exec chmod +x {} +

# Install Illogical Impulse config (preserve target wallpaper if needed)
log "Cai dat cau hinh Illogical Impulse..."
OLD_WP=""
if [ -f "$HOME/.config/illogical-impulse/config.json" ]; then
    OLD_WP="$(jq -r '.background.wallpaperPath // ""' "$HOME/.config/illogical-impulse/config.json" 2>/dev/null || true)"
fi
mkdir -p "$HOME/.config/illogical-impulse"
TARGET_CFG="$HOME/.config/illogical-impulse/config.json"
sed "s|__HOME__|$HOME|g" "$REPO_DIR/config/illogical-impulse/config.json" > "$TARGET_CFG"

NEW_WP="$(jq -r '.background.wallpaperPath // ""' "$TARGET_CFG" 2>/dev/null || true)"
if [ -n "$NEW_WP" ] && [ ! -f "$NEW_WP" ]; then
    if [ -n "$OLD_WP" ] && [ -f "$OLD_WP" ]; then
        jq --arg wp "$OLD_WP" '.background.wallpaperPath = $wp' "$TARGET_CFG" > "${TARGET_CFG}.tmp" && mv "${TARGET_CFG}.tmp" "$TARGET_CFG"
    else
        jq '.background.wallpaperPath = ""' "$TARGET_CFG" > "${TARGET_CFG}.tmp" && mv "${TARGET_CFG}.tmp" "$TARGET_CFG"
    fi
fi

# Install Kitty configs
log "Cai dat cau hinh Kitty..."
mkdir -p "$HOME/.config/kitty"
cp -a "$REPO_DIR/config/kitty/." "$HOME/.config/kitty/"

# Install Quickshell SidebarRightContent override if Illogical Impulse QML is present
QS_SIDEBAR_DIR="$HOME/.config/quickshell/ii/modules/ii/sidebarRight"
if [ -d "$QS_SIDEBAR_DIR" ]; then
    log "Cap nhat SidebarRightContent.qml (thanh truot duoi quick toggles)..."
    cp -a "$REPO_DIR/config/quickshell-overrides/SidebarRightContent.qml" "$QS_SIDEBAR_DIR/SidebarRightContent.qml"
else
    warn "Khong tim thay $QS_SIDEBAR_DIR. Neu ban chua cai Quickshell Illogical Impulse, hay cai tu https://github.com/end-4/dots-hyprland truoc."
fi

# Build & install plugins
PLUGIN_OUT_DIR="$HOME/.local/lib/hyprland"
mkdir -p "$PLUGIN_OUT_DIR"

log "Bien dich plugin aerosnap -> $PLUGIN_OUT_DIR/libaerosnap.so..."
mkdir -p "$HOME/.local/src/hyprasnap"
cp -a "$REPO_DIR/plugins/aerosnap/main.cpp" "$HOME/.local/src/hyprasnap/main.cpp"
# shellcheck disable=SC2046
g++ -O2 -shared -fPIC -std=c++2b --no-gnu-unique \
    $(pkg-config --cflags pixman-1 libdrm hyprland libinput libudev wayland-server xkbcommon) \
    "$HOME/.local/src/hyprasnap/main.cpp" \
    -o "$PLUGIN_OUT_DIR/libaerosnap.so"

log "Tai, patch va bien dich hyprbars -> $PLUGIN_OUT_DIR/libhyprbars.so..."
TMP_PLUGINS="$(mktemp -d)"
cleanup() {
    rm -rf "$TMP_PLUGINS"
}
trap cleanup EXIT

git clone "$HYPR_PLUGINS_URL" "$TMP_PLUGINS"
HYPR_VER="$(pkg-config --modversion hyprland 2>/dev/null || true)"
if [[ "$HYPR_VER" == 0.57.* ]]; then
    git -C "$TMP_PLUGINS" checkout "$HYPRBARS_057_COMMIT"
else
    warn "Hyprland version la '$HYPR_VER' (khong phai 0.57.x), dung nhanh mac dinh cua hyprland-plugins."
fi

python3 "$REPO_DIR/plugins/hyprbars/patch-barDeco.py" "$TMP_PLUGINS/hyprbars/barDeco.cpp"
make -C "$TMP_PLUGINS/hyprbars" all
install -Dm755 "$TMP_PLUGINS/hyprbars/hyprbars.so" "$PLUGIN_OUT_DIR/libhyprbars.so"

# Live reload if inside active Hyprland session
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && command -v hyprctl >/dev/null 2>&1; then
    log "Nap lai plugin va reload Hyprland..."
    hyprctl plugin unload "$PLUGIN_OUT_DIR/libhyprbars.so" >/dev/null 2>&1 || true
    hyprctl plugin unload "$PLUGIN_OUT_DIR/libaerosnap.so" >/dev/null 2>&1 || true
    hyprctl plugin load "$PLUGIN_OUT_DIR/libhyprbars.so" >/dev/null 2>&1 || true
    hyprctl plugin load "$PLUGIN_OUT_DIR/libaerosnap.so" >/dev/null 2>&1 || true
    hyprctl reload >/dev/null

    if pgrep -x qs >/dev/null 2>&1; then
        log "Khoi dong lai Quickshell (qs -c ii)..."
        hyprctl dispatch 'hl.dsp.exec_cmd("bash -c \"pkill -x qs || true; sleep 0.3; qs -c ii\"")' >/dev/null || true
    fi
fi

echo ""
log "Hoan tat cai dat!"
echo "  - Backup cu:   $BACKUP_DIR"
echo "  - Hyprland:    $HOME/.config/hypr"
echo "  - Plugins:     $PLUGIN_OUT_DIR/libhyprbars.so, $PLUGIN_OUT_DIR/libaerosnap.so"
echo "  - Phim tat:    Alt+F4 (dong), Alt+Tab (chuyen cua so), Super+Mui ten (Snap/Max/Min), Super+S (scratchpad)"
