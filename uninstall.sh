#!/bin/bash
# Removes the Night City theme and restores what it changed.
#   ./uninstall.sh [--theme <name>]   Theme to switch to (default: the one you had before)
set -euo pipefail

OMARCHY_CONFIG=$HOME/.config/omarchy
STATE_DIR=$HOME/.local/state/night-city-omarchy

theme=""
while (( $# > 0 )); do
  case $1 in
    --theme) theme=${2:?--theme needs a name}; shift 2 ;;
    -h | --help) sed -n 2,3p "$0" | cut -c3-; exit 0 ;;
    *) echo "Unknown option: $1" >&2; exit 1 ;;
  esac
done
[[ -n $theme ]] || theme=$(cat "$STATE_DIR/previous-theme" 2>/dev/null || echo tokyo-night)

# The hook undoes its own changes when leaving the theme, so it must still be there.
current=$(omarchy theme current)
if [[ $current == "Night City" || $current == night-city ]]; then
  echo "==> Switching to $theme"
  omarchy theme set "$theme"
fi

echo "==> Removing files"
rm -f "$OMARCHY_CONFIG/hooks/theme-set.d/00-night-city-exit" "$OMARCHY_CONFIG/hooks/theme-set.d/zz-night-city-enter" \
  "$OMARCHY_CONFIG/hooks/post-boot.d/night-city-greeting"
rm -rf "$OMARCHY_CONFIG/themes/night-city" "$HOME/.local/share/icons/NightCity" "$HOME/.local/share/fonts/night-city"
rm -rf "$OMARCHY_CONFIG"/plugins/nightcity.* "$OMARCHY_CONFIG/plugins/nightcity-kit"
rm -f "$HOME/.config/fontconfig/conf.d/60-nightcity-ui.conf"
[[ ! -f $STATE_DIR/wallpapers-installed ]] || rm -rf "$OMARCHY_CONFIG/backgrounds/night-city"
# Toggle state only; the hook already removed what it saved when the theme was switched away.
for state in optics sfx-off districts-off ghostty-crt.conf deck.json deck-model; do
  rm -f "$HOME/.local/state/omarchy/night-city-$state"
done
fc-cache -f >/dev/null 2>&1 || true
omarchy-shell shell rescanPlugins >/dev/null 2>&1 || true

rm -rf "$STATE_DIR"
echo "==> Restarting the shell"
omarchy restart shell

echo "==> Done. Packages it installed were left in place."
