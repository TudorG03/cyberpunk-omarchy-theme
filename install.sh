#!/bin/bash
# Installs the Night City theme for Omarchy. Run it again to update.
#   ./install.sh [--yes] [--no-wallpapers]
set -euo pipefail

REPO=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
OMARCHY_CONFIG=$HOME/.config/omarchy
THEME_DIR=$OMARCHY_CONFIG/themes/night-city
WALLPAPERS=$OMARCHY_CONFIG/backgrounds/night-city
FONTS_DIR=$HOME/.local/share/fonts/night-city
ICONS_DIR=$HOME/.local/share/icons
FONTCONFIG=$HOME/.config/fontconfig/conf.d/60-nightcity-ui.conf
STATE_DIR=$HOME/.local/state/night-city-omarchy
TESTED_OMARCHY=4
TESTED_HYPRLAND=0.56
PACKAGES=(jq fd fastfetch wl-clipboard imagemagick pipewire yaru-icon-theme ttf-jetbrains-mono-nerd)

ASSUME_YES=0 WITH_WALLPAPERS=1
for arg in "$@"; do
  case $arg in
    --yes | -y) ASSUME_YES=1 ;;
    --no-wallpapers) WITH_WALLPAPERS=0 ;;
    -h | --help) sed -n 2,3p "$0" | cut -c3-; exit 0 ;;
    *) echo "Unknown option: $arg" >&2; exit 1 ;;
  esac
done

say() { printf '\033[1m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[33mWarning:\033[0m %s\n' "$*" >&2; }
die() { printf '\033[31mError:\033[0m %s\n' "$*" >&2; exit 1; }

confirm() {
  (( ASSUME_YES )) && return 0
  [[ -t 0 ]] || die "$1 Re-run with --yes to accept."
  read -rp "$1 [y/N] " reply
  [[ $reply == [yY]* ]]
}

# Preflight
(( EUID != 0 )) || die "Run this as your normal user, not root."
command -v omarchy >/dev/null || die "Omarchy was not found. This theme only works on Omarchy."
command -v hyprctl >/dev/null || die "Hyprland was not found."
hyprctl version >/dev/null 2>&1 || die "Run this from inside your Hyprland session."
omarchy-shell shell ping >/dev/null 2>&1 || die "The Omarchy shell is not running. Try: omarchy restart shell"

omarchy_version=$(omarchy version | cut -d- -f1)
hyprland_version=$(hyprctl version -j | jq -r .version 2>/dev/null || hyprctl version | awk 'NR == 1 { print $2 }')
if [[ ${omarchy_version%%.*} != "$TESTED_OMARCHY" || $hyprland_version != "$TESTED_HYPRLAND"* ]]; then
  warn "Tested on Omarchy $TESTED_OMARCHY.x with Hyprland $TESTED_HYPRLAND.x; you have Omarchy $omarchy_version with Hyprland $hyprland_version."
  warn "A failed reload can be undone with ./uninstall.sh."
fi

missing=()
for package in "${PACKAGES[@]}"; do
  pacman -Q "$package" >/dev/null 2>&1 || missing+=("$package")
done
plugin_count=$(find "$REPO/plugins" -mindepth 1 -maxdepth 1 -type d -name 'nightcity.*' | wc -l)

