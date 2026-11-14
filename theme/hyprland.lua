-- Night City: sharp corners, a coral border, and a soft neon bleed under
-- the focused window.
local active_border_color = { colors = { "rgba(ff6158ff)", "rgba(ff6158cc)" }, angle = 90 }
local inactive_border_color = "rgba(ff615822)"
local theme_dir = os.getenv("HOME") .. "/.config/omarchy/themes/night-city"

hl.config({
  general = {
    gaps_in = 5,
    gaps_out = 10,
    border_size = 2,
    col = {
      active_border = active_border_color,
      inactive_border = inactive_border_color,
    },
  },

  group = {
    col = {
      border_active = active_border_color,
      border_inactive = inactive_border_color,
    },
    -- Tabbed groups read like the game's menu tabs: coral when selected.
    groupbar = {
      font_family = "NightCity UI",
      font_size = 14,
      height = 22,
      rounding = 0,
      gradients = true,
      indicator_height = 2,
      text_color = "rgb(0b0a0f)",
      text_color_inactive = "rgba(ff6158cc)",
      col = {
        active = "rgba(ff6158ee)",
        inactive = "rgba(1a0c12dd)",
      },
    },
  },

  decoration = {
    rounding = 0,

    -- The focused window glows coral; the rest sit in plain shadow.
    shadow = {
      enabled = true,
      range = 28,
      render_power = 4,
      offset = "0 6",
      color = "rgba(ff615833)",
      color_inactive = "rgba(000000aa)",
    },

    blur = {
      enabled = true,
      size = 6,
      passes = 3,
      noise = 0.04,
      contrast = 1.1,
      brightness = 0.85,
      vibrancy = 0.3,
      popups = true,
    },

    dim_inactive = true,
    dim_strength = 0.08,
  },
})

-- Fast, slightly overshooting motion: windows snap in like a HUD element
-- booting, and workspaces slide with a hard stop.
hl.curve("ncSnap", { type = "bezier", points = { { 0.05, 0.9 }, { 0.1, 1.05 } } })
hl.curve("ncCut", { type = "bezier", points = { { 0.7, 0 }, { 0.84, 0 } } })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 2.5, bezier = "ncSnap", style = "popin 88%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.6, bezier = "ncCut", style = "popin 92%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 3, bezier = "ncSnap" })
hl.animation({ leaf = "border", enabled = true, speed = 4, bezier = "ncSnap" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 2, bezier = "ncSnap" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.5, bezier = "ncCut" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3.2, bezier = "ncSnap", style = "slidefade 12%" })
hl.animation({ leaf = "layersIn", enabled = true, speed = 2.2, bezier = "ncSnap", style = "fade" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 1.4, bezier = "ncCut", style = "fade" })

-- Terminals stay nearly opaque: text over a busy neon wallpaper reads as blur.
o.window({ tag = "terminal" }, { opacity = "0.97 0.93" })

-- Frost the shell's surfaces; ignore_alpha keeps full-screen scrims unblurred.
hl.layer_rule({
  match = { namespace = "^(omarchy-bar|omarchy-menu|omarchy-notifications|omarchy-osd|omarchy-polkit|omarchy-clipboard|omarchy-emojis|omarchy-keyboard-panel|omarchy-reminders|omarchy-launcher)$" },
  blur = true,
  ignore_alpha = 0.3,
})

-- The scanner and holocall animate themselves.
hl.layer_rule({ match = { namespace = "^(nightcity-scanner|nightcity-holocall|nightcity-radio|nightcity-panel|nightcity-district|nightcity-deck)$" }, no_anim = true, animation = "none" })
hl.layer_rule({ match = { namespace = "nightcity-holocall" }, blur = true, ignore_alpha = 0.3 })

-- SUPER+SPACE opens the deck; the Omarchy menu moves to SUPER+ALT+SPACE (and right-click on the NC tag).
hl.unbind("SUPER + SPACE")
o.bind("SUPER + SPACE", "NC//DECK", "omarchy-shell shell toggle nightcity.deck '{}'")
hl.unbind("SUPER + ALT + SPACE")
o.bind("SUPER + ALT + SPACE", "Omarchy menu", { menu = "root" })

o.bind("SUPER + Z", "Optics scan", "omarchy-shell shell toggle nightcity.scanner '{}'")
o.bind("SUPER + ALT + O", "Toggle optics filter", theme_dir .. "/bin/nc-optics toggle")
o.bind("SUPER + ALT + Z", "Netrunner intel", theme_dir .. "/bin/nc-intel")
o.bind("SUPER + ALT + J", "Holocall from Johnny", theme_dir .. "/bin/nc-holocall")
o.bind("SUPER + ALT + C", "Calendar", "omarchy-shell nightcity.clock calendar")

-- The hook applies the cursor live; this keeps it after a fresh login.
hl.env("XCURSOR_THEME", "NightCity")
hl.env("XCURSOR_SIZE", "24")

-- Keep the optics filter on across reloads if it was on.
local optics_state = os.getenv("HOME") .. "/.local/state/omarchy/night-city-optics"
local f = io.open(optics_state, "r")
if f then
  f:close()
  hl.config({ decoration = { screen_shader = theme_dir .. "/shaders/optics.frag" } })
end
