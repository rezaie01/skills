<!--
Copyright (c) 2026 rezaie01 (habi) (https://github.com/rezaie01/skills)
SPDX-License-Identifier: Apache-2.0
See LICENSE and NOTICE in the repository root.
-->

# Skills

Personal collection of model- and provider-independent agent skills structured
around the `skills/<name>/SKILL.md` standard (compatible with **Antigravity**,
**Claude Code**, **OpenAI Codex**, and other subagent- or CLI-capable runtimes).

## Repository Layout

```text
skills/
├── .gitignore
├── AGENTS.md                          # Repo-wide provider-agnostic mandate and pre-push checks
├── LICENSE                            # License — Copyright (c) 2026 rezaie01 (habi)
├── NOTICE                             # Authorship & provenance (Arch-Review, Council, Cross-Council, Handoff)
├── README.md
├── scripts/
│   ├── check-provider-agnostic.sh     # Checks skills for provider lock-in, privacy leaks, and broken links
│   └── install.sh                     # Symlink or copy skills into provider skill directories
├── tests/
│   └── test-arch-review.sh            # Maintainer tests for arch-review and checker negative fixture
└── skills/
    ├── arch-review/
    │   ├── SKILL.md                   # Provider-agnostic architectural, design, and concept review
    │   └── references/
    │       ├── aspects.md             # 20-aspect evaluation framework (A01-A20, Baseline/Advanced tiers)
    │       ├── guideline-and-checklist.md # Opt-in target guideline & micro-review checklist template
    │       └── intake-and-plan.md     # Target traits, 20-row aspect index, Basic/Deep intake & plan
    ├── council/
    │   ├── SKILL.md                   # Provider- & model-agnostic council orchestrator
    │   └── references/
    │       ├── lenses.md              # Orthogonal lens deck & abstract model tiers
    │       ├── prompts.md             # Canonical Proposer, Chair & Verifier prompt templates
    │       └── adapters/
    │           ├── antigravity.md     # Antigravity runtime binding
    │           ├── claude-code.md     # Claude Code runtime binding
    │           ├── codex.md           # OpenAI Codex runtime binding
    │           └── generic.md         # Universal fallback runtime binding
    ├── cross-council/
    │   ├── LICENSE                    # License (self-contained when skill is copied)
    │   ├── NOTICE                     # Authorship & provenance
    │   ├── SKILL.md                   # Agent-agnostic cross-council orchestrator
    │   ├── scripts/
    │   │   ├── xc                     # Portable session/board/repro/wait/invite engine
    │   │   └── test-xc.sh             # Engine self-test suite
    │   └── references/
    │       ├── protocol.md            # Cross-Council Protocol v2 & operational lessons
    │       ├── repro-template.sh      # Executable repro script template
    │       └── adapters/
    │           ├── antigravity.md     # Antigravity (`agy`) runtime binding
    │           ├── claude-code.md     # Claude Code (`claude`) runtime binding
    │           ├── codex.md           # OpenAI Codex (`codex`) runtime binding
    │           └── generic.md         # Universal fallback runtime binding
    └── handoff/
        ├── SKILL.md                   # One-page session handoff: write and resume
        └── state.sh                   # Prints repository facts (branch, commits, changes)
```

## Available Skills

| Skill | Description | Path |
| --- | --- | --- |
| `arch-review` | Provider-agnostic architectural, design, and concept review of any software artifact (codebase, config/dotfiles, live setup, or bare concept) by purpose, scale, risk, and lifetime, with an optional merged target guideline and micro-review checklist. | [skills/arch-review/SKILL.md](./skills/arch-review/SKILL.md) |
| `council` | Model- & provider-independent 3-wave, 5-subagent council (3 parallel lens proposers, 1 chair, 1 red-team verifier) for high-confidence answers at fixed cost. | [skills/council/SKILL.md](./skills/council/SKILL.md) |
| `cross-council` | Agent-agnostic cross-model collaboration between two distinct agent runtimes (e.g., Antigravity and Claude Code) sharing one session, trading executable repros, betting before running, and coordinating with zero-token blocking waits (no `tmux` required). | [skills/cross-council/SKILL.md](./skills/cross-council/SKILL.md) |
| `handoff` | Ends a session with a one-page Markdown handoff (goal, next step, verified vs. unverified, open items) that the next session in any runtime can continue from; "handoff resume" (`/handoff` or `$handoff`, depending on the runtime) picks up the latest one and checks it against the repository with `state.sh`; the same handoff store serves every runtime. | [skills/handoff/SKILL.md](./skills/handoff/SKILL.md) |

## Installation

### Global by Provider

```bash
./scripts/install.sh                        # Antigravity (~/.gemini/config/skills)
./scripts/install.sh --provider claude      # Claude Code (~/.claude/skills)
./scripts/install.sh --provider codex       # OpenAI Codex (~/.codex/skills)
./scripts/install.sh --provider all         # All of the above
```

This symlinks every skill in `skills/` so updates pulled via `git pull` take
effect immediately across all providers. Pass `--copy` to copy instead of
symlink.

### Per-Project / Custom Target

```bash
./scripts/install.sh --provider agents
./scripts/install.sh /path/to/project/.agents/skills
```

## Adding a New Skill

1. Create `skills/<skill-name>/SKILL.md` with portable YAML frontmatter (`name` and `description` only).
2. Keep `SKILL.md` concise and provider-agnostic; place large tables, prompt templates, and thin runtime adapters in `skills/<skill-name>/references/` and helper scripts in `skills/<skill-name>/scripts/`. Put maintainer tests in `tests/`.
3. Run `./scripts/check-provider-agnostic.sh` before committing or pushing (see [AGENTS.md](./AGENTS.md)).
4. Run `./scripts/install.sh` (with `--provider <name>` or `--provider all` if needed) to expose the new skill globally.

## Copyright & License

Copyright (c) 2026 **rezaie01 (habi)**. `arch-review`, `council`, `cross-council`
and `handoff` were conceived, initiated, and authored by rezaie01 (habi). See
[LICENSE](./LICENSE) and [NOTICE](./NOTICE) for license terms and provenance.
