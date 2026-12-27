#!/usr/bin/env bash
set -euo pipefail

REPO_URL="${NIHIRA_DOTFILES_REPO_URL:-https://github.com/trentquacks/nihira-dotfiles.git}"
INSTALL_DIR="${NIHIRA_DOTFILES_DIR:-$HOME/nihira-dotfiles}"
NIHIRA_SHELL_INSTALL_URL="https://raw.githubusercontent.com/trentquacks/nihira-shell/main/install.sh"

INSTALL_DEPS="false"
BUILD_SHIM="true"
DRY_RUN="false"
UNINSTALL_MODE="false"

usage() {
    cat <<'EOF'
Usage: install.sh [options]

Options:
  --deps        Install missing Arch/AUR packages and nihira-shell before stowing
  --no-shim     Skip building the local GTK 4 / libadwaita live-CSS shim
  --dry-run     Preview planned backups, symlinks, and actions without modifying files
  --uninstall   Unstow dotfiles and remove generated shim/theme artifacts
  -h, --help    Show this help message

Environment:
  NIHIRA_DOTFILES_DIR       Target clone directory (default: ~/nihira-dotfiles)
  NIHIRA_DOTFILES_REPO_URL  Override git repository URL
EOF
}

for arg in "$@"; do
    case "$arg" in
        --deps)      INSTALL_DEPS="true" ;;
        --no-shim)   BUILD_SHIM="false" ;;
        --dry-run)   DRY_RUN="true" ;;
        --uninstall) UNINSTALL_MODE="true" ;;
        -h|--help)   usage; exit 0 ;;
        *)
            echo "error: unknown option '$arg'" >&2
            usage >&2
            exit 1
            ;;
    esac
done

XDG_CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
XDG_DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
XDG_STATE="${XDG_STATE_HOME:-$HOME/.local/state}"
BACKUP_DIR="$XDG_STATE/nihira-dotfiles/backup-$(date +%Y%m%d-%H%M%S)"
BACKED_UP_COUNT=0

log()  { printf '==> %s\n' "$*"; }
note() { printf '    %s\n' "$*"; }
warn() { printf 'warning: %s\n' "$*" >&2; }

run_or_echo() {
    if [[ "$DRY_RUN" == "true" ]]; then
        printf '[dry-run] %s\n' "$*"
    else
        "$@"
    fi
}

# Detect whether we are running from an existing local checkout or via `curl | bash`
ROOT_DIR=""
if [[ -n "${BASH_SOURCE[0]:-}" && -f "${BASH_SOURCE[0]}" ]]; then
    CANDIDATE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
    if [[ -f "$CANDIDATE/.config/hypr/hyprland.lua" && -d "$CANDIDATE/home" ]]; then
        ROOT_DIR="$CANDIDATE"
    fi
fi

if [[ "$UNINSTALL_MODE" == "true" ]]; then
    TARGET_REPO="${ROOT_DIR:-$INSTALL_DIR}"
    if [[ -d "$TARGET_REPO/.config" && -d "$TARGET_REPO/home" ]] && command -v stow >/dev/null 2>&1; then
        log "Unstowing dotfiles from $TARGET_REPO"
        run_or_echo stow -D --no-folding -d "$TARGET_REPO" -t "$XDG_CONFIG" .config
        run_or_echo stow -D --no-folding -d "$TARGET_REPO" -t "$HOME" home
    else
        warn "Repo or stow not found at $TARGET_REPO; skipping unstow"
    fi

    log "Removing generated shim and live GTK theme slots"
    run_or_echo rm -f \
        "$HOME/.local/lib/libgtk4-live-css.so" \
        "$HOME/.local/bin/nautilus" \
        "$XDG_DATA/dbus-1/services/org.gnome.Nautilus.service"
    run_or_echo rm -rf \
        "$XDG_DATA/themes/Nihira-Live-A" \
        "$XDG_DATA/themes/Nihira-Live-B"

    log "Uninstall complete"
    note "Repo preserved at: $TARGET_REPO"
    note "Any previous backups remain in: $XDG_STATE/nihira-dotfiles/"
    exit 0
fi

