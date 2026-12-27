#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="$HOME/.local/lib"
BIN_DIR="$HOME/.local/bin"
DBUS_DIR="$HOME/.local/share/dbus-1/services"
SO_PATH="$LIB_DIR/libgtk4-live-css.so"

mkdir -p "$LIB_DIR" "$BIN_DIR" "$DBUS_DIR"

TMP_SO="$SO_PATH.tmp.$$"
trap 'rm -f "$TMP_SO"' EXIT

# Compile to temp file and atomically rename so running GTK 4 apps never hit SIGBUS
gcc -shared -fPIC -O2 -Wall -Wextra -Werror \
    "$SCRIPT_DIR/gtk4-live-css.c" \
    -o "$TMP_SO" \
    -ldl
mv -f "$TMP_SO" "$SO_PATH"

echo "Built $SO_PATH"

# Targeted Nautilus D-Bus service override (covers "Open Containing Folder" & D-Bus launches)
cat > "$DBUS_DIR/org.gnome.Nautilus.service" <<EOF
[D-BUS Service]
Name=org.gnome.Nautilus
Exec=/usr/bin/env LD_PRELOAD=$SO_PATH /usr/bin/nautilus --gapplication-service
EOF
echo "Installed $DBUS_DIR/org.gnome.Nautilus.service"

# Targeted Nautilus CLI wrapper (covers Hyprland binds, terminal, and non-D-Bus launches)
cat > "$BIN_DIR/nautilus" <<'EOF'
#!/bin/sh
SO="$HOME/.local/lib/libgtk4-live-css.so"
if [ -f "$SO" ]; then
    case ":${LD_PRELOAD:-}:" in
        *":$SO:"*) ;;
        *) export LD_PRELOAD="$SO${LD_PRELOAD:+:$LD_PRELOAD}" ;;
    esac
fi
exec /usr/bin/nautilus "$@"
EOF
chmod +x "$BIN_DIR/nautilus"
echo "Installed $BIN_DIR/nautilus"
