#!/usr/bin/env bash
# Copyright (c) 2026 rezaie01 (habi) (https://github.com/rezaie01/skills)
# SPDX-License-Identifier: Apache-2.0
# See LICENSE and NOTICE in the repository root.
set -euo pipefail

# Checks all skills under <root>/skills/ for provider-agnosticism, privacy leaks,
# valid YAML frontmatter, generic.md fallbacks, and resolving relative markdown links.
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
    ("local Windows user path", re.compile(r"(?i)c:[/\\]users[/\\][a-zA-Z0-9._-]+")),
    ("email address", re.compile(r"\b[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}\b")),
    ("session scratch folder", re.compile(r"(?<![a-zA-Z0-9_])\." + "xc/")),
    ("private key block", re.compile(r"-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----")),
    (
        "token prefix",
        re.compile(
            r"\b("
            r"ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|"
            r"gho_[A-Za-z0-9]{20,}|ghs_[A-Za-z0-9]{20,}|"
            r"glpat-[A-Za-z0-9_-]{20,}|xox[baprs]-[A-Za-z0-9-]{10,}|"
            r"AIza[0-9A-Za-z_-]{20,}|"
            r"AKIA[0-9A-Z]{16}|ASIA[0-9A-Z]{16}|"
            r"sk-[A-Za-z0-9_-]{20,}"
            r")\b"
        ),
    ),
]

SAFE_EMAIL_DOMAINS = {"example.com", "example.org", "example.net", "users.noreply.github.com"}
IGNORE_RE = re.compile(r"provider-agnostic-ignore:(.*)")
MD_LINK_RE = re.compile(r"\[[^\]]*\]\(([^)]+)\)")
FM_KEY_RE = re.compile(r"^([a-zA-Z0-9_-]+)\s*:")

def scan_text(rel_str: str, content: str, in_skills: bool, in_adapters: bool, is_md: bool, base_dir: Path):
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
        # Never print matched secret values — report path, line, and label only.
        for label, pat in PRIVACY_PATTERNS:
            if label == "session scratch folder" and rel_str.startswith("skills/cross-council/"):
                continue
            for m in pat.finditer(line):
                val = m.group(0)
                if label == "email address":
                    domain = val.split("@", 1)[1].lower()
                    if domain in SAFE_EMAIL_DOMAINS:
                        continue
                errors.append(f"{rel_str}:{idx}: privacy leak ({label})")

        # Tool-ID checks run under skills/ outside references/adapters/
        if in_skills and not in_adapters and not has_valid_ignore:
            for m in TOOL_ID_RE.finditer(line):
                errors.append(f"{rel_str}:{idx}: runtime-specific tool identifier '{m.group(1)}'")

    # Markdown link resolution runs across skills/ (including adapters/)
    if in_skills and is_md:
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
                resolved = (base_dir / clean).resolve()
                if not resolved.exists():
                    errors.append(f"{rel_str}:{idx}: broken relative markdown link '{target}'")

skill_dirs = sorted(p for p in skills_dir.iterdir() if p.is_dir())
if not skill_dirs:
    errors.append(f"No skill directories found in {skills_dir}")

