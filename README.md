<h1 align="center">Night City for Omarchy</h1>

<p align="center">A Cyberpunk 2077 look and feel for <a href="https://omarchy.org">Omarchy</a>: a HUD bar, a hub-menu launcher with an inventory, journal, map and perk tree, holocalls, an optics scan and a whole city of small details.</p>

<p align="center">
  <a href="https://github.com/TudorG03/cyberpunk-omarchy-theme/actions/workflows/check.yml"><img alt="Checks" src="https://github.com/TudorG03/cyberpunk-omarchy-theme/actions/workflows/check.yml/badge.svg"></a>
  <a href="https://github.com/TudorG03/cyberpunk-omarchy-theme/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/TudorG03/cyberpunk-omarchy-theme"></a>
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-blue"></a>
  <img alt="Omarchy 4" src="https://img.shields.io/badge/Omarchy-4-ff6158">
  <img alt="Hyprland 0.56" src="https://img.shields.io/badge/Hyprland-0.56-5ef6ff">
</p>

![Night City desktop with the calendar, an incoming holocall, the volume readout and the gig tracker](docs/screenshots/desktop.jpg)

| Inventory | Character | Map |
|---|---|---|
| ![Inventory](docs/screenshots/deck-inventory.jpg) | ![Character](docs/screenshots/deck-character.jpg) | ![Map](docs/screenshots/deck-map.jpg) |

| Radio | Journal | Help |
|---|---|---|
| ![Radio](docs/screenshots/deck-radio.jpg) | ![Journal](docs/screenshots/deck-journal.jpg) | ![Help](docs/screenshots/deck-help.jpg) |

## Install

```bash
git clone https://github.com/TudorG03/cyberpunk-omarchy-theme.git
cd cyberpunk-omarchy-theme
./install.sh
```

Run it from inside your Omarchy desktop. It shows what it will do, asks once, and
takes about a minute. Run it again at any time to update.

| Option | Effect |
|---|---|
| `--yes` | Skip the confirmation |
| `--no-wallpapers` | Skip downloading the 17 community wallpapers |

`omarchy theme install` is not enough for this theme. It drops `hyprland.lua` and
`ghostty.conf` from cloned themes, and it can't add plugins or hooks.

Tested on Omarchy 4.5 with Hyprland 0.56.2 on a 3440x1440 display. Other versions may
need changes, because the theme uses Hyprland's Lua config and Omarchy's shell plugin API.

## What you get

### Keys

| Action | Shortcut |
|---|---|
| NC//DECK | `Super + Space`, or click the NC tag |
| Omarchy menu | `Super + Alt + Space`, or right-click the NC tag |
| Optics scan | `Super + Z` |
| Optics filter (scanlines, chromatic edges) | `Super + Alt + O` |
| Netrunner intel (themed fastfetch) | `Super + Alt + Z` |
| Holocall from Johnny | `Super + Alt + J` |
| Calendar | `Super + Alt + C`, or click the clock |

Press `?` inside the deck for the full, fuzzy-searchable list, including every Hyprland binding you have.

### NC//DECK

A full-screen hub menu in place of a launcher. `Tab` / `Shift+Tab` or `Ctrl+1-9` switch screens:

