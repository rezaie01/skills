# Council Runtime Adapter: Claude Code

Use this adapter when running in **Claude Code** (`Agent` tool available).

## Runtime Bindings

- **Task input**: Use `$ARGUMENTS` if provided via `/council <task>`; otherwise use the user's latest request in the conversation.
- **`{{run}}`**: `<workspace>/.council/<yyyymmdd-hhmmss>` (absolute path; or `/tmp/council/<yyyymmdd-hhmmss>` if the workspace is read-only or must stay untracked). Do not commit `.council/`.
- **`{{scratch_dir}}`**: `/tmp/council-scratch-<yyyymmdd-hhmmss>-<role>` (e.g., `/tmp/council-scratch-20261206-081052-A`)
- **Subagent tool**: `Agent` with `subagent_type: "general-purpose"`.
- **Workspace mapping**:
  - `readonly` $\to$ default workspace (prompt forbids editing project files).
  - `isolated` $\to$ pass `isolation: "worktree"` on each Wave 1 Proposer `Agent` call. If unsupported in the current environment, create detached git worktrees before Wave 1 (`git worktree add --detach /tmp/council-wt-<ts>-<ID> HEAD`), point each proposer at its worktree path, and remove them after Wave 1 (`git worktree remove --force /tmp/council-wt-<ts>-<ID>`). If the workspace is not a git repo, keep `readonly` and require unified diffs in `solution` without modifying project files.
- **Model tier mapping** (optional; omit `model` for `"default"` to inherit the active session model):
  - `strong` $\to$ `"opus"`
  - `default` $\to$ omit `model` (inherit active session model)
  - `fast` $\to$ `"sonnet"`
  - `fallback` $\to$ `"haiku"`
  - Retry chain: `"opus" -> "sonnet" -> "haiku"` (or default $\to$ `"sonnet"` $\to$ `"haiku"`)
- **`{{return_instruction}}`**:
  - Proposer: `Return your entire response using these exact top-level markdown headings in order (no extra preamble): ## Solution, ## Key decisions, ## Checks run, ## Risks (and ## Screenshots if UI task is yes). Do not use top-level "## Key decisions", "## Checks run", "## Risks", or "## Screenshots" inside ## Solution.`
  - Chair: `Return your entire response using these exact top-level markdown headings in order (no extra preamble): ## Draft, ## Decision table, ## Summary (listing points, vetoes, disputes as integers). Do not use top-level "## Decision table" or "## Summary" inside ## Draft.`
  - Verifier: `Return your entire response using these exact top-level markdown headings in order (no extra preamble): ## Final, ## Verify report, ## Summary (listing problems_found, fixed, requirements_status). Do not use top-level "## Verify report" or "## Summary" inside ## Final.`

## Wave Execution (`Agent` Tool)

**Only the orchestrator writes files into `{{run}}/`** between waves.

1. **Wave 1 — Proposers (parallel)**:
   - In a **single assistant turn**, issue 3 parallel `Agent` calls (`subagent_type: "general-purpose"`) for Proposers A, B, and C.
   - Prompt each with:
     `"Read {{run}}/prompts/proposer-<ID>.md and follow it exactly. It is your whole brief. Do NOT write to {{run}}/."`
   - If any proposer errors or omits required headings, retry it once with the next fallback model tier. If it still fails, drop it and continue in 2-proposal fallback mode. Abort if fewer than 2 proposers succeed.
   - Write each succeeded proposer's canonical sections verbatim to `{{run}}/proposal-<ID>.md`.

2. **Wave 2 — Chair**:
   - Issue 1 `Agent` call (`subagent_type: "general-purpose"`, no worktree):
     `"Read {{run}}/prompts/chair.md and follow it exactly. It is your whole brief. Do NOT write to {{run}}/. Available proposals: <comma-separated valid IDs>."`
   - Retry once with fallback model tier on failure or missing headings.
   - Split mechanically on the exact top-level headings (without editing content):
     - Body under `## Draft` $\to$ `{{run}}/draft.md`
     - Body under `## Decision table` (plus `## Summary`) $\to$ `{{run}}/chair.md`

3. **Wave 3 — Red-team Verifier**:
   - Issue 1 `Agent` call (`subagent_type: "general-purpose"`, no worktree):
     `"Read {{run}}/prompts/verifier.md and follow it exactly. It is your whole brief. Do NOT write to {{run}}/. Available proposals: <comma-separated valid IDs>."`
   - Retry once with fallback model tier on failure or missing headings.
   - Split mechanically:
     - Body under `## Final` $\to$ `{{run}}/final.md`
     - Body under `## Verify report` followed by `\n\nRequirements: <requirements_status>\n` (extracted from `## Summary`) $\to$ `{{run}}/verify.md`
