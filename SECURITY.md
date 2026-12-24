# Security

This theme runs unsandboxed as your user: plugins inside the Omarchy shell, plus `install.sh`, theme
and login hooks, and Hyprland Lua. Read them before installing. The installer needs `sudo` only to install
missing packages. It downloads wallpapers from wallhaven.cc and only accepts image URLs on
`w.wallhaven.cc`.

The deck reads your app list, notification history, clipboard history and reminders to show them, and
the database tab runs commands you type (`> command`) in a terminal. Nothing leaves your machine except
web searches you start yourself, Spotify and lyrics requests from the radio, and `!q` questions, which go to the
model you picked or, if it fails, to the next one in your list. API keys for `!q` are read from
`~/.config/omarchy/deck-models.env`.

To report a vulnerability privately, use GitHub's
[security advisory form](https://github.com/TudorG03/cyberpunk-omarchy-theme/security/advisories/new)
rather than a public issue.
