#!/bin/bash
# File search for the database tab: "<size>\t<path>" for up to 40 matches.
[[ ${#1} -ge 2 ]] || exit 0
fd --max-results 40 --max-depth 7 --exclude node_modules --exclude .git -i -- "$1" "$HOME" 2>/dev/null |
  while IFS= read -r p; do printf '%s\t%s\n' "$(stat -c %s "$p" 2>/dev/null || echo 0)" "$p"; done