- **Inventory:** your apps as items. Launching one raises its rarity, from common to legendary, and its rank in search.
- **Journal:** gigs (Omarchy reminders) and messages (notification history). Type `25 deliver the shard` and Enter to post a gig.
- **Map:** workspaces as Night City districts with their windows. Enter fast-travels, and typing tracks a window anywhere.
- **Character:** attributes read off your hardware, and a perk tree whose nodes are real toggles. Jack out locks, logs out, reboots or shuts down after a second Enter.
- **Crafting:** sums, percentages, unit and base conversions. Enter copies the result.
- **Stash:** clipboard history sorted into links, paths, code, colours, text and images. Enter copies, `Ctrl+Enter` pastes.
- **Radio:** the car-radio screen for whatever is playing, with every running player as a station.
  Type to request a song: it searches Spotify for tracks, artists, albums and playlists, Enter plays the pick
  in the Spotify app, `Shift+Enter` queues a track and `Ctrl+Enter` opens it on the web. See [Spotify search](#spotify-search).
  While Spotify plays, the heart adds the song to Liked Songs, `Ctrl+Q` or the queue button lists what plays next, and `Ctrl+L`
  or the LYRICS button shows the lyrics, synced line by line when
  [LRCLIB](https://lrclib.net) has timings. The artist, title and album go to LRCLIB to find them.
- **Database:** files, `!g` `!yt` `!gh` `!w` `!aw` `!r` web searches, `!q` questions for a language model (see [Asking a model](#asking-a-model)), and `> command` to run something in a terminal.
  As you type a command, each flag's meaning appears below it, taken from the manual pages on your machine.
  A bare command such as `> tar` lists every flag, and `> tar --ex` narrows the list. Nothing runs until you press Enter.
- **Help:** every shortcut, option and binding, fuzzy searchable. Enter runs entries that have an action.

Prefixes jump to a tab: `=` crafting, `@` map, `/` files, `!` web, `>` run, `+` journal, `"` stash, `~` radio, `?` help.

### Asking a model

`!q what does the sticky bit do` and Enter answers in the deck. Enter again copies the answer, and `Ctrl+←` / `Ctrl+→`
switch model. The deck remembers the choice. If a model fails, the next one in the list answers and the deck says so.

The bundled list uses the [Claude Code](https://claude.com/claude-code) and [Codex](https://developers.openai.com/codex)
command-line tools with the accounts you are signed in to, so questions count towards those plans. To change it, copy
`plugins/nightcity.deck/models.json` to `~/.config/omarchy/deck-models.json` and edit it. `provider` is `claude`, `codex` or
`openai`, which means any server with an OpenAI-style API, such as llama.cpp, Ollama or OpenRouter:

```json
[
  { "id": "haiku", "name": "Claude Haiku 5.5", "provider": "claude", "model": "claude-haiku-5-5" },
  { "id": "local", "name": "My local model", "provider": "openai", "model": "my-model", "url": "http://localhost:11434/v1" },
  { "id": "router", "name": "OpenRouter", "provider": "openai", "model": "vendor/model", "url": "https://openrouter.ai/api/v1", "key_env": "OPENROUTER_API_KEY" }
]
```

`key_env` names a line such as `OPENROUTER_API_KEY=...` in `~/.config/omarchy/deck-models.env`. An optional `body` object adds
fields to the request. `gpu_max` skips a local model unless NVIDIA GPU load and memory use are both at or under that
percentage, and `gpu_process` names the model server so its own memory doesn't count, for example
`"gpu_max": 20, "gpu_process": "llama-server"`. The model gets your question and a short instruction to be brief, without your files or
earlier questions. A question for a model on `localhost` is never passed on to one that isn't.

### Spotify search

The radio's search uses the Spotify Web API, which needs a free developer app. Create one on the
[Spotify developer dashboard](https://developer.spotify.com/dashboard) with any name, the redirect URI
`http://127.0.0.1:8888/callback` and Web API ticked. Then put its keys in `~/.config/omarchy/spotify.env`:

```bash
SPOTIFY_CLIENT_ID=...
SPOTIFY_CLIENT_SECRET=...
```

The keys stay on your machine and only go to Spotify's token endpoint. Without them, the radio still offers to
run the search inside the Spotify app. Playing needs the Spotify desktop app; without it, the pick opens on the web.

Queueing and liking act on your account, so they need Spotify Premium and a one-time link. The first `Shift+Enter`
or heart opens the Spotify login in your browser; once you agree, try again. The link only asks to see and control
playback and to read and change your library.
Its token is kept in `~/.local/state/night-city-omarchy/spotify-refresh`, and `./uninstall.sh` removes it.
Queueing also needs Spotify to be playing, or paused, on some device.

### The HUD

- **Bar:** the NC tag with your current district, angled workspace tabs with a sliding highlight, the active window as your current gig, a bracketed clock, a radio tuned to Night City stations (click plays or pauses, middle-click skips, right-click picks the source), cyberware meters (click for full diagnostics, right-click for btop), and Omarchy's status menus.
- **Holocalls:** the game's incoming-call panel. Johnny calls when you switch to the theme and when you log in, and `nc-holocall "VIKTOR" "Your chrome's ready."` lets any script call you.
- **Districts:** arriving on a workspace flashes its district, the way the game announces a neighbourhood.
- **Gig tracker:** running reminders sit top right with live countdowns.
- **HUD readouts:** volume, brightness and media changes appear as channel meters.
- **Optics scan:** a beam sweeps the screen and tags every window with its process, memory and a threat level.
- **Sound:** quiet synthesized blips, pings and scanner sweeps. `nc-sfx` mutes them.

### The look

- Coral chrome on near-black, cyan for the active thing, yellow for the brand mark and alerts, in the bar, menus, notifications, lock screen, GTK apps, btop and Ghostty.
- **NightCity UI**, Rajdhani re-cut so its strokes stay crisp in the shell.
- Sharp windows with a coral glow on the focused one, snappy animations, and tabbed groups that look like menu tabs.
- The NightCity cursor: an angular arrow, a reticle pointer and a segmented busy ring.
- Five generated wallpapers, including a live rain loop, each still with a boot intro when you switch to the theme, plus 17 community wallpapers downloaded at install time.

## What it changes

- **Added:** `~/.config/omarchy/themes/night-city`, `~/.config/omarchy/plugins/nightcity.*` and `nightcity-kit`,
  two hooks in `~/.config/omarchy/hooks/theme-set.d`, one in `post-boot.d`, `~/.local/share/icons/NightCity`,
  `~/.local/share/fonts/night-city`, `~/.config/fontconfig/conf.d/60-nightcity-ui.conf`, and the community
  wallpapers in `~/.config/omarchy/backgrounds/night-city`.
- **While the theme is active:** the bar layout, the cursor, the shell font and size, your OSD plugin,
  the screensaver text, and `~/.config/gtk-4.0/gtk.css` and `~/.config/gtk-3.0/gtk.css` (only if you don't have your own).
- **Packages:** anything missing from `jq`, `fd`, `fastfetch`, `wl-clipboard`, `imagemagick`, `pipewire`,
  `yaru-icon-theme` and `ttf-jetbrains-mono-nerd`.

Switching to another theme undoes the "while active" changes, and switching back reapplies them.
The hook is installed twice, as the first and last theme hook, so it works alongside other themes that change the bar.

## Uninstall

```bash
./uninstall.sh                      # returns to the theme you had before
./uninstall.sh --theme "Tokyo Night" # or pick one
```

Installed packages are left in place.

## Customize

Edit the installed copies, then run `omarchy restart shell`. Re-running `install.sh` overwrites them.

- **Shortcuts and window look:** `theme/hyprland.lua`.
- **Colours:** `theme/colors.toml`, `theme/shell.*.toml` and `plugins/nightcity-kit/Pal.qml`.
- **District names:** `plugins/nightcity-kit/Districts.js`.
- **Holocall lines:** `plugins/nightcity.holocall/Holocall.qml`.

### Rebuilding the art

The wallpapers, intros, cursor and sounds are generated by Python scripts in `tools/`:

```bash
tools/get-fonts                                   # Rajdhani, Share Tech Mono and Orbitron
python -m venv /tmp/nc && /tmp/nc/bin/pip install numpy pillow
PY=/tmp/nc/bin/python tools/build-wallpapers      # wallpapers, intros and the live loop
/tmp/nc/bin/python tools/cursors.py icons         # cursor theme
/tmp/nc/bin/python tools/sfx.py                   # UI sounds
```

The generators also need `ffmpeg` and the Noto CJK fonts for the neon signs.

## Troubleshooting

- **The bar or deck looks stock or out of date:** run `omarchy restart shell`.
- **The holocall shows a letter instead of a face:** the portrait is cut from a community wallpaper; run `./install.sh` without `--no-wallpapers`.
- **Hyprland shows a config error:** check `hyprctl configerrors`, then run `./uninstall.sh` if needed.

## Contributing

Bug reports and pull requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

MIT, see [LICENSE](LICENSE). See [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md) for fonts, code,
wallpaper credits and trademarks. This is an unofficial fan project, not affiliated with or endorsed by CD PROJEKT RED.