for sdir in skill_dirs:
    skill_md = sdir / "SKILL.md"
    if not skill_md.is_file():
        errors.append(f"{sdir.relative_to(root)}: missing SKILL.md")
        continue

    adapters_dir = sdir / "references" / "adapters"
    if adapters_dir.is_dir() and not (adapters_dir / "generic.md").is_file():
        errors.append(f"{adapters_dir.relative_to(root)}: missing required generic.md fallback")

    text = skill_md.read_text(encoding="utf-8", errors="replace")
    fm_match = re.match(r"\A---\s*\n(.*?)\n---\s*\n", text, flags=re.S)
    if not fm_match:
        errors.append(f"{skill_md.relative_to(root)}: missing or malformed YAML frontmatter")
    else:
        fm_keys = set()
        for raw_line in fm_match.group(1).splitlines():
            if not raw_line.strip() or raw_line.lstrip().startswith("#"):
                continue
            # Indented continuation lines belong to the previous key
            if raw_line[0].isspace():
                continue
            m = FM_KEY_RE.match(raw_line)
            if not m:
                errors.append(f"{skill_md.relative_to(root)}: unparsed/quoted top-level frontmatter line")
                continue
            fm_keys.add(m.group(1))
        for req in ("name", "description"):
            if req not in fm_keys:
                errors.append(f"{skill_md.relative_to(root)}: frontmatter missing required key '{req}'")
        for k in sorted(fm_keys - BASE_ALLOWED_KEYS):
            if k in DISALLOWED_HOST_KEYS:
                errors.append(f"{skill_md.relative_to(root)}: disallowed host-specific frontmatter key '{k}'")
            elif not (k == "argument-hint" and sdir.name in LEGACY_ARGUMENT_HINT_SKILLS):
                errors.append(f"{skill_md.relative_to(root)}: unexpected frontmatter key '{k}'")

# Collect files to scan across the whole repo
in_git = (root / ".git").exists()
if in_git:
    gl = subprocess.run(
        ["git", "-C", str(root), "ls-files", "-z", "-co", "--exclude-standard"],
        capture_output=True, check=False
    )
    if gl.returncode != 0:
        print(f"ERROR: git ls-files failed (exit {gl.returncode})", file=sys.stderr)
        sys.exit(2)
    rel_paths = [p.decode("utf-8", errors="surrogateescape") for p in gl.stdout.split(b"\0") if p]
    if not rel_paths:
        print(f"ERROR: git ls-files returned empty file list for {root}", file=sys.stderr)
        sys.exit(2)
    all_files = [root / rp for rp in rel_paths]
else:
    all_files = [p for p in sorted(root.rglob("*")) if ".git" not in p.parts]

skipped_non_utf8 = []
for fpath in sorted(set(all_files)):
    rel = fpath.relative_to(root)
    rel_str = str(rel).replace("\\", "/")
    if fpath.is_symlink():
        errors.append(f"{rel_str}: symlink inside repository is not allowed")
        continue
    if not fpath.exists() or fpath.is_dir():
        continue
    in_skills = rel_str.startswith("skills/")
    in_adapters = "/references/adapters/" in rel_str
    raw = fpath.read_bytes()
    if b"\0" in raw[:8192]:
        skipped_non_utf8.append(rel_str)
        continue
    try:
        content = raw.decode("utf-8")
    except UnicodeDecodeError:
        skipped_non_utf8.append(rel_str)
        content = raw.decode("utf-8", errors="replace")
    scan_text(rel_str, content, in_skills, in_adapters, fpath.suffix.lower() == ".md", fpath.parent)

# Also scan staged index blobs when in a git repo so staged-vs-worktree drift cannot slip through
if in_git:
    st = subprocess.run(
        ["git", "-C", str(root), "diff", "--cached", "--name-only", "--diff-filter=ACM", "-z"],
        capture_output=True, check=False
    )
    if st.returncode == 0:
        for raw_p in st.stdout.split(b"\0"):
            if not raw_p:
                continue
            rp = raw_p.decode("utf-8", errors="surrogateescape")
            blob = subprocess.run(["git", "-C", str(root), "show", f":{rp}"], capture_output=True, check=False)
            if blob.returncode != 0 or b"\0" in blob.stdout[:8192]:
                continue
            content = blob.stdout.decode("utf-8", errors="replace")
            scan_text(f"{rp} (staged)", content, rp.startswith("skills/"), "/references/adapters/" in rp, rp.lower().endswith(".md"), (root / rp).parent)

if skipped_non_utf8:
    print(f"NOTE: decoded with replacement or skipped binary file(s): {', '.join(skipped_non_utf8)}", file=sys.stderr)

if errors:
    print(f"FAIL: {len(errors)} violation(s) found:", file=sys.stderr)
    for err in errors:
        print(f"  - {err}", file=sys.stderr)
    sys.exit(1)

print(f"PASS: checked {len(skill_dirs)} skill(s) in {skills_dir} with 0 violations.")
PY
