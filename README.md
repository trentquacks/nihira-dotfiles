# nihira-dotfiles

Modular Hyprland Lua dotfiles with instant Solid/Glass mode and zero-restart live theming, built for [nihira-shell](https://github.com/trentquacks/nihira-shell).

## Preview

<p align="center">
  <img src="preview/live-switch.gif" alt="Live Solid/Glass toggle and theme sync" width="780"><br>
  <sub>Live Solid ↔ Glass toggle and theme sync across Nautilus, Kitty, Neovim, and Hyprland</sub>
</p>

<table>
  <tr>
    <td align="center" width="50%">
      <img src="preview/hero-glass.png" alt="Glass mode" width="100%"><br>
      <sub>Glass</sub>
    </td>
    <td align="center" width="50%">
      <img src="preview/hero-solid.png" alt="Solid mode" width="100%"><br>
      <sub>Solid</sub>
    </td>
  </tr>
</table>

## Install

```bash
curl -fsSL https://raw.githubusercontent.com/trentquacks/nihira-dotfiles/main/install.sh | bash
```

Conflicting files are automatically backed up to `~/.local/state/nihira-dotfiles/` before stowing. On Arch Linux, pass `--deps` to also install missing packages and `nihira-shell`:

```bash
curl -fsSL https://raw.githubusercontent.com/trentquacks/nihira-dotfiles/main/install.sh | bash -s -- --deps
```

<details>
<summary>Installer options, manual stow, and uninstall</summary>

### Installer flags

```bash
./install.sh --dry-run    # preview backups & actions without changing anything
./install.sh --deps       # install missing Arch/AUR packages + nihira-shell
./install.sh --no-shim    # skip building the local GTK 4 live-CSS shim
./install.sh --uninstall  # unstow dotfiles and remove generated shim/theme slots
```

### Manual install

```bash
git clone https://github.com/trentquacks/nihira-dotfiles.git ~/nihira-dotfiles
cd ~/nihira-dotfiles
stow --no-folding -d ~/nihira-dotfiles -t ~ home
stow --no-folding -d ~/nihira-dotfiles -t ~/.config .config
./extras/gtk4-live-css/build.sh
```

</details>

<details>
<summary>What's included & packages</summary>

### Highlights

- **Hyprland Lua** (`.config/hypr/conf/*.lua`) — modular config with zero-reload `hyprctl eval "NihiraTheme.sync()"` for borders and allowlisted glass opacity.
- **Live theme hook** (`home/bin/nihira-theme-hook`) — keeps Kitty, Neovim, GTK 3 / Firefox (`Nihira-Live-{A,B}`), GTK 4 / Nautilus, Vesktop (in-place `quickCss.css`), Yazi, and Hyprland synced from `nihira-shell`.
- **Local GTK 4 live-CSS shim** (`extras/gtk4-live-css/`) — lightweight `LD_PRELOAD` watcher scoped to Nautilus so open windows reload `gtk-4.0/gtk.css` live without replacing Arch's `gtk4` package.
- **Apps** — Kitty, Neovim, Vesktop (`midnight`), Yazi, Fontconfig, and Bash (with inlined `chafa` banner).

### Packages (Arch)

```bash
# official
sudo pacman -S stow gcc hyprland hypridle hyprsunset hyprpolkitagent \
  xdg-desktop-portal-hyprland xdg-desktop-portal-gtk \
  kitty neovim yazi chafa nautilus firefox \
  adwaita-fonts inter-font ttf-space-mono-nerd ttf-nerd-fonts-symbols

# AUR
yay -S awww vesktop colloid-gtk-theme-git bibata-cursor-theme-bin
```

Shell: [nihira-shell](https://github.com/trentquacks/nihira-shell)

</details>

<details>
<summary>Keybinds</summary>

| Bind | Action |
| :--- | :--- |
| `Super + A` / `Super + E` | Terminal (`kitty`) / File manager (`nautilus`) |
| `Super + P` / `Super + Shift + V` | App launcher / Clipboard (`nihira-shell`) |
| `Super + Shift + G` | Toggle Solid ↔ Glass |
| `Super + Shift + T` / `Super + Shift + W` | Theme picker / Wallpaper picker |
| `Super + L` / `Ctrl + Alt + Del` | Lock screen / Power menu |
| `Super + C` / `Super + V` | Close window / Toggle float (900×700 centered) |
| `Super + G` / `Super + M` | Maximize / Fullscreen |
| `Super + S` / `Super + Shift + S` | Region / Quick fullscreen screenshot (`hyprcapture`) |
| `Super + Shift + H/J/K/L` | Resize active window |
| `Super + 1..0` / `Super + Z` | Switch workspace / Scratchpad |

</details>
