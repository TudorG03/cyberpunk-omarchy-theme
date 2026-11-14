#!/bin/bash
# Perk states for the skill tree: "<id> on|off".
S=$HOME/.local/state/omarchy
on() { [[ $2 == 1 ]] && echo "$1 on" || echo "$1 off"; }
on optics "$([[ -f $S/night-city-optics ]] && echo 1)"
on crt "$([[ -f $S/night-city-ghostty-crt.conf ]] && echo 1)"
on sfx "$([[ -e $S/night-city-sfx-off ]] || echo 1)"
on districts "$([[ -e $S/night-city-districts-off ]] || echo 1)"
on dnd "$(jq -e 'if type == "array" then index("dnd") != null else .dnd == true end' "$S/notifications/quiet.json" >/dev/null 2>&1 && echo 1)"
on nightlight "$(omarchy-toggle-nightlight --status 2>/dev/null | jq -e '.enabled' >/dev/null && echo 1)"
on awake "$([[ -f $S/indicators/stay-awake ]] && echo 1)"
on gaps "$(hyprctl -j getoption general:gaps_out 2>/dev/null | jq -e '(.css // "0") | test("^0( 0)*$") | not' >/dev/null && echo 1)"
