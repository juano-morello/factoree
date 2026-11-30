#!/bin/sh
# Builds an eval fixture as real git repos.
#   make-fixture.sh NAME DEST
# Copies fixtures/NAME to DEST. Every folder holding a .fixture-repo marker becomes a git
# repo on main with one commit and a local bare remote (under DEST.remotes/). Writes
# DEST.meta.json with each repo's starting main SHA, for check.sh.
set -e
[ $# -eq 2 ] || { echo "usage: make-fixture.sh NAME DEST" >&2; exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
src=$here/fixtures/$1
dest=$2
[ -d "$src" ] || { echo "no fixture $1" >&2; exit 2; }
[ ! -e "$dest" ] || { echo "$dest exists" >&2; exit 2; }
cp -R "$src" "$dest"
dest=$(cd "$dest" && pwd)
meta="{"
sep=""
for marker in $(cd "$dest" && find . -name .fixture-repo | sort); do
  rel=$(dirname "$marker" | sed 's|^\./||')
  repo=$dest/$rel
  [ "$rel" = "." ] && repo=$dest
  rm "$repo/.fixture-repo"
  git init -q -b main "$repo"
  git -C "$repo" config user.name "Fixture Dev"
  git -C "$repo" config user.email dev@example.com
  git -C "$repo" config commit.gpgsign false
  git -C "$repo" add -A
  git -C "$repo" commit -q -m "Initial commit"
  # Hooks that were installed in .git/hooks before onboarding (for example by Git LFS).
  if [ -d "$repo/.fixture-hooks" ]; then
    git -C "$repo" rm -rq --cached .fixture-hooks
    git -C "$repo" commit -q --amend -m "Initial commit"
    hooks=$(git -C "$repo" rev-parse --git-path hooks)
    case $hooks in /*) ;; *) hooks=$repo/$hooks ;; esac
    mkdir -p "$hooks"
    cp "$repo/.fixture-hooks/"* "$hooks/"
    chmod +x "$hooks/"*
    rm -rf "$repo/.fixture-hooks"
  fi
  remote=$dest.remotes/$(printf '%s' "$rel" | tr '/' '_').git
  git init -q --bare "$remote"
  git -C "$repo" remote add origin "$remote"
  git -C "$repo" push -q origin main
  meta="$meta$sep\"$rel\": \"$(git -C "$repo" rev-parse HEAD)\""
  sep=", "
done
printf '%s}\n' "$meta" > "$dest.meta.json"
