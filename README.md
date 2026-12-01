# quickshell-dots

A personal desktop shell for [Hyprland](https://hyprland.org), built with
[Quickshell](https://quickshell.org) in a Material 3 Expressive style. All colours come
from the wallpaper through [matugen](https://github.com/InioX/matugen).

![Spotlight with the command list](docs/screenshots/spotlight.webp)

![Bar](docs/screenshots/bar.webp)

| Settings | OSD and notification |
|---|---|
| ![Settings → Display](docs/screenshots/settings.webp) | ![Brightness OSD](docs/screenshots/osd.webp)<br>![Notification](docs/screenshots/notification.webp) |

## Features

- **Bar** with workspaces (app glyphs per window), window title or the playing track,
  system tray, pending updates (click: panel with repository, AUR and Flatpak packages),
  clock (click: bar style menu), battery, connectivity
  pill with network and Bluetooth menus.
- **Dashboard**, a drawer that flows out of the bar's title tab (push the pointer against
  the top of the screen above the bar's centre), modelled on Caelestia's dashboard. Tabs:
  - *Dashboard*: weather, profile with uptime and the power menu, a vertical clock, a
    month calendar with event dots and the selected day's events, vertical brightness/volume sliders, Wi-Fi/Bluetooth/
    power-profile toggles, accessory battery (Galaxy Buds per earbud and case, other
    Bluetooth devices, the phone over KDE Connect, with "Send file" to the phone) and a
    Spotify column (Space plays/pauses while hovered, a heart adds the track to Liked
    Songs through the Spotify Web API once `spotifyClientId` is set; see below).
  - *Media*: the cover with a cava visualiser around it, track details and controls,
    synced lyrics from [LRCLIB](https://lrclib.net) and a player selector.
  - *Performance*: CPU and GPU load and temperature (the NVIDIA GPU through
    nvidia-smi, never woken from sleep), memory, storage, a network graph, the battery
    with its health, and game mode.
  - *Weather*: conditions, sunrise / sunset, humidity, wind and the forecast.
  - *Notifications*: the history by day, with do-not-disturb, mark all read and clear all.
- **Spotlight**, a launcher with prefix commands: apps, windows, clipboard history,
  calculator, emoji (with skin tones), translate and dictionary, web search with
  suggestions, SSH hosts, processes, power actions, weather, and tools (OCR of a screen
  region, colour picker, send a file to the phone). `/h` lists them all.
- **OSD** for volume, microphone and brightness, with a night-light toggle.
- **Notifications**: popups, plus the history in the Dashboard.
- **Calendar** menu with an event editor (Google Calendar API, signed in through gcalcli).
- **Settings** window: audio, display (monitor modes, Hyprland look, input, performance,
  idle timeouts), network (including a hotspot and saved-profile editing), Bluetooth,
  and the shell itself.
- **Wallpaper picker** with a live preview, search, colour filters and matugen's
  colour schemes for every wallpaper; applying one regenerates the colour scheme.
- **Focus mode** (hide the bar, flat windows) and **game mode** (no animations, blur or gaps).

## Requirements

- Hyprland with the **Lua config** (keybinds use `hl.dsp.global`, settings use `hyprctl eval`)
- Quickshell **0.3.2** or newer
- Fonts: **Inter** (text) and **JetBrainsMono Nerd Font** (icons)

Packages used by the shell and its scripts (Arch names):

| Purpose | Packages |
|---|---|
| Core | `quickshell` `hyprland` `jq` `curl` `python` `perl` `libnotify` `util-linux` |
| Audio | `pipewire` `wireplumber` `libpulse` `pamixer` |
| Network / Bluetooth | `networkmanager` `iw` (hotspot clients) `bluez-utils` `python-dbus` `python-gobject` (Galaxy Buds battery) |
| Display | `brightnessctl` `hyprsunset` `hypridle` `hyprlock` `power-profiles-daemon` `cpupower` |
| Theme / wallpaper | `matugen` `awww` `python-pillow` (picker thumbnails) |
| Clipboard / screen | `wl-clipboard` `cliphist` `grim` `slurp` `hyprpicker` `tesseract` `tesseract-data-pol` (better: `pol.traineddata` from [tessdata_best](https://github.com/tesseract-ocr/tessdata_best) in `~/.local/share/tessdata`) `imagemagick` |
| Spotlight extras | `translate-shell` `kitty` |
| Calendar / weather | `gcalcli` (signed in to Google), an OpenWeatherMap API key |
| Quick actions | `kdeconnect` `qt6-tools` (`qdbus6`, the phone's battery) `zenity` |
| Updates | `pacman-contrib` (`checkupdates`), `yay`, `flatpak`; the update runs in `kitty` with `fish` |
| Media tab | `cava` (visualiser) |
| Performance tab | `nvidia-utils` (`nvidia-smi`, optional: the GPU card stays empty without it), `coreutils` (`df`) |
| Other | `yazi` (open config folder from Settings) |

## Installation

```sh
git clone git@github.com:Juliuszjk/quickshell-dots.git ~/.config/quickshell
cd ~/.config/quickshell
./setup.sh                      # links scripts/* into ~/.local/bin
cp private/private.example.json private/private.json   # then fill it in
```

1. **Private values.** `private/private.json` (git-ignored) holds your name, calendar
   e-mail, weather API key and fallback location. The shell runs without it, using the
   placeholder defaults.
2. **Colours.** Copy `matugen/quickshell-theme.js` to `~/.config/matugen/templates/` and
   add it to your matugen config:
   ```toml
   [templates.quickshell]
   input_path  = '~/.config/matugen/templates/quickshell-theme.js'
   output_path = '~/.config/quickshell/theme.js'
   post_hook   = 'qs-theme-reload'
   ```
   Run matugen once (or pick a wallpaper in the picker) to create `theme.js`.
3. **Start it from Hyprland**, e.g. in your autostart: `quickshell &`.
4. **Keybinds.** The shell exposes global shortcuts; bind them in Hyprland:
   ```lua
   hl.bind(mainMod .. " + D", hl.dsp.global("quickshell:spotlightToggle"))
   hl.bind(mainMod .. " + V", hl.dsp.global("quickshell:spotlightClipboard"))
   hl.bind(mainMod .. " + K", hl.dsp.global("quickshell:calendarToggle"))
   hl.bind(mainMod .. " + O", hl.dsp.global("quickshell:wppicker"))
   hl.bind(mainMod .. " + H", hl.dsp.global("quickshell:focusModeToggle"))
   ```
   The volume and brightness keys call the `volume` and `brightness` scripts
   (`volume --inc|--dec|--toggle|--toggle-mic`, `brightness --inc|--dec`).
   Settings can also be opened with `qs ipc call settings open <tab>`.
5. **Optional:** the power-profile toggle also sets the CPU governor and ACPI profile,
   which needs passwordless sudo for `/usr/bin/cpupower` and `/usr/bin/tee`.
6. **Optional, Spotify heart.** Create an app at
   [developer.spotify.com/dashboard](https://developer.spotify.com/dashboard) (Web API,
   redirect URI `http://127.0.0.1:8888/callback`; Spotify requires the app owner to have
   Premium), put its client id in `private.json` as `spotifyClientId` and click the heart
   once to sign in. There's no client secret (PKCE); the tokens are kept in
   `~/.local/state/quickshell/spotify-token.json`.

After editing QML, Quickshell reloads on save; `qs-theme-reload` restarts it with a
clean cache, and `qs log` shows errors.

## Layout

```
shell.qml      entry point: modules + global shortcuts
theme.js       generated by matugen (do not edit; edit matugen/quickshell-theme.js)
services/      one singleton per system domain (Audio, Network, Battery, Media, …)
components/    shared UI controls
modules/       bar, dashboard, spotlight, osd, notifications, calendar, settings, wppicker
scripts/       helper scripts, linked into ~/.local/bin by setup.sh
utils/         helpers, icon map, date tools, weather/calendar scripts
private/       private.example.json (your private.json stays local)
```

## Credits

Parts of the layout started from other people's Quickshell configs and were then
reworked heavily, so the original sources weren't tracked.

- [snes19xx/surface-dots](https://github.com/snes19xx/surface-dots): the original
  base this shell grew out of.
- [caelestia-dots/shell](https://github.com/caelestia-dots/shell) (GPL-3.0): the
  Dashboard drawer (layout, tabs, clock, calendar and media tiles) is modelled on its
  dashboard, rewritten on this shell's services and matugen colours. The liquid bar
  dropdowns (`modules/bar/components/BarGoo.qml`, `modules/bar/shaders/goo.frag`) port
  the SDF smooth-min merge and corner fill of its Blobs plugin to plain QML and a
  ShaderEffect.

If you recognise more of your code here, open an issue and I'll add a proper credit.

## License

[GNU AGPL-3.0-or-later](LICENSE). You may use, change and share this config; changed
versions you distribute must be published under the same license.
