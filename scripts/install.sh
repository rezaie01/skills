#!/usr/bin/env bash
set -euo pipefail

# Install all skills from ./skills/ into Antigravity's global skills directory
# (~/.gemini/config/skills/) by default, or into a custom target directory.
#
# Usage:
#   ./scripts/install.sh                     # Symlink into ~/.gemini/config/skills
#   ./scripts/install.sh --copy              # Copy instead of symlink
#   ./scripts/install.sh /path/to/.agents/skills

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILLS_SRC="${REPO_ROOT}/skills"
MODE="symlink"
TARGET_DIR="${HOME}/.gemini/config/skills"

for arg in "$@"; do
  case "$arg" in
    --copy)
      MODE="copy"
      ;;
    -h|--help)
      sed -n '3,11p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      TARGET_DIR="$arg"
      ;;
  esac
done

mkdir -p "$TARGET_DIR"

for skill_dir in "${SKILLS_SRC}"/*/; do
  [ -d "$skill_dir" ] || continue
  skill_name="$(basename "$skill_dir")"
  dest="${TARGET_DIR}/${skill_name}"

  if [ -e "$dest" ] || [ -L "$dest" ]; then
    rm -rf "$dest"
  fi

  if [ "$MODE" = "copy" ]; then
    cp -r "$skill_dir" "$dest"
    echo "Copied ${skill_name} -> ${dest}"
  else
    ln -s "${skill_dir%/}" "$dest"
    echo "Linked ${skill_name} -> ${dest}"
  fi
done
