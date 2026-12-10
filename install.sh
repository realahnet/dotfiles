#!/usr/bin/env bash

set -e

echo "=== Installing Native Packages ==="
sudo pacman -S --needed - < pkglist.txt

echo "=== Symlinking Configurations ==="
mkdir -p ~/.config/fastfetch ~/.config/hypr ~/.config/quickshell ~/.config/wallpapers ~/.config/kitty

ln -sf ~/dotfiles/fastfetch/* ~/.config/fastfetch
ln -sf ~/dotfiles/hypr/* ~/.config/hypr/
ln -sf ~/dotfiles/quickshell/* ~/.config/quickshell
ln -sf ~/dotfiles/wallpapers/* ~/.config/wallpapers/
ln -sf ~/dotfiles/kitty/* ~/.config/kitty

echo "=== Enabling System Dark Theme Preferences ==="
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark'

echo "=== Setting Wallpaper via awww ==="
THEME="mono"
if [ -f ~/.config/hypr/theme.state ]; then
    THEME="$(cat ~/.config/hypr/theme.state)"
fi
[ "$THEME" = "blue" ] || THEME="mono"
awww img "$HOME/.config/wallpapers/$THEME.jpeg"

echo "Done! Restart Hyprland (Quickshell starts with it)."
