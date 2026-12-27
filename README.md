# Preview
[![image](./preview/preview1.png)](https://github.com/trentquacks/transparent-arch-theme/blob/main/preview/preview1.png?raw=true)

# What
Hyprland dotfiles with modular Lua configuration (`hyprland.lua` + `conf/*.lua`), live Solid/Glass switching, and synced desktop theming via `nihira-shell` and `bin/nihira-theme-hook`.

# Installation
Requires `stow`. Back up any conflicting files (like `~/.bashrc`) first.

```bash
git clone https://github.com/trentquacks/transparent-arch-theme.git ~/dotfiles
mkdir -p ~/.config

stow --no-folding -d ~/dotfiles -t ~ home
stow --no-folding -d ~/dotfiles -t ~/.config .config

# Optional: build the local GTK 4 / libadwaita live-CSS watcher shim for Nautilus
./extras/gtk4-live-css/build.sh
```

Set `hooks.onThemeChange` in `~/.config/nihira-shell/config.json` to `~/bin/nihira-theme-hook`.

# Packages

### wm
```bash
hyprland hypridle hyprsunset hyprpm hyprpicker hyprpolkitagent xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
```

### shell
```bash
nihira-shell awww
```

### terminal
```bash
kitty neovim yazi chafa
```

### apps
```bash
nautilus firefox vesktop
```

### theming
```bash
colloid-gtk-theme-git bibata-cursor-theme-bin adwaita-fonts inter-font ttf-space-mono-nerd ttf-nerd-fonts-symbols
```

# Notes
- Hyprland config is split into modular Lua files under `.config/hypr/conf/`; theme borders and glass opacity sync live via `hyprctl eval "NihiraTheme.sync()"` without a full config reload.
- `home/bin/nihira-theme-hook` keeps Kitty, Neovim, GTK 3 / Firefox (`Nihira-Live-{A,B}` alternating themes), GTK 4 / libadwaita, Vesktop (`quickCss.css` in-place), Yazi, and Hyprland in sync.
- `extras/gtk4-live-css/` provides a lightweight local `LD_PRELOAD` watcher for open Nautilus windows without replacing Arch's system `gtk4` package.
