#!/bin/bash
# Removes everything install.sh added: the rain engine, command, app, keybinding, autostart line
# and theme-change hook. Your settings and profiles (~/.config/omartrix) are kept unless you pass
# --purge, which also deletes them and the theme folder.
#   ./uninstall.sh [--purge]
ROOT="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
CLI="$ROOT/bin/omartrix"; THEME_DIR="$HOME/.config/omarchy/themes/omartrix-pilled"
"$CLI" screensaver stop >/dev/null 2>&1; "$CLI" stop >/dev/null 2>&1
"$CLI" keybind off >/dev/null 2>&1; "$CLI" autostart off >/dev/null 2>&1
rm -f "$HOME/.config/omarchy/hooks/theme-set.d/omartrix-settle" \
      "$HOME/.local/bin/omartrix" "$HOME/.local/bin/omartrix-studio" \
      "$HOME/.local/share/applications/omartrix-studio.desktop" \
      "$HOME/.local/share/icons/hicolor/scalable/apps/omartrix-studio.svg" \
      "$HOME/.local/share/licenses/omartrix-studio/LICENSE"
rmdir "$HOME/.local/share/licenses/omartrix-studio" 2>/dev/null
echo "Removed the command, app, keybinding, autostart and hook."
if [[ ${1:-} == --purge ]]; then
  rm -rf "$HOME/.config/omartrix"
  if [[ $(omarchy theme current 2>/dev/null) == "Omartrix Pilled" ]]; then
    echo "Your desktop still uses the Omartrix Pilled theme. Switch first (omarchy theme set <name>), then delete $THEME_DIR."
  else rm -rf "$THEME_DIR"; echo "Deleted settings and the theme folder."; fi
else
  echo "Settings kept in ~/.config/omartrix. Switch themes with 'omarchy theme set <name>', then delete $THEME_DIR to finish."
fi
