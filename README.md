# Skills

Personal collection of agent skills, built primarily for **Antigravity** and structured around the `skills/<name>/SKILL.md` standard.

## Repository Layout

```text
skills/
├── .gitignore
├── README.md
├── scripts/
│   └── install.sh          # Symlink or copy skills into ~/.gemini/config/skills
└── skills/
    └── council/
        ├── SKILL.md
        └── references/
            ├── lenses.md
            └── prompts.md
```

## Available Skills

| Skill | Description | Path |
| --- | --- | --- |
| `council` | 3-wave, 5-subagent council (3 parallel lens proposers, 1 chair, 1 red-team verifier) for high-confidence answers at fixed cost. | [skills/council/SKILL.md](./skills/council/SKILL.md) |

## Installation

### Global (all Antigravity workspaces on this machine)

```bash
./scripts/install.sh
```

This symlinks every skill in `skills/` into `~/.gemini/config/skills/` so updates pulled via `git pull` take effect immediately across all instances. Pass `--copy` to copy instead of symlink.

### Per-Project

Symlink or copy any skill folder into a project's `.agents/skills/` directory:

```bash
./scripts/install.sh /path/to/project/.agents/skills
```

## Adding a New Skill

1. Create `skills/<skill-name>/SKILL.md` with YAML frontmatter (`name` and `description`).
2. Keep `SKILL.md` concise; place large tables, prompt templates, or guides in `skills/<skill-name>/references/` and helper scripts in `skills/<skill-name>/scripts/`.
3. Run `./scripts/install.sh` to expose the new skill globally.
