#!/bin/bash
# Checks that the git hooks stop leaks, in a throwaway repo with a local remote.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1
hooks=$PWD/.githooks
command -v gitleaks >/dev/null || { echo "SKIP: hook tests need gitleaks"; exit 0; }
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
export HOME=$tmp/home XDG_CONFIG_HOME=$tmp/home/.config GIT_CONFIG_GLOBAL=/dev/null
unset GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE
mkdir -p "$XDG_CONFIG_HOME/omarchy"
# Made up here, and split so that this file doesn't trip the hooks itself.
own=plainlooking"value"forthetest
echo "SPOTIFY_CLIENT_SECRET=\"$own\"" >"$XDG_CONFIG_HOME/omarchy/spotify.env"
token=ghp_"$(printf 'aB3dE5gH7jK9mN1pQ2rS4tU6vW8xY0zA1bC3' )"
status=0
fail() { echo "FAIL: hooks: $*"; status=1; }

git init -q --bare "$tmp/remote"; git init -q -b main "$tmp/repo"; cd "$tmp/repo" || exit 1
git config user.name Test; git config user.email test@users.noreply.github.com
git config core.hooksPath "$hooks"; git remote add origin "$tmp/remote"
echo hello >a; git add a
git commit -qm clean 2>/dev/null || fail "a clean commit is refused"
git push -q origin main 2>/dev/null || fail "a clean push is refused"

# Each leak must be refused at commit, and at push when the commit check was skipped.
leak() {
  local name=$1 file=$2 text=$3
  mkdir -p "$(dirname "$file")"; echo "$text" >"$file"; git add -f "$file"
  git commit -qm x 2>/dev/null && fail "$name can be committed"
  git commit -qnm x 2>/dev/null
  git rm -q "$file"; git commit -qnm "remove it again"
  git push -q origin main 2>/dev/null && fail "$name can be pushed from an earlier commit"
  git reset -q --hard origin/main
}
leak "a token" b "token = $token"
leak "one of this machine's keys" b "x $own y"
leak "an env file" conf/my.env "A=1"
leak "a home path" b "see /home/""someone/x"
leak "a personal address" b "me@""gmail.com"

git commit -q --allow-empty -nm "token $token"
git push -q origin main 2>/dev/null && fail "a token in a commit message can be pushed"
git reset -q --hard origin/main
git -c user.email=me@"gmail.com" commit -q --allow-empty -nm x
git push -q origin main 2>/dev/null && fail "a personal author address can be pushed"
git reset -q --hard origin/main
git push -q origin main:other 2>/dev/null || fail "a clean branch is refused"
exit "$status"