install_arch_deps() {
    if ! command -v pacman >/dev/null 2>&1; then
        warn "--deps currently supports Arch-based distros (pacman not found); skipping package install"
        return 0
    fi

    local repo_pkgs=(
        git stow gcc python
        hyprland hypridle hyprsunset hyprpolkitagent
        xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
        kitty neovim yazi chafa nautilus firefox
        adwaita-fonts inter-font ttf-space-mono-nerd ttf-nerd-fonts-symbols
    )
    local missing_repo=()
    local pkg
    for pkg in "${repo_pkgs[@]}"; do
        if ! pacman -Qi "$pkg" >/dev/null 2>&1; then
            missing_repo+=("$pkg")
        fi
    done

    if (( ${#missing_repo[@]} > 0 )); then
        log "Installing missing official packages: ${missing_repo[*]}"
        run_or_echo sudo pacman -S --needed --noconfirm "${missing_repo[@]}"
    fi

    local aur_helper=""
    if command -v yay >/dev/null 2>&1; then
        aur_helper="yay"
    elif command -v paru >/dev/null 2>&1; then
        aur_helper="paru"
    fi

    local aur_pkgs=(awww vesktop colloid-gtk-theme-git bibata-cursor-theme-bin)
    local missing_aur=()
    for pkg in "${aur_pkgs[@]}"; do
        if ! pacman -Qi "$pkg" >/dev/null 2>&1; then
            missing_aur+=("$pkg")
        fi
    done

    if (( ${#missing_aur[@]} > 0 )); then
        if [[ -n "$aur_helper" ]]; then
            log "Installing missing AUR packages via $aur_helper: ${missing_aur[*]}"
            run_or_echo "$aur_helper" -S --needed --noconfirm "${missing_aur[@]}"
        else
            warn "No AUR helper (yay/paru) found; install manually: ${missing_aur[*]}"
        fi
    fi

    if ! command -v nihira-shell >/dev/null 2>&1; then
        log "Installing nihira-shell"
        if [[ "$DRY_RUN" == "true" ]]; then
            printf '[dry-run] curl -fsSL %s | bash\n' "$NIHIRA_SHELL_INSTALL_URL"
        else
            curl -fsSL "$NIHIRA_SHELL_INSTALL_URL" | bash
        fi
    fi
}

ensure_repo() {
    if [[ -n "$ROOT_DIR" ]]; then
        return 0
    fi
    if ! command -v git >/dev/null 2>&1; then
        echo "error: git is required for remote install" >&2
        exit 1
    fi
    if [[ -d "$INSTALL_DIR/.git" ]]; then
        log "Updating existing checkout in $INSTALL_DIR"
        run_or_echo git -C "$INSTALL_DIR" pull --ff-only
    elif [[ -e "$INSTALL_DIR" ]]; then
        echo "error: $INSTALL_DIR already exists and is not a git repo (set NIHIRA_DOTFILES_DIR to override)" >&2
        exit 1
    else
        log "Cloning nihira-dotfiles into $INSTALL_DIR"
        run_or_echo git clone --depth 1 "$REPO_URL" "$INSTALL_DIR"
    fi
    ROOT_DIR="$INSTALL_DIR"
}

is_symlink_into_repo() {
    local target="$1"
    [[ -L "$target" ]] || return 1
    local resolved
    resolved="$(readlink -f "$target" 2>/dev/null || true)"
    [[ -n "$resolved" && "$resolved" == "$ROOT_DIR"/* ]]
}

backup_conflicts_for_pkg() {
    local pkg="$1"
    local target_root="$2"
    local src_root="$ROOT_DIR/$pkg"
    [[ -d "$src_root" ]] || return 0

    while IFS= read -r -d '' src_file; do
        local rel="${src_file#"$src_root"/}"
        local dest="$target_root/$rel"
        if [[ -e "$dest" || -L "$dest" ]]; then
            if is_symlink_into_repo "$dest"; then
                continue
            fi
            local bdest="$BACKUP_DIR/$pkg/$rel"
            BACKED_UP_COUNT=$((BACKED_UP_COUNT + 1))
            if [[ "$DRY_RUN" == "true" ]]; then
                printf '[dry-run] backup %s -> %s\n' "$dest" "$bdest"
            else
                mkdir -p "$(dirname -- "$bdest")"
                mv "$dest" "$bdest"
                note "Backed up $dest -> $bdest"
            fi
        fi
    done < <(find "$src_root" \( -type f -o -type l \) -print0)
}

wire_nihira_shell_hook() {
    local cfg_file="$XDG_CONFIG/nihira-shell/config.json"
    if ! command -v python3 >/dev/null 2>&1; then
        warn "python3 not found; set hooks.onThemeChange = \"~/bin/nihira-theme-hook\" in $cfg_file manually"
        return 0
    fi
    if [[ "$DRY_RUN" == "true" ]]; then
        printf '[dry-run] ensure hooks.onThemeChange = "~/bin/nihira-theme-hook" in %s\n' "$cfg_file"
        return 0
    fi

    python3 - "$cfg_file" <<'PYEOF'
import json, os, sys
from pathlib import Path

cfg_path = Path(sys.argv[1])
cfg_path.parent.mkdir(parents=True, exist_ok=True)
data = {}
if cfg_path.is_file():
    try:
        data = json.loads(cfg_path.read_text(encoding="utf-8"))
        if not isinstance(data, dict):
            data = {}
    except Exception:
        data = {}

hooks = data.get("hooks")
if not isinstance(hooks, dict):
    hooks = {}
    data["hooks"] = hooks

if not str(hooks.get("onThemeChange") or "").strip():
    hooks["onThemeChange"] = "~/bin/nihira-theme-hook"
    tmp = cfg_path.parent / f".{cfg_path.name}.tmp.{os.getpid()}"
    try:
        tmp.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
        os.replace(tmp, cfg_path)
    except BaseException:
        tmp.unlink(missing_ok=True)
        raise
    print("    Wired hooks.onThemeChange -> ~/bin/nihira-theme-hook")
else:
    print(f"    Kept existing hooks.onThemeChange = {hooks['onThemeChange']}")
PYEOF
}

if [[ "$INSTALL_DEPS" == "true" ]]; then
    install_arch_deps
fi

ensure_repo

if ! command -v stow >/dev/null 2>&1; then
    echo "error: GNU stow is required (install 'stow' or re-run with --deps)" >&2
    exit 1
fi

run_or_echo mkdir -p "$XDG_CONFIG" "$HOME/bin"

log "Checking for conflicting files"
if [[ -d "$ROOT_DIR" ]]; then
    backup_conflicts_for_pkg "home" "$HOME"
    backup_conflicts_for_pkg ".config" "$XDG_CONFIG"
fi

log "Stowing dotfiles from $ROOT_DIR"
run_or_echo stow --no-folding -d "$ROOT_DIR" -t "$HOME" home
run_or_echo stow --no-folding -d "$ROOT_DIR" -t "$XDG_CONFIG" .config

if [[ "$BUILD_SHIM" == "true" ]]; then
    if [[ -x "$ROOT_DIR/extras/gtk4-live-css/build.sh" ]] && command -v gcc >/dev/null 2>&1; then
        log "Building local GTK 4 / libadwaita live-CSS shim"
        run_or_echo "$ROOT_DIR/extras/gtk4-live-css/build.sh"
    else
        note "Skipping GTK 4 live-CSS shim (gcc not found or build.sh missing)"
    fi
fi

log "Configuring nihira-shell theme hook"
wire_nihira_shell_hook

if command -v nihira-shell >/dev/null 2>&1; then
    log "Syncing active theme"
    run_or_echo nihira-shell theme sync --trigger startup || true
fi

echo ""
log "nihira-dotfiles installed!"
note "Repo: $ROOT_DIR"
if (( BACKED_UP_COUNT > 0 )); then
    note "Backups ($BACKED_UP_COUNT file(s)): $BACKUP_DIR"
fi

MISSING_NOTES=()
for cmd in hyprland nihira-shell kitty nvim nautilus chafa; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        MISSING_NOTES+=("$cmd")
    fi
done
if (( ${#MISSING_NOTES[@]} > 0 )); then
    note "Optional/runtime tools not currently on PATH: ${MISSING_NOTES[*]}"
    note "Re-run with --deps on Arch Linux to install missing packages."
fi
