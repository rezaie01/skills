# Council Runtime Adapter: OpenAI Codex

Use this adapter when running in **OpenAI Codex** (or an OpenAI Agents runtime with subagent spawning).

## Runtime Bindings

- **`{{run}}`**: `/tmp/council/<yyyymmdd-hhmmss>` (or `<workspace>/.council/<yyyymmdd-hhmmss>` if subagents are sandboxed to the workspace; do not commit `.council/`).
- **`{{scratch_dir}}`**: `/tmp/council-scratch-<yyyymmdd-hhmmss>-<role>` (e.g., `/tmp/council-scratch-20261206-081052-A`)
- **Subagent tool**: Codex's native subagent spawning tool (e.g., `spawn_agent` / `wait` or parallel worker calls) with an independent context per agent.
- **Workspace mapping**:
  - `readonly` $\to$ default workspace (read-only sandbox if available; prompt forbids editing project files).
  - `isolated` $\to$ if inside a git repository, create one detached worktree per proposer before Wave 1:
    `git worktree add --detach /tmp/council-wt-<ts>-<ID> HEAD`
    Point each proposer to its own worktree path in its launch message. After collecting `git diff`s in Wave 1, remove the temporary worktrees (`git worktree remove --force /tmp/council-wt-<ts>-<ID>`). If the workspace is not a git repo, keep `readonly` and require unified diffs in `solution` without modifying project files.
- **Model tier mapping**:
  - `default` $\to$ inherit active session model/reasoning effort (omit explicit override).
  - `strong` / `fast` / `fallback` $\to$ map to higher / standard / lower reasoning effort or configured profile models if the subagent tool exposes a model/effort parameter; otherwise keep all calls on `default` and rely on lens orthogonality.
- **`{{return_instruction}}`**:
  - Proposer: `Return your entire response using these exact top-level markdown headings in order (no extra preamble): ## Solution, ## Key decisions, ## Checks run, ## Risks (and ## Screenshots if UI task is yes). Do not use top-level "## Key decisions", "## Checks run", "## Risks", or "## Screenshots" inside ## Solution.`
  - Chair: `Return your entire response using these exact top-level markdown headings in order (no extra preamble): ## Draft, ## Decision table, ## Summary (listing points, vetoes, disputes as integers). Do not use top-level "## Decision table" or "## Summary" inside ## Draft.`
  - Verifier: `Return your entire response using these exact top-level markdown headings in order (no extra preamble): ## Final, ## Verify report, ## Summary (listing problems_found, fixed, requirements_status). Do not use top-level "## Verify report" or "## Summary" inside ## Final.`

## Wave Execution

**Only the orchestrator writes files into `{{run}}/`** between waves.

1. **Wave 1 — Proposers (parallel)**:
   - Spawn Proposers A, B, and C concurrently in one wave, each instructed:
     `"Read {{run}}/prompts/proposer-<ID>.md and follow it exactly. It is your whole brief. Do NOT write to {{run}}/."`
   - Wait for all 3 to complete. Retry any failed or malformed proposer once (stepping down model/effort tier if configurable). If 1 still fails, drop it and proceed in 2-proposal fallback mode. Abort if fewer than 2 succeed.
   - Write each succeeded response verbatim to `{{run}}/proposal-<ID>.md`.

2. **Wave 2 — Chair**:
   - Spawn 1 Chair agent with:
     `"Read {{run}}/prompts/chair.md and follow it exactly. It is your whole brief. Do NOT write to {{run}}/. Available proposals: <comma-separated valid IDs>."`
   - Retry once on failure or missing headings. Split mechanically without editing content:
     - Body under `## Draft` $\to$ `{{run}}/draft.md`
     - Body under `## Decision table` (plus `## Summary`) $\to$ `{{run}}/chair.md`

3. **Wave 3 — Red-team Verifier**:
   - Spawn 1 Verifier agent with:
     `"Read {{run}}/prompts/verifier.md and follow it exactly. It is your whole brief. Do NOT write to {{run}}/. Available proposals: <comma-separated valid IDs>."`
   - Retry once on failure or missing headings. Split mechanically without editing content:
     - Body under `## Final` $\to$ `{{run}}/final.md`
     - Body under `## Verify report` followed by `\n\nRequirements: <requirements_status>\n` (extracted from `## Summary`) $\to$ `{{run}}/verify.md`
