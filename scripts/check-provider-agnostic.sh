#!/usr/bin/env bash
# Copyright (c) 2026 rezaie01 (habi) (https://github.com/rezaie01/skills)
# SPDX-License-Identifier: Apache-2.0
# See LICENSE and NOTICE in the repository root.
set -euo pipefail

# Checks all skills under <root>/skills/ for provider-agnosticism, privacy leaks,
# valid YAML frontmatter, and resolving relative markdown links.
#
# Usage:
#   ./scripts/check-provider-agnostic.sh
#   ./scripts/check-provider-agnostic.sh --root /path/to/repo

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

while [ "$#" -gt 0 ]; do
  case "$1" in
    --root)
      if [ "$#" -lt 2 ]; then
        echo "Error: --root requires a directory path" >&2
        exit 2
      fi
      ROOT="$2"
      shift 2
      ;;
    -h|--help)
      sed -n '7,12p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      echo "Error: unknown option '$1'" >&2
      exit 2
      ;;
  esac
done

exec python3 -I - "$ROOT" <<'PY'
import re
import subprocess
import sys
from pathlib import Path

root = Path(sys.argv[1]).resolve()
skills_dir = root / "skills"
errors = []

if not skills_dir.is_dir():
    print(f"ERROR: missing skills directory: {skills_dir}", file=sys.stderr)
    sys.exit(2)

# Allowed frontmatter keys: base portable keys always allowed.
# Legacy `argument-hint` is tolerated only for pre-existing skills listed below.
BASE_ALLOWED_KEYS = {"name", "description"}
LEGACY_ARGUMENT_HINT_SKILLS = {"handoff"}
DISALLOWED_HOST_KEYS = {
    "disable-model-invocation",
    "user-invocable",
    "context",
    "agent",
    "allowed-tools",
    "model",
}

# Distinctive runtime-specific tool identifiers (checked outside references/adapters/)
TOOL_ID_RE = re.compile(
    r"\b("
    r"invoke_subagent|define_subagent|run_workflow|manage_subagents|manage_task|"
    r"AskUserQuestion|WebFetch|TodoWrite|MultiEdit|NotebookEdit|"
    r"ExitPlanMode|EnterPlanMode|BashOutput|KillShell|"
    r"spawn_agent|apply_patch|run_shell_command|ToolSearch|"
    r"mcp__[a-zA-Z0-9_]+"
    r")\b"
)

# Generic privacy & secret patterns (checked across the whole repo, including adapters/)
PRIVACY_PATTERNS = [
    ("local home path", re.compile(r"(?<![a-zA-Z0-9_])/home/[a-zA-Z0-9._-]+")),
    ("local root path", re.compile(r"(?<![a-zA-Z0-9_])/root/[a-zA-Z0-9._-]+")),
    ("local files path", re.compile(r"(?<![a-zA-Z0-9_])/files/[a-zA-Z0-9._-]+")),
    ("local macOS user path", re.compile(r"(?<![a-zA-Z0-9_])/Users/[a-zA-Z0-9._-]+")),
    ("local Windows user path", re.compile(r"C:\\Users\\[a-zA-Z0-9._-]+")),
    ("email address", re.compile(r"\b[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}\b")),
    ("session scratch folder", re.compile(r"(?<![a-zA-Z0-9_])\." + "xc/")),
    ("private key block", re.compile(r"-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----")),
    ("token prefix", re.compile(r"\b(ghp_[A-Za-z0-9]{20,}|AKIA[0-9A-Z]{16}|sk-[A-Za-z0-9_-]{20,})\b")),
]

SAFE_EMAIL_DOMAINS = {"example.com", "example.org", "example.net", "users.noreply.github.com"}
IGNORE_RE = re.compile(r"provider-agnostic-ignore:(.*)")
MD_LINK_RE = re.compile(r"\[[^\]]*\]\(([^)]+)\)")

skill_dirs = sorted(p for p in skills_dir.iterdir() if p.is_dir())
if not skill_dirs:
    errors.append(f"No skill directories found in {skills_dir}")

