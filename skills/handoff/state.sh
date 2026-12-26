#!/bin/sh
# Copyright (c) 2026 rezaie01 (habi).
# SPDX-License-Identifier: Apache-2.0
# Prints the facts for a handoff: repository, branch, commits, uncommitted files.
# Reads only, apart from a "git fetch" to compare with the server.
root=$(git rev-parse --show-toplevel 2>/dev/null) || { printf '%s\n' "not a git repository: $(pwd)"; exit 0; }
cd -- "$root" || exit 1
printf 'date:       %s\n' "$(date '+%Y-%m-%d %H:%M')"
printf 'repository: %s\n' "$root"
branch=$(git symbolic-ref --short -q HEAD 2>/dev/null || true)
if git rev-parse --verify HEAD >/dev/null 2>&1; then
  has_head=1
  base=HEAD
  [ -n "$branch" ] || branch="(detached)"
  printf 'branch:     %s at %s\n' "$branch" "$(git log -1 --format='%h %s')"
else
  has_head=0
  base=$(git hash-object -t tree /dev/null)
  [ -n "$branch" ] || branch="(no branch)"
  printf 'branch:     %s (no commits yet)\n' "$branch"
fi
if [ "$has_head" -eq 1 ] && git rev-parse '@{u}' >/dev/null 2>&1; then
  # No password prompt; without a connection the last known state is used and marked
  GIT_TERMINAL_PROMPT=0 GIT_ASKPASS=true SSH_ASKPASS=true SSH_ASKPASS_REQUIRE=never \
    GIT_SSH_COMMAND="${GIT_SSH_COMMAND:-ssh -o BatchMode=yes -o ConnectTimeout=5}" \
    git -c credential.interactive=never -c http.lowSpeedLimit=1 -c http.lowSpeedTime=5 \
    fetch -q </dev/null 2>/dev/null || printf 'fetch:      failed, the next line may be old\n'
  printf 'server:     %s to push, %s to pull\n' \
    "$(git rev-list --count '@{u}..')" "$(git rev-list --count '..@{u}')"
else
  printf 'server:     branch has no counterpart there\n'
fi
# Files whose permissions alone changed are only counted, as they can hide real changes
real=$(git diff "$base" --numstat | awk '$1 != 0 || $2 != 0')
all=$(git diff "$base" --name-only | awk 'END { print NR }')
if [ -n "$real" ]; then
  real_count=$(printf '%s\n' "$real" | awk 'END { print NR }')
else
  real_count=0
fi
printf 'changed (lines added, removed, file):\n'
printf '%s\n' "${real:-  none}" | head -n 30
printf 'only permissions or type changed: %s\n' "$((all - real_count))"
printf 'untracked:\n'
git status --porcelain | sed -n 's/^?? /  /p' | head -n 20
stashes=$(git stash list)
if [ -n "$stashes" ]; then
  printf 'stashes:\n'
  printf '%s\n' "$stashes" | head -n 5
fi
printf 'last commits:\n'
if [ "$has_head" -eq 1 ]; then
  git log -5 --format='  %h %ad %s' --date=short
else
  printf '  none\n'
fi
store="${XDG_DATA_HOME:-$HOME/.local/share}/handoffs/$(basename -- "$root")"
printf 'earlier handoffs:\n'
if [ -d "$store" ]; then
  LC_ALL=C ls -1r -- "$store" 2>/dev/null | head -n 5 | sed 's/^/  /'
fi
