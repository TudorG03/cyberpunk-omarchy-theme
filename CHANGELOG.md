# Changelog

## Unreleased

- `!q` in the deck asks a language model and shows the answer there. `Ctrl+←` / `Ctrl+→` switch between models from
  Claude Code, Codex or any OpenAI-style server, and the next model takes over when one fails.
- Typing `> command` in the deck explains the command and each of its flags from your manual pages, live,
  including pipes, combined flags and subcommands. A command without flags lists the ones it has.

## 1.2.0

- The radio shows lyrics while Spotify plays: `Ctrl+L` or the LYRICS button swaps the stations for the song's
  lyrics from LRCLIB, with the sung line lit when timings exist.
- `Shift+Enter` in the radio's search adds a track to Spotify's queue. It needs Spotify Premium and a one-time
  account link, which the first use opens in the browser.
- A heart under the playing Spotify track adds it to Liked Songs, or removes it when it is already liked.
- A queue button under the playing Spotify track lists what plays next in place of the stations.

## 1.1.1

- Toggles that are on, the current audio device, the empty part of volume sliders and the calendar's
  progress bars were near-black on the dark popups. They are now cyan.

## 1.1.0

- The radio tab searches Spotify. Type there, or use `~` from any tab, then press Enter to play a track,
  artist, album or playlist in the Spotify app. `Ctrl+Enter` opens the pick on the web. Search needs a free
  Spotify developer app; see the README.
- The bar radio's middle-click skips to the next track. Right-click opens a source menu: pick a player to pin
  it, or AUTO to follow whatever is playing. A pin lasts until another player starts playing.
  `omarchy-shell nightcity.radio sources` opens the menu from a keybinding.

## 1.0.0

First public release.

- Theme with colours, generated wallpapers and boot intros, a live rain loop, GTK, btop and Ghostty styling, Hyprland look and shortcuts
- HUD bar: NC tag and district, workspace tabs, active gig, clock and calendar, radio, cyberware meters and diagnostics
- NC//DECK with inventory, journal, map, character, crafting, stash, radio, database and help
- Holocalls, district banners, gig tracker, HUD volume and brightness readouts, optics scan and filter, UI sounds, login greeting
- NightCity UI font and NightCity cursor
- `install.sh` and `uninstall.sh`, including restoring your previous theme and bar
