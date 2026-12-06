# Skills

Personal collection of model- and provider-independent agent skills structured
around the `skills/<name>/SKILL.md` standard (compatible with **Antigravity**,
**Claude Code**, **OpenAI Codex**, and other subagent-capable runtimes).

## Repository Layout

```text
skills/
├── .gitignore
├── README.md
├── scripts/
│   └── install.sh                     # Symlink or copy skills into provider skill directories
└── skills/
    └── council/
        ├── SKILL.md                   # Provider- & model-agnostic council orchestrator
        └── references/
            ├── lenses.md              # Orthogonal lens deck & abstract model tiers
            ├── prompts.md             # Canonical Proposer, Chair & Verifier prompt templates
            └── adapters/
                ├── antigravity.md     # Antigravity runtime binding
                ├── claude-code.md     # Claude Code runtime binding
                ├── codex.md           # OpenAI Codex runtime binding
                └── generic.md         # Universal fallback runtime binding
```

## Available Skills

| Skill | Description | Path |
| --- | --- | --- |
| `council` | Model- & provider-independent 3-wave, 5-subagent council (3 parallel lens proposers, 1 chair, 1 red-team verifier) for high-confidence answers at fixed cost. | [skills/council/SKILL.md](./skills/council/SKILL.md) |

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
