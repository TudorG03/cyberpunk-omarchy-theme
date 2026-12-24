// Night City's own shortcuts and options for the HELP tab. Hyprland's
// described keybindings are added live on top of these.
.pragma library

function entries(bin) {
  return [
    // Keys this theme adds.
    { cat: "NIGHT CITY KEYS", keys: ["SUPER", "SPACE"], title: "Open the deck", desc: "This panel. Inventory, journal, map, character, crafting, stash, radio, database and help in one place.", tags: "launcher spotlight search hub menu" },
    { cat: "NIGHT CITY KEYS", keys: ["SUPER", "ALT", "SPACE"], title: "Omarchy menu", desc: "The stock Omarchy menu: apps, appearance, setup, install, update, system.", tags: "settings omarchy", cmd: ["omarchy-shell", "shell", "toggle", "omarchy.menu", "{\"menu\":\"root\"}"] },
    { cat: "NIGHT CITY KEYS", keys: ["SUPER", "Z"], title: "Optics scan", desc: "A beam sweeps the screen and tags every window with PID, memory, threads, uptime and a threat level. Click a target to focus it; any key exits.", tags: "scanner kiroshi windows", cmd: ["omarchy-shell", "shell", "toggle", "nightcity.scanner", "{}"] },
    { cat: "NIGHT CITY KEYS", keys: ["SUPER", "ALT", "O"], title: "Optics filter", desc: "Full-screen scanlines, chromatic edges and a red vignette. Turned off automatically when you leave the theme.", tags: "shader crt effect toggle", cmd: [bin + "nc-optics", "toggle"] },
    { cat: "NIGHT CITY KEYS", keys: ["SUPER", "ALT", "Z"], title: "Netrunner intel", desc: "A themed system readout (fastfetch) in a floating terminal.", tags: "fastfetch neofetch system info", cmd: [bin + "nc-intel"] },
    { cat: "NIGHT CITY KEYS", keys: ["SUPER", "ALT", "J"], title: "Holocall from Johnny", desc: "Johnny Silverhand calls with a random line.", tags: "call silverhand fun", cmd: [bin + "nc-holocall"] },
    { cat: "NIGHT CITY KEYS", keys: ["SUPER", "ALT", "C"], title: "Calendar", desc: "Month grid under the clock with the ISO week, day of year and UTC.", tags: "date month week clock", cmd: ["omarchy-shell", "nightcity.clock", "calendar"] },

    // Inside the deck.
    { cat: "DECK", keys: ["TAB"], title: "Next tab", desc: "Shift+Tab goes back. Ctrl+1 to Ctrl+9 jumps straight to a tab.", tags: "switch screens navigate" },
    { cat: "DECK", keys: ["ESC"], title: "Clear, then close", desc: "The first Escape clears the search, the second closes the deck.", tags: "back exit dismiss" },
    { cat: "DECK", keys: ["="], title: "Crafting prefix", desc: "=12*7, =5 km to mi, =0xff in bin. A plain sum typed in the inventory switches to crafting on its own.", tags: "calculator maths convert units" },
    { cat: "DECK", keys: ["@"], title: "Map prefix", desc: "@firefox tracks a window across every district; Enter fast-travels to it.", tags: "find window workspace" },
    { cat: "DECK", keys: ["/"], title: "File search", desc: "/report searches files under your home folder. Ctrl+Enter opens the containing folder.", tags: "files find documents shards" },
    { cat: "DECK", keys: ["!"], title: "Web search", desc: "!g google, !yt youtube, !gh github, !w wikipedia, !aw arch wiki, !r reddit. An unknown bang searches Google.", tags: "browser internet bangs" },
    { cat: "DECK", keys: ["!q"], title: "Ask a language model", desc: "!q what does the sticky bit do, then Enter. The answer appears in the deck; Enter again copies it. Ctrl+Left and Ctrl+Right switch model. If one fails, the next answers. ~/.config/omarchy/deck-models.json sets the list.", tags: "ai llm question answer claude gpt codex local model provider oracle chat" },
    { cat: "DECK", keys: [">"], title: "Run a command", desc: "> htop runs it in a new terminal that stays open until you press a key. As you type, each flag is explained from the command's manual.", tags: "shell terminal execute icebreaker" },
    { cat: "DECK", keys: [">"], title: "Explain a command", desc: "> tar -xzf backup.tar.gz shows what each flag means. > tar lists all its flags, and > tar --ex narrows the list. Nothing runs until you press Enter.", tags: "flags options man manual unix linux meaning learn" },
    { cat: "DECK", keys: ["+"], title: "Journal prefix", desc: "+25 deliver the shard posts a 25 minute reminder as a gig.", tags: "reminder timer todo" },
    { cat: "DECK", keys: ["\""], title: "Stash prefix", desc: "\"invoice filters clipboard history.", tags: "clipboard paste copied" },
    { cat: "DECK", keys: ["~"], title: "Request a song", desc: "~never fade away searches Spotify for tracks, artists, albums and playlists; Enter plays the pick in the Spotify app, Shift+Enter adds a track to the queue, Ctrl+Enter opens it on the web. Typing in the radio tab does the same.", tags: "spotify music search play radio queue" },
    { cat: "DECK", keys: ["SHIFT", "ENTER"], title: "Queue a track", desc: "In the radio's search, adds the selected track to Spotify's queue. Needs Spotify Premium and a one-time account link: the first time, the deck opens the Spotify login in your browser.", tags: "spotify queue next up add later" },
    { cat: "DECK", keys: ["RADIO"], title: "Like a song", desc: "While Spotify plays, the heart under the track adds it to Liked Songs, or takes it out when it is already filled. Uses the same one-time account link as queueing.", tags: "spotify like heart save favourite favorite liked songs library" },
    { cat: "DECK", keys: ["CTRL", "Q"], title: "Up next", desc: "While Spotify plays, Ctrl+Q or the queue button under the track lists what plays next in place of the stations. Press it again for the stations. Uses the same one-time account link as queueing.", tags: "spotify queue up next upcoming list" },
    { cat: "DECK", keys: ["CTRL", "L"], title: "Lyrics", desc: "While the radio is tuned to Spotify, shows the song's lyrics in place of the stations, synced to the song when LRCLIB has timings. The LYRICS button under the track does the same.", tags: "lyrics words karaoke spotify lrclib sing" },
    { cat: "DECK", keys: ["RADIO"], title: "Spotify search setup", desc: "Needs a free Spotify developer app: put SPOTIFY_CLIENT_ID and SPOTIFY_CLIENT_SECRET in ~/.config/omarchy/spotify.env. Without it, the request line still opens the search in the Spotify app.", tags: "spotify api keys credentials", cmd: ["xdg-open", "https://developer.spotify.com/dashboard"] },
    { cat: "DECK", keys: ["?"], title: "Help prefix", desc: "?scan searches this help.", tags: "help shortcuts" },
    { cat: "DECK", keys: ["INVENTORY"], title: "Item rarity", desc: "Launching an app raises its tier: common, uncommon (1 use), rare (4), epic (12), legendary (30). Frequent apps also rank higher.", tags: "apps launcher usage" },
    { cat: "DECK", keys: ["CHARACTER"], title: "Perk tree", desc: "Every diamond is a real toggle; lit means on. Jack out (lock, log out, reboot, flatline) asks for a second Enter.", tags: "toggles settings power shutdown" },

    // Bar.
    { cat: "BAR", keys: ["CLICK", "NC//"], title: "Tag: open the deck", desc: "Right-click opens the Omarchy menu, middle-click opens a terminal. The caption beside it is your current district.", tags: "logo menu" },
    { cat: "BAR", keys: ["CLICK", "01"], title: "Workspace tabs", desc: "Click to travel, scroll to step through. Clicking the active tab cycles its layout (tiled, scrolling, floating). Hover names the district.", tags: "workspaces layout" },
    { cat: "BAR", keys: ["CLICK", "GIG"], title: "Active gig", desc: "The focused window. Middle-click closes it.", tags: "window title" },
    { cat: "BAR", keys: ["CLICK", "CLOCK"], title: "Clock", desc: "Opens the calendar. Arrow keys change month.", tags: "time date calendar" },
    { cat: "BAR", keys: ["CLICK", "RADIO"], title: "Radio", desc: "Click plays or pauses, middle-click skips to the next track, scroll changes track. Right-click lists every source: pick one to pin it, or AUTO to follow whatever is playing. A pin lasts until another player starts. A card announces each new song.", tags: "music media spotify player" },
    { cat: "BAR", keys: ["CLICK", "METERS"], title: "Cyberware diagnostics", desc: "Per-thread CPU, RAM, GPU and VRAM, storage, network and the busiest processes. Right-click opens btop.", tags: "cpu ram gpu temperature monitor", cmd: ["omarchy-shell", "nightcity.cyberware", "diagnostics"] },
    { cat: "BAR", keys: ["CLICK", "DISPLAY"], title: "Display menu", desc: "Next to sound: monitor brightness, scaling and resolution.", tags: "monitor screen brightness", cmd: ["omarchy-shell", "shell", "toggle", "omarchy.monitor", "{}"] },

    // Commands.
    { cat: "COMMANDS", keys: ["nc-holocall"], title: "Place a holocall", desc: "nc-holocall \"VIKTOR\" \"Your chrome's ready.\" Any script can call you.", tags: "notify call scripting" },
    { cat: "COMMANDS", keys: ["omarchy reminder"], title: "Post a gig", desc: "omarchy reminder 25 \"Deliver the shard\". Running reminders show top right as the gig tracker.", tags: "timer todo quest tracker" },
    { cat: "COMMANDS", keys: ["nc-crt"], title: "Terminal CRT glow", desc: "Soft halo and scanlines inside terminals. Off by default.", tags: "ghostty shader", cmd: [bin + "nc-crt"] },
    { cat: "COMMANDS", keys: ["nc-sfx"], title: "Mute HUD sounds", desc: "Workspace blips, message pings, the scanner sweep and the holocall ring.", tags: "audio sound mute", cmd: [bin + "nc-sfx"] },
    { cat: "COMMANDS", keys: ["nc-districts"], title: "District banners", desc: "The ENTERING DISTRICT banner on workspace switches.", tags: "workspace banner", cmd: [bin + "nc-districts"] },
    { cat: "COMMANDS", keys: ["omarchy theme set"], title: "Re-apply the theme", desc: "omarchy theme set night-city picks up theme changes. Switching to another theme restores your own bar, cursor and plugins.", tags: "install update" }
  ]
}

