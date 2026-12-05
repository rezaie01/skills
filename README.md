# Council (Antigravity Skill)

An Antigravity-native adaptation of the **Council-v2** skill: a fixed-cost, 3-wave, 5-subagent orchestration pattern that produces a high-confidence answer at a fraction of an arena's cost.

## How It Works

1. **Brief (0 calls)**: The orchestrator writes a standalone `task.md` (plus `baseline.md` if beating a previous answer) into the conversation's scratch directory.
2. **Wave 1 — 3 Proposers (3 parallel calls)**: Three independent proposers solve the same task through 3 distinct lenses (chosen from the 7-lens deck in [references/lenses.md](.agents/skills/council/references/lenses.md)), running real checks in isolated scratch folders.
3. **Wave 2 — 1 Chair (1 call)**: Compares all three proposals point-by-point using **VETO** (requirement violation or factual error), **Majority**, **Dispute** (evidence-based tiebreak), and **Extras** (adopting non-conflicting single-proposal safeguards), enforcing *show, don't assert*.
4. **Wave 3 — 1 Red-Team Verifier (1 call)**: Attacks the merged draft for bugs, silent failures, hand-waving, and dropped safeguards, verifies edge cases for real, and writes `final.md` and `verify.md`.

## Installation & Usage

- **Workspace skill** (already installed in this repo):
  `.agents/skills/council/SKILL.md`
- **Global skill** (available across all workspaces):
  Copy `.agents/skills/council` to `~/.gemini/config/skills/council`.

Invoke it by asking the agent to run a council on your task (e.g., *"Use the council skill to design..."*).

## Structure

```text
.agents/skills/council/
├── SKILL.md                 # Concise orchestrator instructions & YAML frontmatter
└── references/
    ├── lenses.md            # 7-lens deck and task-type default presets
    └── prompts.md           # Role prompt templates (proposer, chair, verifier)
```

## Adaptations from Claude Council-v2

| Claude Code (`Council-v2`) | Antigravity (`council`) |
| --- | --- |
| `.claude-plugin/plugin.json` + `skills/council/SKILL.md` | `.agents/skills/council/SKILL.md` with progressive disclosure into `references/` |
| `$ARGUMENTS` prompt variable | Uses the triggering user request directly (or latest request + last answer as baseline) |
| `Agent` tool (`subagent_type: general-purpose`) | `run_workflow` (`phase`, `parallel`, `agent` with `schema`, `workspace="inherit"`, 1x retry) with `define_subagent` (`EnableWriteTools: true`) + `invoke_subagent` reactive-wakeup fallback |
| `.council/<timestamp>/` in repo + `.gitignore` edit | `<appDataDir>/brain/<conversation-id>/scratch/council/<timestamp>/` (keeps workspace clean) |
