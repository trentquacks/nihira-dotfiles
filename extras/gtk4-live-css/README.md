# gtk4-live-css (local `LD_PRELOAD` shim)

A lightweight (~180-line C) `LD_PRELOAD` shim that watches `$XDG_CONFIG_HOME/gtk-4.0/gtk.css` and live-reloads it inside running GTK 4 / libadwaita applications (like Nautilus) **without** replacing Arch's official `gtk4` package.

## Why?

- Upstream GTK 4 reads `~/.config/gtk-4.0/gtk.css` strictly once at startup.
- Libadwaita ignores `org.gnome.desktop.interface gtk-theme` changes (forcing `Adwaita-empty`).
- This shim links **only** against `-ldl` (no `libgtk-4` link dependency), guards against GTK 3 apps via runtime symbol lookup, and uses a `GFileMonitor` on `~/.config/gtk-4.0/` so atomic `os.replace()` writes reload live in ~60 ms.
- Survives `pacman -Syu` upgrades to `gtk4` without recompiling GTK.

## Install

```bash
./build.sh
```

This compiles `~/.local/lib/libgtk4-live-css.so` and wires it specifically for **Nautilus** (via `~/.local/share/dbus-1/services/org.gnome.Nautilus.service` and `~/.local/bin/nautilus`), keeping global `LD_PRELOAD` clean so 32-bit games/Wine and `systemd` services are unaffected.

## Apply to Another GTK 4 App

```bash
LD_PRELOAD="$HOME/.local/lib/libgtk4-live-css.so" <your-gtk4-app>
```

## Debugging

```bash
GTK_LIVE_CSS_DEBUG=1 nautilus
```
