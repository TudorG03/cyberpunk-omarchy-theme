# Contributing

## Reporting bugs

Open an issue with your Omarchy and Hyprland versions (`omarchy version`, `hyprctl version`),
what you did, and what happened. Include the output of `hyprctl configerrors` if it isn't empty,
and `journalctl --user -t omarchy-shell --since -10min` for anything in the bar or deck.

Check screenshots and logs for usernames, hostnames, file names, notifications and clipboard
contents before posting them. The deck shows all of these.

## Making changes

1. Fork the repo and create a branch.
2. Install [gitleaks](https://github.com/gitleaks/gitleaks) and run `git config core.hooksPath .githooks`. Commits and
   pushes that hold keys, home paths or personal addresses are then refused.
3. Edit the files in this repo and run `./install.sh --yes --no-wallpapers` to try them. Use a spare
   machine or VM if you can, because it changes your desktop.
4. Run `tests/check.sh`.
5. Open a pull request describing the change and how you tested it. Include a screenshot for visual changes.

`tests/check.sh` checks script syntax and plugin manifests, confirms that the hook enables every
plugin, runs the help search on known queries, and looks for personal paths, addresses and IPs.

## Layout

| Path | Installed to |
|---|---|
| `theme/` | `~/.config/omarchy/themes/night-city` |
| `plugins/` | `~/.config/omarchy/plugins` |
| `hooks/night-city` | `~/.config/omarchy/hooks/theme-set.d/00-night-city-exit` and `zz-night-city-enter` |
| `hooks/night-city-greeting` | `~/.config/omarchy/hooks/post-boot.d/night-city-greeting` |
| `icons/NightCity` | `~/.local/share/icons/NightCity` |
| `fonts/` | `~/.local/share/fonts/night-city` |
| `fontconfig/` | `~/.config/fontconfig/conf.d` |
| `tools/` | Not installed: art generators and the wallpaper fetcher |

A new plugin must also be added to `PLUGINS` in `hooks/night-city`. Shared components (palette,
surfaces, labels, district names, stations) live in `plugins/nightcity-kit`.
