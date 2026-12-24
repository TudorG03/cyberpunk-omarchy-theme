#!/bin/bash
# Static checks for the repo. Needs bash, jq and node; plugin validation also needs Omarchy.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1
status=0
fail() { echo "FAIL: $*"; status=1; }

scripts=(install.sh uninstall.sh hooks/night-city hooks/night-city-greeting tests/check.sh tools/fetch-wallpapers tools/build-wallpapers tools/get-fonts theme/bin/*)
for script in "${scripts[@]}"; do
  bash -n "$script" || fail "$script has a syntax error"
done

for dir in plugins/nightcity.*/; do
  id=$(basename "$dir")
  jq -e . "$dir/manifest.json" >/dev/null || fail "$id has an invalid manifest"
  [[ $(jq -r .id "$dir/manifest.json") == "$id" ]] || fail "$id: manifest id doesn't match its folder"
  if command -v omarchy >/dev/null; then
    omarchy plugin validate "$dir" >/dev/null || fail "$id failed omarchy plugin validate"
  fi
  grep -q "$id" hooks/night-city || fail "$id is not enabled by the hook"
done

# The help tab's fuzzy search, on a few known queries.
if command -v node >/dev/null; then
  node -e '
    const vm = require("vm"), fs = require("fs");
    const c = {}; vm.createContext(c);
    vm.runInContext(fs.readFileSync("plugins/nightcity.deck/HelpData.js", "utf8").replace(".pragma library", ""), c);
    const e = c.entries("/bin/");
    const top = q => e.map(x => [c.score(x, q), x.title]).filter(x => x[0] > 0).sort((a, b) => b[0] - a[0])[0];
    for (const [q, want] of [["clpbrd", "Stash prefix"], ["optcs", "Optics"], ["super alt z", "Netrunner intel"]]) {
      const t = top(q); if (!t || !t[1].startsWith(want)) { console.log("FAIL: help search", q, "->", t && t[1]); process.exitCode = 1 }
    }' || status=1
fi

# The deck's command explainer, on manual text in the layouts real pages use.
if command -v node >/dev/null; then
  node tests/explain.js || status=1
fi

# The deck's !q: streaming, fallback and privacy, with stand-ins for the real models.
bash tests/ask.sh || status=1

# The git hooks that keep secrets out of commits and pushes.
bash tests/hooks.sh || status=1

# Symlinks belong only in the cursor theme, where Xcursor aliases need them.
[[ -z $(find . -path ./.git -prune -o -path ./icons -prune -o -type l -print) ]] || fail "symlinks outside icons/"

# Files that would tie the repo to one person's machine.
if grep -rInE '/home/[a-z]|/Users/[a-z]|/tmp/claude|[A-Za-z0-9._%+-]+@(gmail|outlook|hotmail|yahoo|proton)|192\.168\.' . \
  --exclude-dir=.git --exclude=check.sh; then
  fail "personal paths, addresses or IPs found"
fi

(( status == 0 )) && echo "All checks passed."
exit "$status"
