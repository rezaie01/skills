<!--
Copyright (c) 2026 rezaie01 (habi) (https://github.com/rezaie01/skills)
SPDX-License-Identifier: Apache-2.0
See LICENSE and NOTICE in the repository root.
-->

# Phase 4: Target Guideline & Micro-Review Checklist

Emit **one** compact, target-specific document — keeping invariants, non-goals,
and the recurring review checklist together so they cannot drift apart.

## Input Contract

Accept **either**:
- Phase 3 verdicts from the current session ratified by the user (every `Must` and `Disputed` item explicitly accepted or overridden), **or**
- A path to a saved Phase 3 report whose header reads `Ratified` (if `Unratified`, walk through every `Must` and `Disputed` item with the user and update its status to `Ratified` before finalizing).

Never commit unresolved security vulnerabilities, exploit steps, secret values,
or secret locations into a repository guideline. Omit invariants, checks, and
`Don't apply` reasons that reveal an open/unresolved vulnerability; list those
omissions to the user in the session only. Use target-relative paths and
placeholder-only personal/host identifiers (no real home paths, usernames,
hostnames, IPs, or emails). Show every `*Check:*` command derived from
repository docs or configs for user approval before running or embedding it.

## Single-Document Template

```markdown
# Architectural Guideline: <Target Name>

Status: Active · Derived from arch-review on <YYYY-MM-DD>
Purpose: <1–2 sentences>
Scale / Risk / Lifetime: <concise constraints>

## Explicit Boundaries (`Don't apply`)
- <A## / Topic> — <load-bearing reason why this is intentionally excluded>

## Invariants
- **INV-01** (`Must`, <A##>): <concrete, checkable rule tailored to this target>
  - *Check:* `<command>` or *Review question:* <specific yes/no question>
- **INV-02** (`Should`, <A##>): <rule>
  - *Check:* `<command>` or *Review question:* <specific yes/no question>

## Micro-Review Checklist (<= 20 lines, run on plans & diffs)
- [ ] Does this change preserve INV-01..INV-NN?
- [ ] Does it introduce a new component, persistent store, or external dependency without a single owner?
- [ ] Does it cross a trust boundary or touch secrets without boundary validation and least privilege?
- [ ] <target-specific check derived from top Must findings>
- [ ] **Reassess this guideline when the diff:** <concrete trigger 1, e.g. adds external users, persistent state, or multi-node deployment>
- [ ] **Reassess this guideline when the diff:** <concrete trigger 2>
```

## Integration Guidance

Ask before writing the guideline file or editing any existing repository file
(such as `CONTRIBUTING.md`). Attach the checklist to the workflow the target
**already** uses rather than inventing new machinery:
- Code/config repository with docs: save at a user-chosen path (for example `docs/ARCHITECTURE-GUIDELINE.md`) and add a one-line pointer in `CONTRIBUTING.md` or review docs.
- Mechanically checkable invariants (links, forbidden patterns, schema checks): link an existing script/CI step in the invariant's `*Check:*` line.
- Concept-only targets: keep the document with the design note so implementation starts from agreed invariants.

## Completion Check

- Every `INV-##` maps back to a `Must` or `Should` finding from a ratified report (no generic textbook filler).
- Micro-Review Checklist is ≤20 lines and includes at least one concrete `"Reassess this guideline when the diff:"` trigger.
- Zero open/unpatched vulnerabilities, secret values, secret locations, or personal/host identifiers appear in the output.
