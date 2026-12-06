# Council Runtime Adapter: Generic (Any Agent Runtime)

Use this adapter on any agent runtime other than Antigravity, Claude Code, or
OpenAI Codex (e.g., Cursor, Gemini CLI, Windsurf, OpenCode, or custom MCP
orchestrators).

## Prerequisite: Subagent Capability Check (Fail-Fast)

The council's quality guarantee depends on **blind, independent proposers** and
**isolated Chair/Verifier contexts**.
- If your runtime provides a tool to spawn isolated subagents/workers, bind the
  primitives below and execute the 3 waves.
- If your runtime has **no subagent-spawning or isolated-context capability**,
  **stop and inform the user**. Do NOT silently simulate 3 blind proposers inside
  one shared context (that destroys blindness and red-team isolation while
  reporting false council rigor). Only run a clearly labeled degraded
  single-context simulation if the user explicitly opts in.

## Runtime Bindings

- **`{{run}}`**: `/tmp/council/<yyyymmdd-hhmmss>` (or `<workspace>/.council/<yyyymmdd-hhmmss>` if subagents cannot read `/tmp`; do not commit `.council/`).
- **`{{scratch_dir}}`**: `/tmp/council-scratch-<yyyymmdd-hhmmss>-<role>`
- **Workspace mapping**:
  - `readonly` $\to$ default workspace (prompt forbids editing project files).
  - `isolated` $\to$ use the runtime's native branch/worktree isolation, or create detached git worktrees before Wave 1 (`git worktree add --detach /tmp/council-wt-<ts>-<ID> HEAD`) and remove them after Wave 1 (`git worktree remove --force /tmp/council-wt-<ts>-<ID>`). If not a git repo, keep `readonly` and require unified diffs in `solution`.
- **Model tier mapping**: Use the active session default unless the runtime's subagent tool exposes a model parameter, in which case map `strong` / `default` / `fast` / `fallback` to its flagship / default / fast / lightweight models.
- **`{{return_instruction}}`**:
  - Proposer: `Return your entire response using these exact top-level markdown headings in order (no extra preamble): ## Solution, ## Key decisions, ## Checks run, ## Risks (and ## Screenshots if UI task is yes). Do not use top-level "## Key decisions", "## Checks run", "## Risks", or "## Screenshots" inside ## Solution.`
  - Chair: `Return your entire response using these exact top-level markdown headings in order (no extra preamble): ## Draft, ## Decision table, ## Summary (listing points, vetoes, disputes as integers). Do not use top-level "## Decision table" or "## Summary" inside ## Draft.`
  - Verifier: `Return your entire response using these exact top-level markdown headings in order (no extra preamble): ## Final, ## Verify report, ## Summary (listing problems_found, fixed, requirements_status). Do not use top-level "## Verify report" or "## Summary" inside ## Final.`

## Wave Execution

**Only the orchestrator writes files into `{{run}}/`** between waves.

1. **Wave 1 — Proposers (A, B, C)**:
   - Spawn Proposers A, B, and C in parallel (or sequentially in separate fresh contexts if the runtime cannot fan out concurrently—never in one shared context).
   - Directive: `"Read {{run}}/prompts/proposer-<ID>.md and follow it exactly. It is your whole brief. Do NOT write to {{run}}/."`
   - To preserve strict blindness during sequential execution, hold proposer outputs in memory and write `{{run}}/proposal-<ID>.md` only **after** all 3 proposers have finished.
   - Retry a failed or malformed proposer once (on a fallback model if available). Proceed with 2 proposals if 1 still fails; abort if fewer than 2 succeed.

2. **Wave 2 — Chair**:
   - Spawn 1 fresh subagent with:
     `"Read {{run}}/prompts/chair.md and follow it exactly. It is your whole brief. Do NOT write to {{run}}/. Available proposals: <comma-separated valid IDs>."`
   - Retry once on failure. Split mechanically without editing content:
     - Body under `## Draft` $\to$ `{{run}}/draft.md`
     - Body under `## Decision table` (plus `## Summary`) $\to$ `{{run}}/chair.md`

3. **Wave 3 — Red-team Verifier**:
   - Spawn 1 fresh subagent with:
     `"Read {{run}}/prompts/verifier.md and follow it exactly. It is your whole brief. Do NOT write to {{run}}/. Available proposals: <comma-separated valid IDs>."`
   - Retry once on failure. Split mechanically without editing content:
     - Body under `## Final` $\to$ `{{run}}/final.md`
     - Body under `## Verify report` followed by `\n\nRequirements: <requirements_status>\n` (extracted from `## Summary`) $\to$ `{{run}}/verify.md`
