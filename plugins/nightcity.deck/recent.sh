#!/bin/bash
# Recently touched files under home (two days, shallow, no dot-dirs), newest first.
find "$HOME" -maxdepth 4 -type f -mmin -2880 -not -path '*/.*' -not -path '*/node_modules/*' -printf '%T@\t%s\t%p\n' 2>/dev/null |
  sort -nr | head -24 | cut -f2-
