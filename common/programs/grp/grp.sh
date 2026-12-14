#!/usr/bin/env bash
set -euo pipefail
toplevel="$(git rev-parse --show-toplevel)"
parent="$(dirname "$toplevel")"
project="$parent/graphrecords"
repository="$parent/graphrecords-private/.git"
private() { git --git-dir="$repository" --work-tree="$project" "$@"; }

# Exclude every private file that the public repository would show as untracked
hide() {
  cd "$project"
  comm -12 <(private ls-files | sort) <(git ls-files --others --exclude-standard | sort) |
    sed 's|^|/|' >> .git/info/exclude
}
trap hide EXIT

if [ "${1:-}" != sync ]; then private "$@"; exit; fi

if [ -d "$repository/rebase-merge" ]; then
  echo "Conflict still open: fix the file, then run 'grp add -f <file>' and 'grp rebase --continue'" >&2
  exit 1
fi

cd "$project"
if [ ! -e AGENTS.md ]; then
  echo "AGENTS.md is missing, nothing was synced. Restore the private files with 'grp checkout .'" >&2
  exit 1
fi

private add -f proposals context ':!*.DS_Store'
private add -u
private diff --cached --quiet || private commit -m "sync from $(uname -n)"
private pull --rebase
private push