for sdir in skill_dirs:
    skill_md = sdir / "SKILL.md"
    if not skill_md.is_file():
        errors.append(f"{sdir.relative_to(root)}: missing SKILL.md")
        continue

    text = skill_md.read_text(encoding="utf-8", errors="replace")
    fm_match = re.match(r"\A---\s*\n(.*?)\n---\s*\n", text, flags=re.S)
    if not fm_match:
        errors.append(f"{skill_md.relative_to(root)}: missing or malformed YAML frontmatter")
    else:
        fm_keys = set()
        for line in fm_match.group(1).splitlines():
            m = re.match(r"^([a-zA-Z0-9_-]+)\s*:", line)
            if m:
                fm_keys.add(m.group(1))
        for req in ("name", "description"):
            if req not in fm_keys:
                errors.append(f"{skill_md.relative_to(root)}: frontmatter missing required key '{req}'")
        for k in sorted(fm_keys - BASE_ALLOWED_KEYS):
            if k in DISALLOWED_HOST_KEYS:
                errors.append(f"{skill_md.relative_to(root)}: disallowed host-specific frontmatter key '{k}'")
            elif not (k == "argument-hint" and sdir.name in LEGACY_ARGUMENT_HINT_SKILLS):
                errors.append(f"{skill_md.relative_to(root)}: unexpected frontmatter key '{k}'")

# Collect files to scan across the whole repo (privacy) and under skills/ (tool IDs & links)
if (root / ".git").exists():
    gl = subprocess.run(
        ["git", "-C", str(root), "ls-files", "-co", "--exclude-standard"],
        capture_output=True, text=True, check=False
    )
    all_files = [root / line for line in gl.stdout.splitlines() if line]
else:
    all_files = [p for p in sorted(root.rglob("*")) if ".git" not in p.parts]

for fpath in sorted(set(all_files)):
    if not fpath.exists() or fpath.is_dir():
        continue
    rel = fpath.relative_to(root)
    rel_str = str(rel).replace("\\", "/")
    in_skills = rel_str.startswith("skills/")
    in_adapters = "/references/adapters/" in rel_str
    try:
        content = fpath.read_text(encoding="utf-8")
    except UnicodeDecodeError:
        continue

    lines = content.splitlines()
    for idx, line in enumerate(lines, start=1):
        ign = IGNORE_RE.search(line)
        has_valid_ignore = False
        if ign is not None:
            reason = ign.group(1).replace("-->", "").strip()
            if not reason:
                errors.append(f"{rel_str}:{idx}: empty provider-agnostic-ignore reason")
            else:
                has_valid_ignore = True

        # Privacy & secret checks run across ALL repo files (never suppressed by ignore marker)
        for label, pat in PRIVACY_PATTERNS:
            if label == "session scratch folder" and rel_str.startswith("skills/cross-council/"):
                continue
            for m in pat.finditer(line):
                val = m.group(0)
                if label == "email address":
                    local, domain = val.split("@", 1)
                    if domain.lower() in SAFE_EMAIL_DOMAINS or local.lower() == "noreply":
                        continue
                errors.append(f"{rel_str}:{idx}: privacy leak ({label}): {val}")

        # Tool-ID checks run under skills/ outside references/adapters/
        if in_skills and not in_adapters and not has_valid_ignore:
            for m in TOOL_ID_RE.finditer(line):
                errors.append(f"{rel_str}:{idx}: runtime-specific tool identifier '{m.group(1)}'")

    # Markdown link resolution runs across skills/ (including adapters/)
    if in_skills and fpath.suffix.lower() == ".md":
        in_fence = False
        for idx, line in enumerate(lines, start=1):
            if re.match(r"^\s*```", line):
                in_fence = not in_fence
                continue
            if in_fence:
                continue
            for m in MD_LINK_RE.finditer(line):
                target = m.group(1).strip()
                if (
                    not target
                    or target.startswith("#")
                    or target.startswith(("http://", "https://", "mailto:", "file://"))
                    or "<" in target
                    or "{" in target
                ):
                    continue
                clean = target.split("#", 1)[0].split("?", 1)[0]
                if not clean:
                    continue
                resolved = (fpath.parent / clean).resolve()
                if not resolved.exists():
                    errors.append(f"{rel_str}:{idx}: broken relative markdown link '{target}'")

if errors:
    print(f"FAIL: {len(errors)} violation(s) found:", file=sys.stderr)
    for err in errors:
        print(f"  - {err}", file=sys.stderr)
    sys.exit(1)

print(f"PASS: checked {len(skill_dirs)} skill(s) in {skills_dir} with 0 violations.")
PY
