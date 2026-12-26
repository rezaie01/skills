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
├── LICENSE                            # License — Copyright (c) 2026 rezaie01 (habi)
├── NOTICE                             # Authorship & provenance (Council, Cross-Council, Handoff)
├── README.md
├── scripts/
│   └── install.sh                     # Symlink or copy skills into provider skill directories
└── skills/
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

1. Create `skills/<skill-name>/SKILL.md` with YAML frontmatter (`name` and `description`).
2. Keep `SKILL.md` concise and provider-agnostic; place large tables, prompt templates, and thin runtime adapters in `skills/<skill-name>/references/` and helper scripts in `skills/<skill-name>/scripts/`.
3. Run `./scripts/install.sh` (with `--provider <name>` or `--provider all` if needed) to expose the new skill globally.

## Copyright & License

Copyright (c) 2026 **rezaie01 (habi)**. `council`, `cross-council` and `handoff`
were conceived, initiated, and authored by rezaie01 (habi). See [LICENSE](./LICENSE)
and [NOTICE](./NOTICE) for license terms and provenance.
