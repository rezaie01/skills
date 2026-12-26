#!/bin/sh
# Copyright (c) 2026 rezaie01 (habi).
# SPDX-License-Identifier: Apache-2.0
# Prints the facts for a handoff: repository, branch, commits, uncommitted files.
# Reads only, apart from a "git fetch" to compare with the server.
root=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "not a git repository: $(pwd)"; exit 0; }
cd "$root" || exit 1
echo "date:       $(date '+%Y-%m-%d %H:%M')"
echo "repository: $root"
echo "branch:     $(git branch --show-current) at $(git log -1 --format='%h %s')"
if git rev-parse '@{u}' >/dev/null 2>&1; then
  # No password prompt; without a connection the last known state is used and marked
  GIT_TERMINAL_PROMPT=0 git fetch -q 2>/dev/null || echo "fetch:      failed, the next line may be old"
  echo "server:     $(git rev-list --count '@{u}..') to push, $(git rev-list --count '..@{u}') to pull"
else
  echo "server:     branch has no counterpart there"
fi
# Files whose permissions alone changed are only counted, as they can hide real changes
real=$(git diff HEAD --numstat | awk '$1 != 0 || $2 != 0')
all=$(git diff HEAD --name-only | grep -c .)
echo "changed (lines added, removed, file):"; echo "${real:-  none}" | head -30
echo "only permissions or type changed: $((all - $(printf '%s' "$real" | grep -c .)))"
echo "untracked:"; git status --porcelain | sed -n 's/^?? /  /p' | head -20
[ -z "$(git stash list)" ] || { echo "stashes:"; git stash list | head -5; }
echo "last commits:"; git log -5 --format='  %h %ad %s' --date=short
echo "earlier handoffs:"; ls -t "$HOME/.local/share/handoffs/$(basename "$root")" 2>/dev/null | head -5 | sed 's/^/  /'
