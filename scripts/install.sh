#!/usr/bin/env bash
# Copyright (c) 2026 rezaie01 (habi) (https://github.com/rezaie01/skills)
# SPDX-License-Identifier: Apache-2.0
# See LICENSE and NOTICE in the repository root.
set -euo pipefail

# Install all skills from ./skills/ into a provider's skills directory
# (~/.gemini/config/skills/ by default) or into a custom target directory.
#
# Usage:
#   ./scripts/install.sh                              # Symlink into ~/.gemini/config/skills (Antigravity)
#   ./scripts/install.sh --provider claude            # Symlink into ~/.claude/skills (Claude Code)
#   ./scripts/install.sh --provider codex             # Symlink into ~/.codex/skills (OpenAI Codex)
#   ./scripts/install.sh --provider agents            # Symlink into ./.agents/skills (project-local)
#   ./scripts/install.sh --provider all               # Symlink into Antigravity, Claude Code, and Codex
#   ./scripts/install.sh --copy                       # Copy instead of symlink
#   ./scripts/install.sh /path/to/custom/skills       # Install into a custom target directory

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILLS_SRC="${REPO_ROOT}/skills"
MODE="symlink"
PROVIDER=""
CUSTOM_TARGET=""

while [ "$#" -gt 0 ]; do
  case "$1" in
    --copy)
      MODE="copy"
      shift
      ;;
    --provider)
      if [ "$#" -lt 2 ]; then
        echo "Error: --provider requires a value (antigravity|claude|codex|agents|all)" >&2
        exit 1
      fi
      PROVIDER="$2"
      shift 2
      ;;
    -h|--help)
      sed -n '7,17p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    -*)
      echo "Error: unknown option '$1'" >&2
      exit 1
      ;;
    *)
      if [ -n "$CUSTOM_TARGET" ]; then
        echo "Error: multiple target directories specified ('$CUSTOM_TARGET' and '$1')" >&2
        exit 1
      fi
      CUSTOM_TARGET="$1"
      shift
      ;;
  esac
done

if [ -n "$PROVIDER" ] && [ -n "$CUSTOM_TARGET" ]; then
  echo "Error: cannot combine --provider with a custom target directory" >&2
  exit 1
fi

TARGETS=()
if [ -n "$CUSTOM_TARGET" ]; then
  TARGETS+=("$CUSTOM_TARGET")
else
  case "${PROVIDER:-antigravity}" in
    antigravity)
      TARGETS+=("${HOME}/.gemini/config/skills")
      ;;
    claude|claude-code)
      TARGETS+=("${HOME}/.claude/skills")
      ;;
    codex)
      TARGETS+=("${HOME}/.codex/skills")
      ;;
    agents)
      TARGETS+=("${PWD}/.agents/skills")
      ;;
    all)
      TARGETS+=(
        "${HOME}/.gemini/config/skills"
        "${HOME}/.claude/skills"
        "${HOME}/.codex/skills"
      )
      ;;
    *)
      echo "Error: unknown provider '${PROVIDER}' (expected: antigravity, claude, codex, agents, all)" >&2
      exit 1
      ;;
  esac
fi

install_to_target() {
  local target_dir="$1"
  mkdir -p "$target_dir"

  for skill_dir in "${SKILLS_SRC}"/*/; do
    [ -d "$skill_dir" ] || continue
    local skill_name
    skill_name="$(basename "$skill_dir")"
    local dest="${target_dir}/${skill_name}"

    if [ -e "$dest" ] || [ -L "$dest" ]; then
      rm -rf "$dest"
    fi

    if [ "$MODE" = "copy" ]; then
      cp -Rp "${skill_dir%/}" "$dest"
      echo "Copied ${skill_name} -> ${dest}"
    else
      ln -s "${skill_dir%/}" "$dest"
      echo "Linked ${skill_name} -> ${dest}"
    fi
  done
}

for target in "${TARGETS[@]}"; do
  install_to_target "$target"
done
