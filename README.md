# Omartrix Pilled

[![Listed on Omarchy Theme Marketplace](https://themes.omarchy.org/badge-logo.svg)](https://themes.omarchy.org/themes/omartrix-pilled)

**A live code-rain wallpaper and a matching theme for [Omarchy](https://omarchy.org).**
The rain is drawn by your GPU in real time behind your windows, you choose the **green**, **red** or
**blue** pill and the whole desktop follows, and you can change every detail from a terminal menu or
a desktop app.

> **Installed this from the Omarchy Theme Marketplace?** That only brings the colors and a looping video,
> not the scripts. For the live rain, the `omartrix` command and the settings app, pull the full project from
> GitHub and run its installer once, as described in [Install](#install):
> `git clone https://github.com/Jmspencer41/omartrix-pilled ~/.local/share/omartrix-pilled && ~/.local/share/omartrix-pilled/install.sh`

![Omartrix Pilled: green pill](docs/hero-green.jpg)

<p align="center"><img src="docs/rain.gif" alt="The rain, moving" width="640"></p>

> Omartrix Pilled is an independent, open-source project. It is **not affiliated with, endorsed by or
> connected to any film, studio or rights holder.** The shader, glyph sets, palettes and wallpapers
> are all original work made for this project.

## Contents

[Install](#install) · [What the installer does](#what-the-installer-does) · [Using it](#using-it) ·
[The three pills](#the-three-pills) · [Features](#features) · [Commands](#commands) · [Settings](#settings) ·
[Troubleshooting](#troubleshooting) · [Uninstall](#uninstall) · [How it works](#how-it-works) · [License](#license)

## Install

You need Omarchy. Everything else (Quickshell, Hyprland, `jq`, `gum`) comes with it.

```bash
git clone https://github.com/Jmspencer41/omartrix-pilled ~/.local/share/omartrix-pilled
~/.local/share/omartrix-pilled/install.sh
```

That's all. The installer sets up the live rain, the `omartrix` command, the Omartrix Studio app, a
keybinding and autostart, applies the theme and starts the rain. **Keep that folder:** the
`omartrix` command runs from it. To update later, run `git pull` in it and then `./install.sh` again.

### Already installed the theme from the Omarchy marketplace (or `omarchy theme install`)?

Those installs only bring the theme files: the colors and a short looping rain video, which is why
you see moving rain even before anything else is set up. They don't include the scripts, the live
rain or the app. Run the two commands above to add them; the installer reuses the theme you already
have.

If you installed with `omarchy theme install https://github.com/Jmspencer41/omartrix-pilled`, the
whole repository is already in `~/.config/omarchy/themes/omartrix-pilled`, so just run
`./install.sh` from there.

If a package is missing, the installer lists it and asks before installing it with `omarchy pkg add`.
Add `-y` to skip the question.

### Requirements

| What | Why | Notes |
| --- | --- | --- |
| Omarchy (Hyprland, Quickshell, `jq`, `gum`) | The theme, the engine and the menu | Developed on Omarchy 4.6 with Hyprland 0.57 and Quickshell 0.3 |
| `noto-fonts-cjk` | The katakana characters | Without it the katakana set draws blank cells. Other sets still work |
| `base-devel`, `cmake`, `qt6-base`, `qt6-declarative`, `qt6-svg`, `qt6-wayland` | Building the Omartrix Studio app | Only needed for the app. Skip it with `--no-app` |
| A GPU with working Vulkan or OpenGL | Drawing the shader | Any recent integrated GPU is fine |

### Installer options

```text
./install.sh [options]
  --no-app         skip building the Omartrix Studio app
  --no-keybind     don't add a keybinding for the app
  --no-autostart   don't start the rain at login
  --no-apply       don't switch the desktop to the theme
  --no-start       don't start the rain now
  -y, --yes        install missing packages without asking
```

You can re-run it at any time; it is safe to repeat.

## What the installer does

It never touches anything outside the list below, and `./uninstall.sh` reverses all of it.

1. Installs missing packages (asks first).
2. Puts the theme in `~/.config/omarchy/themes/omartrix-pilled` (copies it there unless it is already).
3. Links the `omartrix` command into `~/.local/bin`.
4. Builds Omartrix Studio and installs it under `~/.local`, so it shows up in the app launcher.
5. Adds a theme-change hook (`~/.config/omarchy/hooks/theme-set.d/omartrix-settle`). Once the live
   rain is running it swaps the theme's rain video for a still image, so a video isn't decoding
   behind the live rain.
6. **Adds a keybinding that opens the app: `Super + Shift + M`.** If something already uses that key
   (Omarchy's own Music shortcut does on some setups) it picks `Super + Ctrl + M`, then
   `Super + Alt + M`. It never replaces an existing binding. The line is marked
   `-- omartrix-keybind` in `~/.config/hypr/bindings.lua`; change the key any time with
   `omartrix keybind set "SUPER + ALT + M"`, or remove it with `omartrix keybind off`.
7. Adds one line to `~/.config/hypr/autostart.lua` (marked `-- omartrix-autostart`) so the rain
   starts at login.
8. Applies the theme and starts the rain.

Both config files are edited by appending marked lines, and a backup (`bindings.lua.bak.<time>`) is
made the first time `bindings.lua` is touched.

## Using it

| To do this | Do this |
| --- | --- |
| Open the settings app | `Super + Shift + M`, or launch **Omartrix Studio** from the app launcher |
| Open the terminal menu | Run `omartrix` |
| Switch pill | `omartrix pill red` (or `green`, `blue`), or the **Colors & pills** page |
| Change one setting | `omartrix set speed 1.8`, or use the app |
| Stop or start the rain | `omartrix stop` / `omartrix start` |
| Check everything is in place | `omartrix doctor` |

The app, the menu and the `set` command all edit the same file,
`~/.config/omartrix/config.json`, and the rain reloads it the instant it changes. There is no
"apply" button.

<table>
<tr>
<td><img src="docs/app-look.png" alt="Omartrix Studio, Look page"></td>
<td><img src="docs/cli-menu.png" alt="The omartrix terminal menu"></td>
</tr>
<tr><td align="center">Omartrix Studio (keys: <code>1</code>-<code>8</code> sections, <code>↑</code> <code>↓</code>, <code>?</code> help, <code>Q</code> quit)</td>
<td align="center">The terminal menu: <code>omartrix</code></td></tr>
</table>

## The three pills

A pill recolors the rain, the bar, window borders, terminals and apps together.

| Green | Red | Blue |
| :---: | :---: | :---: |
| ![Green pill](docs/wall-green.jpg) | ![Red pill](docs/wall-red.jpg) | ![Blue pill](docs/wall-blue.jpg) |

![Red pill desktop](docs/hero-red.jpg)
![Blue pill desktop](docs/hero-blue.jpg)

## Features

- **Live rain, not a video.** A shader renders it in real time, so there is no visible loop and every
  setting applies instantly. The rain shows in the gaps between your windows.
- **Character sets:** katakana, binary, hex, alphabet, mixed code, braille, runes, or your own text.
- **Look:** density, tail length, fall direction (down, up, left or right), speed, glyph size, glow,
  head brightness, flicker, accent columns, and three parallax depth layers.
- **The rain can spell things.** It writes the time, a message of your choice, or both, either
  now and then or permanently (alternating every few seconds to minutes). You choose how strongly
  the text stands out.

  | The time | A message |
  | :---: | :---: |
  | ![The time](docs/wall-clock.jpg) | ![A message](docs/wall-message.jpg) |

- **Old-monitor look.** Vignette, scan lines, color fringing and a curved-glass effect, each a slider.
  `omartrix crt mild` or `omartrix crt full` for a quick preset.

  ![CRT look](docs/wall-crt.jpg)

- **Reactions** (each one can be switched off):
  CPU load speeds the rain up, a low battery turns it red and pulsing, notifications send a burst
  through it, and night shift tints it amber in the evening.
- **Glitch bursts**, now and then.
- **Terminal screensaver.** After the machine has been idle, the rain opens fullscreen in a terminal
  on every monitor. Any key or mouse movement closes it. Turn it on with
  `omartrix screensaver on 10` (minutes), or in the app's Engine page. Omarchy has its own
  screensaver that starts first (150 seconds by default); turn it off with
  `omarchy toggle screensaver` if you want this one to take over. It works with foot, Alacritty, Kitty
  and Ghostty and respects idle inhibitors such as video players.
- **Run it in any terminal:** `omartrix term` (press `q` to quit).
- **Profiles:** save a look, load it later, or shuffle between saved looks every few minutes.
- **Several monitors.** Each monitor gets its own rain sized to its resolution, scale and aspect
  ratio. A fullscreen window pauses only the monitor it covers.
- **Light on resources.** The rain does **not** pause on battery. It pauses only when something
  covers the whole screen (a fullscreen window) or the screen is locked. Cap the frame rate in the
  Performance page if you want it lighter still.

## Commands

| Command | What it does |
| --- | --- |
| `omartrix` | Interactive menu |
| `omartrix start` / `stop` / `restart` / `status` | Control the rain engine |
| `omartrix pill green\|red\|blue` | Recolor the rain and the whole theme |
| `omartrix preset <name>` | `katakana binary hex alphabet code braille runes custom` |
| `omartrix set <key> <value>` / `get` / `unset` / `show` | Edit any setting |
| `omartrix crt off\|mild\|full` | Old-monitor look |
| `omartrix term` | The rain in the current terminal (`q` to quit) |
| `omartrix screensaver on [min]\|off\|start\|stop\|status` | Terminal screensaver |
| `omartrix profile save\|load\|delete\|list <name>` | Saved looks |
| `omartrix profile shuffle <minutes\|off>` | Rotate through saved looks |
| `omartrix autostart [on\|off]` | Start the rain at login |
| `omartrix keybind [on\|off\|set "<keys>"]` | The key that opens the app |
| `omartrix doctor` | Check that everything is in place |
| `omartrix version` | Show the version |

## Random

`omartrix random` (or **Randomize now** in Omartrix Studio, on the *Random & profiles* page) rolls a new look:
pill, characters, rain and CRT. Reactions, performance and the reveal text are never touched.

- **How wild** (`--variance 0..1`): low keeps the pill and characters and nudges each slider a little; high
  changes them too and throws the sliders anywhere (within sensible limits).
- **Keep these as they are** (`--lock colors,characters,rain,crt`): groups to leave alone.
- **Undo** (`omartrix random --undo`) goes back one step.
- **Change the look by itself**: `omartrix set randomEvery login|daily|weekly|monthly`. While the engine
  runs, a new pill and look are picked on that schedule (a notification tells you). It never switches your
  Omarchy theme away from another theme: if Omartrix Pilled is not the active theme, only the rain changes.

## Settings

Stored in `~/.config/omartrix/config.json`. Any key can be set with `omartrix set <key> <value>`.

| Key | Meaning | Default |
| --- | --- | --- |
| `preset`, `chars` | Character set, or your own characters (`preset` = `custom`) | `katakana` |
| `density` `tail` `speed` `size` | Column share, trail length, fall speed, glyph size | 0.85, 1, 1, 1 |
| `direction` | Which way the rain falls: `down`, `up`, `left` or `right` | `down` |
| `glow` `head` `flicker` | Halo, leading glyph, glyph change rate | 0.6, 1, 2 |
| `depth` | Three parallax layers | `true` |
| `color` `accentA` `accentB` `accentPct` | Rain color, accent colors, share of accent columns | green, red, blue, 0.1 |
| `glitch` `glitchEvery` | Glitch strength and rarity | 0 |
| `reveal` `message` `revealEvery` `revealHold` | `off\|clock\|message\|both`, text, seconds between, seconds held | `off` |
| `revealStrength` | How strongly the text stands out (0.1 to 1) | 0.5 |
| `revealForever` | Keep the time or message up permanently; with `both`, switch every `revealEvery` seconds | `false` |
| `crtVignette` `scanlines` `crtFringe` `crtCurve` | Edge darkening, scan lines, color fringing, screen curve | off |
| `reactCpu` `cpuGain` | CPU reaction and its strength | `true`, 1.5 |
| `reactBattery` `batteryLow` | Red pulse when discharging below this percent | `true`, 20 |
| `reactNotify` | Burst on desktop notifications | `true` |
| `nightShift` `nightColor` | Amber tint in the evening | `false` |
| `screensaver` `screensaverAfter` | Terminal screensaver on/off, seconds idle before it starts (minimum 30) | off, 300 |
| `randomVariance` `randomLock` `randomEvery` | Randomizer: how wild (0 to 1), groups to keep, schedule | 0.6, none, `off` |
| `fps` | Frame cap, 0 matches the display | 0 |
| `pauseFullscreen` `pauseLocked` | Pause when covered by a fullscreen window / the lock screen | `true` |

## Troubleshooting

**Run `omartrix doctor` first.** It lists what is installed and what is missing.

- **Only a still image, or only the looping video, no live rain.** The engine isn't running. Run
  `omartrix start`. To start it at every login: `omartrix autostart on`.
- **Katakana shows empty squares or nothing.** Install the CJK font: `omarchy pkg add noto-fonts-cjk`.
  Other character sets don't need it.
- **The key does nothing.** Run `omartrix keybind` to see which key was chosen. Change it with
  `omartrix keybind set "SUPER + ALT + M"`. Hyprland reloads on save; check `hyprctl configerrors`.
- **The app didn't build.** Install the Qt packages from the table above and run `./install.sh` again.
  Everything except the app works without it.
- **Rain stops while a video plays.** That is the fullscreen pause: the rain stops only on a monitor
  that a window fully covers. Turn it off in Performance (`pauseFullscreen`).
- **Two monitors.** Tested on a virtual second monitor with a different resolution and aspect ratio.
  If you see something off on real hardware, please open an issue and include `hyprctl monitors`.

## Uninstall

```bash
cd ~/.local/share/omartrix-pilled               # or wherever you cloned it
./uninstall.sh                                  # removes the command, app, keybinding, autostart and hook
```

Your settings in `~/.config/omartrix` are kept. Add `--purge` to delete them and the theme folder too.
Switch your desktop to another theme first (`omarchy theme set <name>`) if you want the theme folder
removed.

## How it works

- `engine/` is a [Quickshell](https://quickshell.org) layer-shell window per monitor with a fragment
  shader (`rain.frag`, compiled to `rain.frag.qsb`). It sits behind all windows and above Omarchy's
  own wallpaper layer. `sensors.sh` reports CPU, battery, fullscreen and lock state once a second.
- `bin/omartrix` is the command and menu (bash, `jq`, `gum`). `bin/omartrix-term` draws the same
  rain in a terminal.
- `app/` is Omartrix Studio (C++ and Qt Quick), built with CMake and tested with QtTest
  (`app/bin/test`).
- `pills/` holds the three palettes; `backgrounds/` the rain video and the still images used until
  (and unless) the live rain runs.

To rebuild the shader after editing it:

```bash
/usr/lib/qt6/bin/qsb --qt6 -o engine/rain.frag.qsb engine/rain.frag
```

Contributions are welcome: bug reports, pull requests, translations (the app's strings are in
`app/src/i18n/en.json`), and new character sets (`engine/glyphsets.js`).

## License

[MIT](LICENSE). Free to use, change and share. See [NOTICE](NOTICE) for the credit to the Omarchy app templates the app started from.
