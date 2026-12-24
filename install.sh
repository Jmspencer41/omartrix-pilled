#!/bin/bash
# Omartrix Pilled installer. Run it once after `omarchy theme install <repo-url>`, or from any
# clone of the repo. It sets up everything: the `omartrix` command, the Omartrix Studio app, a
# keybinding for the app, autostart, and the live rain itself.
#
#   ./install.sh [options]
#     --no-app         skip building the Omartrix Studio app
#     --no-keybind     don't add a keybinding for the app
#     --no-autostart   don't start the rain at login
#     --no-apply       don't switch the desktop to the theme
#     --no-start       don't start the rain now
#     -y, --yes        install missing packages without asking
set -euo pipefail
ROOT="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
APP=1; KEYBIND=1; AUTOSTART=1; APPLY=1; START=1; YES=0
for a in "$@"; do case $a in
  --no-app) APP=0 ;; --no-keybind) KEYBIND=0 ;; --no-autostart) AUTOSTART=0 ;; --no-apply) APPLY=0 ;;
  --no-start) START=0 ;; -y|--yes) YES=1 ;;
  -h|--help) sed -n 2,12p "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
  *) echo "Unknown option: $a (try --help)" >&2; exit 1 ;; esac; done

say()  { printf '\033[32m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[33m!!\033[0m  %s\n' "$*" >&2; }

# ---- 1. Omarchy and its tools
missing=(); for c in qs jq gum hyprctl omarchy; do command -v "$c" >/dev/null || missing+=("$c"); done
if ((${#missing[@]})); then
  echo "Missing: ${missing[*]}. Omartrix Pilled is made for Omarchy (it provides Quickshell, jq, gum and Hyprland)." >&2
  exit 1
fi

# ---- 2. Packages: the katakana font, and what the app needs to build
need=(); app_need=()
pacman -Q noto-fonts-cjk >/dev/null 2>&1 || need+=(noto-fonts-cjk)
if ((APP)); then
  for p in base-devel cmake qt6-base qt6-declarative qt6-svg qt6-wayland; do pacman -Q "$p" >/dev/null 2>&1 || app_need+=("$p"); done
fi
all_need=("${need[@]}" "${app_need[@]}")
if ((${#all_need[@]})); then
  say "Needed packages: ${all_need[*]}"
  go=$YES
  if ((!YES)) && [[ -t 0 ]]; then read -rp "Install them now? [Y/n] " r; [[ ${r:-Y} =~ ^[Yy] ]] && go=1; fi
  if ((go)); then omarchy pkg add "${all_need[@]}" || warn "Package install failed."
  else
    warn "Skipping package install."
    ((${#app_need[@]})) && { warn "Without ${app_need[*]} the app can't be built; skipping it."; APP=0; }
  fi
fi

# ---- 3. Theme files
THEME_DIR="$HOME/.config/omarchy/themes/omartrix-pilled"
if [[ "$ROOT" == "$THEME_DIR" ]]; then
  say "Theme is already in place ($THEME_DIR)"
  # The pill switcher rewrites colors.toml here; keep that from showing up as a git change.
  [[ -d $ROOT/.git ]] && git -C "$ROOT" update-index --skip-worktree colors.toml 2>/dev/null || true
else
  say "Copying theme files to $THEME_DIR"
  mkdir -p "$THEME_DIR"
  cp -r "$ROOT/colors.toml" "$ROOT/backgrounds" "$ROOT/pills" "$THEME_DIR/"
  [[ -f $ROOT/preview.png ]] && cp "$ROOT/preview.png" "$THEME_DIR/"
fi

# ---- 4. The command
say "Linking the omartrix command into ~/.local/bin"
mkdir -p "$HOME/.local/bin"; ln -sf "$ROOT/bin/omartrix" "$HOME/.local/bin/omartrix"
case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) warn "$HOME/.local/bin is not on your PATH; add it to use the omartrix command." ;; esac
export PATH="$HOME/.local/bin:$PATH"

# ---- 5. The app
APP_OK=0
if ((APP)); then
  say "Building Omartrix Studio (takes a minute)"
  if (cd "$ROOT/app" && cmake -S . -B build -DCMAKE_BUILD_TYPE=Release >/dev/null && cmake --build build -j"$(nproc)" >/dev/null && cmake --install build --prefix "$HOME/.local" >/dev/null); then
    say "Installed Omartrix Studio (it is in the app launcher)"; APP_OK=1
  else
    warn "The app failed to build. Everything else still works; run ./install.sh again to retry."; KEYBIND=0
  fi
fi

# ---- 6. Keep the live rain in charge of the background after every theme change
hook=$(mktemp -d)/omartrix-settle
printf '#!/bin/bash\n# Installed by Omartrix Pilled: once the live rain runs, swap the theme'"'"'s rain video for a still,\n# and run the engine / bind the Omartrix Studio key only while the Omartrix Pilled theme is active.\n[[ ${1:-} == omartrix-pilled ]] && "$HOME/.local/bin/omartrix" settle\n"$HOME/.local/bin/omartrix" sync "${1:-}" >/dev/null 2>&1\nexit 0\n' >"$hook"
omarchy hook install theme-set "$hook" >/dev/null && say "Installed the theme-change hook"
rm -rf "$(dirname "$hook")"

# ---- 7. Keybinding and autostart
if ((KEYBIND)); then omartrix keybind on || warn "Keybinding skipped (see above). Choose one with: omartrix keybind set \"SUPER + ALT + M\""; fi
((AUTOSTART)) && omartrix autostart on

# ---- 8. Apply and start
((APPLY)) && { say "Applying the theme"; omarchy theme set "Omartrix Pilled" >/dev/null; }
omartrix keybind sync >/dev/null 2>&1 || true
((START)) && { say "Starting the rain"; omartrix start; }

key=$(omartrix keybind | sed -n 's/^Keybinding: \(.*\) opens.*/\1/p')
echo
if ((START)); then echo "Done. The rain is live."; else echo "Done. Start the rain with: omartrix start"; fi
echo "  omartrix            settings menu in the terminal"
((APP_OK)) && echo "  omartrix-studio     the settings app${key:+  ($key)}"
if [[ -n $key ]]; then
  echo "  Keybinding: $key opens Omartrix Studio (only while the Omartrix Pilled theme is active)"
  omarchy-notification-send "Omartrix Pilled installed" "Press $key to open Omartrix Studio. It works while the Omartrix Pilled theme is active." 2>/dev/null || true
fi
echo "  omartrix doctor     check that everything is in place"