var MODS = [[64, "SUPER"], [4, "CTRL"], [8, "ALT"], [1, "SHIFT"]]
var KEYS = {
  "XF86AudioRaiseVolume": "VOL +", "XF86AudioLowerVolume": "VOL -", "XF86AudioMute": "MUTE", "XF86AudioMicMute": "MIC MUTE",
  "XF86AudioPlay": "PLAY", "XF86AudioPause": "PAUSE", "XF86AudioNext": "NEXT", "XF86AudioPrev": "PREV",
  "XF86MonBrightnessUp": "BRIGHT +", "XF86MonBrightnessDown": "BRIGHT -", "mouse:272": "LMB", "mouse:273": "RMB",
  "mouse_down": "WHEEL ↓", "mouse_up": "WHEEL ↑", "RETURN": "ENTER", "GRAVE": "`", "SUPER_L": "SUPER",
  "COMMA": ",", "PERIOD": ".", "SLASH": "/", "MINUS": "-", "EQUAL": "=", "BACKSPACE": "⌫", "PRINT": "PRTSC"
}

// hyprctl binds -j rows -> help entries.
function fromBinds(rows) {
  var out = []
  var seen = {}
  for (var i = 0; i < rows.length; i++) {
    var b = rows[i]
    if (!b.description || b.submap) continue
    var keys = []
    for (var m = 0; m < MODS.length; m++) if (b.modmask & MODS[m][0]) keys.push(MODS[m][1])
    var k = String(b.key || "")
    var name = KEYS[k] || KEYS[k.toUpperCase()] || k.toUpperCase()
    if (name !== "" && !(name === "SUPER" && keys.indexOf("SUPER") >= 0)) keys.push(name)
    var id = keys.join("+") + "|" + b.description
    if (seen[id]) continue
    seen[id] = true
    out.push({ cat: "KEYBINDINGS", keys: keys, title: b.description, desc: "", tags: k })
  }
  return out
}

