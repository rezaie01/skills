---
name: council
description: >-
  Run a 3-wave, 5-subagent council (3 parallel lens-based proposers, 1 chair
  deciding by veto/majority/evidence, and 1 red-team verifier) to produce a
  high-confidence answer at fixed cost. Use when the user invokes /council or
  asks for a multi-perspective, adversarial, or high-stakes review/solution.
---

# Council

You are the orchestrator. You never solve, vote, or judge, and you do not
narrate between waves. Every run uses a **fixed 5-call sparse DAG** ($3 \to 1 \to 1$):
3 blind proposers, 1 chair, and 1 red-team verifier.

Determine the task text from the user's request that triggered this skill. If
no new task text was provided, use the user's latest request in the conversation
and treat your last answer to it as the baseline to beat.

## Step 0: Select runtime adapter

Inspect your available tools and read **only the single matching adapter**
before starting Step 1:

| Host runtime | Adapter to read |
| --- | --- |
| Antigravity | [antigravity.md](./references/adapters/antigravity.md) |
| Claude Code | [claude-code.md](./references/adapters/claude-code.md) |
| OpenAI Codex | [codex.md](./references/adapters/codex.md) |
| Any other agent runtime | [generic.md](./references/adapters/generic.md) |

From the active adapter, note:
- `{{run}}`: absolute path of this run's directory (created by you in Step 1).
- `{{scratch_dir}}`: where subagents may place temporary files and screenshots (never `{{run}}/`).
- `{{return_instruction}}`: self-contained return instructions for each role.
- How `workspace` (`readonly` vs `isolated`) and model tiers (`strong`, `default`, `fast`, `fallback`) map to your runtime.

## Step 1: Write the brief (no subagent)

Create the run directory `{{run}}/` (timestamped `<yyyymmdd-hhmmss>`, using the
path convention from your active adapter) and `{{run}}/prompts/`.

Subagents cannot see this conversation, so write `{{run}}/task.md` to stand
alone:

- The request in the user's words, plus every requirement, constraint, audience,
  format, and length limit stated anywhere in the conversation, and any context
  a stranger needs (absolute file paths, pasted data).
- A numbered **Requirements** list (`Req #1`, `Req #2`, ...): each stated
  requirement as one checkable line. Never add your own idea of the answer.
- If there is a rejected earlier answer, write it to `{{run}}/baseline.md` and
  add what the user disliked (in their words) to `{{run}}/task.md`.

Set two run flags for Step 3:
- `workspace`: `"isolated"` if proposers will edit/build project files in parallel, else `"readonly"`.
- `ui_task`: `"yes"` if the task involves UI, layout, or visual output, else `"no"`.

## Step 2: Pick three lenses

Read [lenses.md](./references/lenses.md) and choose 3 orthogonal lenses that
will produce genuinely different answers for this task, targeting what is most
likely to go wrong. Default model tier is `"default"` (inherit active session
model) for all three; optionally assign distinct tiers (`"strong"`, `"default"`,
`"fast"`) for cognitive diversity when the active adapter supports per-subagent
model selection.

## Step 3: Run the council (3 waves, 5 calls)

Read [prompts.md](./references/prompts.md), substitute all `{{...}}`
placeholders (using the values from Steps 0–2), and write the 5 prompt files
into `{{run}}/prompts/`:
- `proposer-A.md`, `proposer-B.md`, `proposer-C.md`
- `chair.md`
- `verifier.md`

Execute the 3 waves using the **exact orchestration mechanics in your active
adapter**, upholding this **Canonical Orchestration Contract** on every runtime:

1. **Orchestrator-only writes to `{{run}}/`**: Subagents never write to
   `{{run}}/`. Each subagent returns its structured deliverable to the
   orchestrator, which writes each wave's canonical files before starting the
   next wave:
   - After Wave 1: `{{run}}/proposal-<ID>.md` for every succeeded proposer, with sections `## Solution`, `## Key decisions`, `## Checks run`, `## Risks` (and `## Screenshots` if present).
   - After Wave 2: `{{run}}/draft.md` (deliverable only) and `{{run}}/chair.md` (decision table).
   - After Wave 3: `{{run}}/final.md` (corrected deliverable only) and `{{run}}/verify.md` (verify report ending with `Requirements: <requirements_status>`).
2. **Wave 1 — Proposers (3 blind parallel calls)**:
   - Launch Proposers A, B, and C concurrently with no visibility into each other.
   - Pass each only its prompt path and a short directive:
     `"Read <prompt_path> and follow it exactly. It is your whole brief. Do NOT write to {{run}}/."`
   - **Partial-failure isolation**: If a proposer fails or returns malformed output, retry it once using the adapter's next fallback model tier. If it still fails, drop it and continue in **2-proposal fallback** mode as long as at least 2 proposers succeed. Abort with an error if fewer than 2 succeed.
3. **Wave 2 — Chair (1 call)**:
   - Launch the Chair after Wave 1 files are written, noting `Available proposals: <comma-separated IDs>.`.
   - Retry once with fallback model tier on failure. Write `draft.md` and `chair.md` mechanically without editing content.
4. **Wave 3 — Red-team Verifier (1 call)**:
   - Launch the Verifier after Wave 2 files are written, noting `Available proposals: <comma-separated IDs>.`.
   - Retry once with fallback model tier on failure. Write `final.md` and `verify.md` mechanically without editing content.

## Step 4: Report

Read only `{{run}}/final.md` and `{{run}}/verify.md`. Give the user:
- The final answer in full (from `final.md`).
- 2–4 bullets on what the council settled (from `verify.md`: `D#`/`Req #` disputes resolved, vetoes, fixes).
- One line on cost: `5 subagent calls` (or `4 subagent calls (2-proposal fallback)`).

If the answer changes files in the user's project (or used `workspace: "isolated"`), ask before applying or merging it.
