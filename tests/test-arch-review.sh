#!/usr/bin/env bash
# Copyright (c) 2026 rezaie01 (habi) (https://github.com/rezaie01/skills)
# SPDX-License-Identifier: Apache-2.0
# See LICENSE and NOTICE in the repository root.
set -euo pipefail

# Maintainer test suite for skills/arch-review/ and scripts/check-provider-agnostic.sh.
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CHECKER="${REPO_ROOT}/scripts/check-provider-agnostic.sh"

python3 -I - "$REPO_ROOT" "$CHECKER" <<'PY'
import re
import subprocess
import sys
import tempfile
from pathlib import Path

repo = Path(sys.argv[1])
checker = Path(sys.argv[2])
skill = repo / "skills" / "arch-review"
errors = []

def check(cond, msg):
    if not cond:
        errors.append(msg)

# 1. Required files exist and carry Apache-2.0 headers
required_files = [
    skill / "SKILL.md",
    skill / "references" / "intake-and-plan.md",
    skill / "references" / "aspects.md",
    skill / "references" / "guideline-and-checklist.md",
]
for f in required_files:
    check(f.is_file(), f"Missing required file: {f}")
    if f.is_file():
        txt = f.read_text(encoding="utf-8")
        check("SPDX-License-Identifier: Apache-2.0" in txt, f"Missing Apache-2.0 header in {f.name}")

# 2. Strict portable YAML frontmatter (name and description only)
skill_text = (skill / "SKILL.md").read_text(encoding="utf-8")
fm = re.match(r"\A---\s*\n(.*?)\n---\s*\n", skill_text, flags=re.S)
check(fm is not None, "SKILL.md missing YAML frontmatter")
if fm:
    keys = set(re.findall(r"^([a-zA-Z0-9_-]+)\s*:", fm.group(1), flags=re.M))
    check(keys == {"name", "description"}, f"SKILL.md frontmatter keys must be strictly name/description, got {sorted(keys)}")

# 3. Every reference file is linked from SKILL.md
for ref in sorted((skill / "references").glob("*.md")):
    check(f"./references/{ref.name}" in skill_text, f"Reference not linked from SKILL.md: {ref.name}")

# 4. A01-A20 IDs, verbatim diagnostic questions, Baseline/Advanced tiers, 2-4 principles each
intake_text = (skill / "references" / "intake-and-plan.md").read_text(encoding="utf-8")
aspects_text = (skill / "references" / "aspects.md").read_text(encoding="utf-8")

index_rows = {}
for m in re.finditer(r"^\|\s*(A\d\d)\s*\|\s*([^|]+?)\s*\|\s*([^|]+?)\s*\|\s*([^|]+?)\s*\|$", intake_text, flags=re.M):
    aid, name, q, triggers = m.groups()
    index_rows[aid] = (name, q, triggers)

expected_ids = [f"A{i:02d}" for i in range(1, 21)]
check(sorted(index_rows.keys()) == expected_ids, f"Index IDs mismatch: got {sorted(index_rows.keys())}")

allowed_traits = {
    "always",
    "runs continuously",
    "has external consumers",
    "holds persistent state",
    "crosses a trust boundary",
    "has a UI",
    "is consumed by an agent",
    "exists only as design",
}
for aid, (_, _, triggers) in index_rows.items():
    toks = [t.strip().strip("`") for t in triggers.split(",")]
    for tok in toks:
        check(tok in allowed_traits, f"{aid}: unexpected trait trigger '{tok}'")
    check(toks != ["exists only as design"], f"{aid}: 'exists only as design' cannot nominate alone")

sections = re.split(r"^## (A\d\d):\s*(.+)$", aspects_text, flags=re.M)
seen_secs = {}
for i in range(1, len(sections), 3):
    aid = sections[i]
    name = sections[i + 1].strip()
    body = sections[i + 2]
    seen_secs[aid] = (name, body)

check(sorted(seen_secs.keys()) == expected_ids, f"Aspects sections mismatch: got {sorted(seen_secs.keys())}")

for aid in expected_ids:
    if aid not in index_rows or aid not in seen_secs:
        continue
    idx_name, idx_q, _ = index_rows[aid]
    sec_name, body = seen_secs[aid]
    check(idx_name == sec_name, f"{aid}: name mismatch ('{idx_name}' vs '{sec_name}')")
    qm = re.search(r"^- \*\*Diagnostic question\*\*:\s*(.+)$", body, flags=re.M)
    check(qm is not None, f"{aid}: missing Diagnostic question line")
    if qm:
        check(qm.group(1).strip() == idx_q, f"{aid}: diagnostic question mismatch between index and aspects.md")
    check("**Evidence cues**" in body, f"{aid}: missing Evidence cues")
    check("`Gap when`" in body and "`Unknown when`" in body, f"{aid}: missing 'Gap when'/'Unknown when' cues")
    principles = re.findall(r"^\s*-\s*`\[(Baseline|Advanced)\]`", body, flags=re.M)
    check(2 <= len(principles) <= 4, f"{aid}: expected 2-4 principles, got {len(principles)}")
    check("Baseline" in principles and "Advanced" in principles, f"{aid}: must include both Baseline and Advanced principles")
    check(not re.search(r"`\[(Must|Should|Good|Great)", body), f"{aid}: forbidden catalogue tier label found")