// Fuzzy score of one entry against a query: every word must match somewhere,
// whole-word and prefix hits beat scattered letters.
function score(entry, query) {
  var words = String(query).toLowerCase().split(/\s+/).filter(function(w) { return w !== "" })
  if (words.length === 0) return 1
  var title = entry.title.toLowerCase()
  var keys = entry.keys.join(" ").toLowerCase()
  var rest = (entry.desc + " " + entry.tags + " " + entry.cat).toLowerCase()
  var total = 0
  for (var i = 0; i < words.length; i++) {
    var w = words[i]
    var best = Math.max(hit(title, w) * 3, hit(keys, w) * 2.5, hit(rest, w))
    if (best <= 0) return 0
    total += best
  }
  return total
}

function hit(text, w) {
  var at = text.indexOf(w)
  if (at === 0) return 10
  if (at > 0) return /[\s\-+\/(]/.test(text.charAt(at - 1)) ? 8 : 5
  // Letters in order: try every start, keep the tightest cluster, and reject
  // matches that sprawl across the text.
  if (w.length < 3) return 0
  var best = -1
  for (var start = text.indexOf(w.charAt(0)); start >= 0; start = text.indexOf(w.charAt(0), start + 1)) {
    var pos = start, gaps = 0, ok = true
    for (var i = 1; i < w.length; i++) {
      var next = text.indexOf(w.charAt(i), pos + 1)
      if (next < 0) { ok = false; break }
      gaps += next - pos - 1
      pos = next
    }
    if (ok && (best < 0 || gaps < best)) best = gaps
  }
  if (best < 0 || best > w.length * 1.5) return 0
  return Math.max(0.5, 4 - best / 2)
}
