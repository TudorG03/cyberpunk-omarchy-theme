#!/bin/bash
# Manual text for the database tab's command card, one record per name:
# "\x1e<name>\n<text>", with no text when there is no manual. Shell builtins use bash's
# own help. Only reads documentation; never runs the named commands.
export LC_ALL=C.UTF-8 MANWIDTH=1000 GROFF_NO_SGR=1
for name in "$@"; do
  printf '\x1e%s\n' "$name"
  [[ $name =~ ^[A-Za-z0-9][A-Za-z0-9._+-]*$ ]] || continue
  if compgen -b -k | grep -qxF -- "$name"; then
    help -- "$name" 2>/dev/null | expand
  else
    man -S 1:1ssl:8:6 --nj --nh -P cat -- "$name" 2>/dev/null | col -bx
  fi
done
exit 0