say "This will:"
(( ${#missing[@]} == 0 )) || echo "  - install packages (needs sudo): ${missing[*]}"
(( ! WITH_WALLPAPERS )) || echo "  - download 17 community wallpapers from wallhaven.cc into $WALLPAPERS (skip with --no-wallpapers)"
echo "  - add the Night City theme, $plugin_count shell plugins, two theme hooks, a login greeting, a cursor theme and the NightCity UI font"
echo "  - back up your shell.json to $STATE_DIR, then switch to the theme"
echo "  Plugins, hooks and the theme run as your user, so read them first if you don't trust this repo."
confirm "Continue?" || { echo "Nothing changed."; exit 0; }

# Remembered before anything changes, so uninstalling can put it back.
mkdir -p "$STATE_DIR/backup"
if [[ ! -f $STATE_DIR/previous-theme ]]; then
  current=$(omarchy theme current)
  if [[ $current != "Night City" && $current != night-city ]]; then
    echo "$current" >"$STATE_DIR/previous-theme"
  fi
  cp "$OMARCHY_CONFIG/shell.json" "$STATE_DIR/backup/shell.json"
fi

if (( ${#missing[@]} > 0 )); then
  say "Installing packages"
  omarchy pkg add "${missing[@]}"
fi

say "Copying files"
mkdir -p "$OMARCHY_CONFIG/themes" "$OMARCHY_CONFIG/plugins" "$OMARCHY_CONFIG/hooks/theme-set.d" \
  "$OMARCHY_CONFIG/hooks/post-boot.d" "$ICONS_DIR" "$FONTS_DIR" "${FONTCONFIG%/*}"

# Copied rather than cloned: Omarchy drops a cloned theme's hyprland.lua and ghostty.conf,
# which are most of this theme, and the copy has no .git so it counts as the user's own.
rm -rf "$THEME_DIR"
cp -r "$REPO/theme" "$THEME_DIR"

for plugin in "$REPO"/plugins/*/; do
  id=$(basename "$plugin")
  if [[ -f $plugin/manifest.json ]]; then
    omarchy plugin validate "$plugin" >/dev/null || die "Plugin $id failed validation."
  fi
  rm -rf "${OMARCHY_CONFIG:?}/plugins/$id"
  cp -r "$plugin" "$OMARCHY_CONFIG/plugins/$id"
done

# The same hook twice: leaving runs first and entering runs last, around any other theme's hook.
install -m 755 "$REPO/hooks/night-city" "$OMARCHY_CONFIG/hooks/theme-set.d/00-night-city-exit"
install -m 755 "$REPO/hooks/night-city" "$OMARCHY_CONFIG/hooks/theme-set.d/zz-night-city-enter"
install -m 755 "$REPO/hooks/night-city-greeting" "$OMARCHY_CONFIG/hooks/post-boot.d/night-city-greeting"

rm -rf "$ICONS_DIR/NightCity"
cp -a "$REPO/icons/NightCity" "$ICONS_DIR/NightCity"
cp "$REPO"/fonts/* "$FONTS_DIR/"
cp "$REPO/fontconfig/60-nightcity-ui.conf" "$FONTCONFIG"
fc-cache -f "$FONTS_DIR" >/dev/null

if (( WITH_WALLPAPERS )); then
  say "Downloading community wallpapers"
  [[ -d $WALLPAPERS ]] || touch "$STATE_DIR/wallpapers-installed"
  "$REPO/tools/fetch-wallpapers" "$WALLPAPERS" "$THEME_DIR/holocall/johnny.png" >/dev/null ||
    warn "Some wallpapers could not be downloaded; the theme's own wallpapers still work."
fi

say "Loading the plugins"
omarchy-shell shell rescanPlugins >/dev/null
for (( attempt = 0; attempt < 100; attempt++ )); do
  found=$(omarchy plugin list --json | jq '[.[] | select(.id | startswith("nightcity."))] | length')
  (( found == plugin_count )) && break
  sleep 0.1
done
(( found == plugin_count )) || die "The shell only found $found of $plugin_count plugins."

say "Applying the theme"
omarchy theme set night-city

# Plugins that replace a built-in (the OSD) only take over its IPC target after a restart.
say "Restarting the shell"
omarchy restart shell

errors=$(hyprctl configerrors 2>/dev/null || true)
if [[ -n ${errors//[[:space:]]/} && $errors != "no errors"* ]]; then
  warn "Hyprland reported config errors:"
  echo "$errors" >&2
fi

say "Done. Press Super+Space for the deck, ? inside it for help, and use ./uninstall.sh to remove it."