# 5. Unified evidence enum, 5 verdict buckets, and X tagging present in SKILL.md
for token in ("Observed", "Documented", "User-asserted", "Inferred", "Assumed"):
    check(token in skill_text, f"SKILL.md missing evidence tag '{token}'")
for bucket in ("`Must`", "`Should`", "`Nice-to-apply`", "`Disputed`", "`Don't apply`", "Not Inspected / Unknown", "tagged `X`"):
    check(bucket in skill_text, f"SKILL.md missing verdict section/rule '{bucket}'")

# 6. Repo-wide checker passes on this repo
res = subprocess.run([str(checker)], capture_output=True, text=True)
check(res.returncode == 0, f"check-provider-agnostic.sh failed on repo:\n{res.stderr}\n{res.stdout}")

# 7. Negative fixture tests covering violation classes & value redaction
with tempfile.TemporaryDirectory() as td:
    fake_skill = Path(td) / "skills" / "bad-skill"
    adapters_dir = fake_skill / "references" / "adapters"
    adapters_dir.mkdir(parents=True)
    fake_user_path = "/Us" + "ers/alice/secret"
    fake_email = "alice" + "@private-corp.test"
    fake_tok = "ghp_" + "A" * 24
    fake_key = "-----BEGIN " + "OPENSSH PRIVATE KEY-----"
    (adapters_dir / "custom.md").write_text("# Custom adapter\n", encoding="utf-8")
    (fake_skill / "SKILL.md").write_text(
        "---\n"
        "name: bad-skill\n"
        "description: Negative test fixture.\n"
        "disable-model-invocation: true\n"
        '"model": custom\n'
        "---\n\n"
        f"Call invoke_subagent to inspect {fake_user_path}.\n"
        f"Contact {fake_email}.\n"
        f"Token {fake_tok}\n"
        f"{fake_key}\n"
        "<!-- provider-agnostic-ignore: -->\n"
        "See [missing](./does-not-exist.md).\n",
        encoding="utf-8",
    )
    neg = subprocess.run([str(checker), "--root", td], capture_output=True, text=True)
    check(neg.returncode != 0, "Negative fixture test unexpectedly passed")
    combined = neg.stdout + neg.stderr
    for needle in (
        "disable-model-invocation",
        "unparsed/quoted top-level frontmatter line",
        "invoke_subagent",
        "local macOS user path",
        "email address",
        "token prefix",
        "private key block",
        "empty provider-agnostic-ignore reason",
        "missing required generic.md fallback",
        "does-not-exist.md",
    ):
        check(needle in combined, f"Negative fixture test missed violation '{needle}'")
    # Ensure matched secret values are NEVER printed in checker output
    for secret_val in (fake_user_path, fake_email, fake_tok, fake_key):
        check(secret_val not in combined, f"Checker leaked matched secret value in output for '{secret_val[:8]}...'")

# 8. Git mode test with a non-ASCII filename
with tempfile.TemporaryDirectory() as td:
    gp = Path(td)
    subprocess.run(["git", "init", "-q", str(gp)], check=True)
    sd = gp / "skills" / "café-skill"
    sd.mkdir(parents=True)
    (sd / "SKILL.md").write_text(
        "---\nname: cafe-skill\ndescription: Clean skill with non-ASCII path.\n---\n\nOK.\n",
        encoding="utf-8",
    )
    (sd / "café-note.md").write_text("Contact " + "bob" + "@private-corp.test\n", encoding="utf-8")
    subprocess.run(["git", "-C", str(gp), "add", "."], check=True)
    gres = subprocess.run([str(checker), "--root", td], capture_output=True, text=True)
    check(gres.returncode != 0, "Git non-ASCII test unexpectedly passed")
    check("email address" in (gres.stdout + gres.stderr), "Git non-ASCII test missed email violation")

if errors:
    print(f"FAIL: {len(errors)} error(s):", file=sys.stderr)
    for e in errors:
        print(f"  - {e}", file=sys.stderr)
    sys.exit(1)

print("PASS: all arch-review structural, contract, and negative-fixture tests passed.")
PY
