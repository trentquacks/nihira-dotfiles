#
# ~/.bashrc
#

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

# Wrapper for yazi to allow changing directories
function yy() {
    local tmp
    tmp="$(mktemp -t "yazi-cwd.XXXXXX")"
    yazi "$@" --cwd-file="$tmp"
    if cwd="$(cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
        builtin cd -- "$cwd"
    fi
    rm -f -- "$tmp"
}

alias ls='ls --color=auto'
alias grep='grep --color=auto'

bonsai() {
    local state_env="${XDG_STATE_HOME:-$HOME/.local/state}/nihira-shell/theme.env"
    local mode
    mode=$(awk -F= '$1=="MODE" { gsub(/[[:space:]]/, "", $2); print $2; exit }' "$state_env" 2>/dev/null)
    if [[ "$mode" == "light" ]]; then
        command cbonsai --color=28,58,26,24 --time=0.08 -l -i "$@"
    else
        command cbonsai --color=255,255,75,24 --time=0.08 -l -i "$@"
    fi
}

_shell_banner() {
    command -v chafa >/dev/null 2>&1 || return 0
    local img_dir="${XDG_CONFIG_HOME:-$HOME/.config}/bash/img"
    local imgs=()
    local f
    for f in "$img_dir"/*.png "$img_dir"/*.jpg "$img_dir"/*.jpeg "$img_dir"/*.webp; do
        [[ -f "$f" ]] && imgs+=("$f")
    done
    (( ${#imgs[@]} > 0 )) || return 0

    local state_env="${XDG_STATE_HOME:-$HOME/.local/state}/nihira-shell/theme.env"
    local bg
    bg=$(awk -F= '$1=="ACTIVE_BG" { gsub(/[[:space:]]/, "", $2); print $2; exit }' "$state_env" 2>/dev/null)
    bg=${bg:-#000000}

    local chosen="${imgs[RANDOM % ${#imgs[@]}]}"
    chafa -f symbols --symbols vhalf --bg "$bg" --size 40x40 "$chosen"
}

bind 'TAB:menu-complete'
bind '"\e[Z": menu-complete-backward'

PS1='\W \[\e[34m\] \[\e[0m\]'

export EDITOR=nvim
case ":$PATH:" in *":$HOME/go/bin:"*) ;; *) export PATH="$PATH:$HOME/go/bin" ;; esac
case ":$PATH:" in *":$HOME/.spicetify:"*) ;; *) export PATH="$PATH:$HOME/.spicetify" ;; esac
case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) export PATH="$HOME/.local/bin:$PATH" ;; esac

_shell_banner
_uptime=$(awk '{print int($1/3600) "h " int(($1%3600)/60) "m " int($1%60) "s"}' /proc/uptime)
_day=$(date +%a)
printf '\033[34m✦\033[0m %s\033[34m  ᶻ 𝗓 𐰁 \033[0m%s\033[34m  ོ༘₊\033[0m %s\n\n' "$USER" "$_uptime" "$_day"
unset _uptime _day
