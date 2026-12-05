---
name: council
description: >-
  Run a 3-wave, 5-subagent council (3 parallel lens-based proposers, 1 chair
  deciding by veto/majority/evidence, and 1 red-team verifier) to produce a
  high-confidence answer at fixed cost. Use when the user invokes /council or
  asks for a multi-perspective, adversarial, or high-stakes review/solution.
---

# Council

You are the orchestrator. You never solve, vote, or judge. Every subagent call
has a fixed overhead, so each run uses **exactly 5 calls**: 3 proposers, 1
chair, and 1 verifier.

Determine the task text from the user's request that triggered this skill. If
no new task text was provided, use the user's latest request in the conversation
and treat your last answer to it as the baseline to beat.

## Step 1: Write the brief (no subagent)

Create a run directory inside the conversation scratch directory so the
workspace stays clean:

`<appDataDir>/brain/<conversation-id>/scratch/council/<yyyymmdd-hhmmss>/`

Subagents cannot see this conversation, so write `{{run}}/task.md` to stand
alone:

- The request in the user's words, plus every requirement, constraint, audience,
  format, and length limit stated anywhere in the conversation, and any context
  a stranger needs (absolute file paths, pasted data).
- A numbered **Requirements** list: each stated requirement as one checkable
  line. Include only what the user stated or what is unavoidable for the task
  to work; never add your own idea of the answer.
- If there is a rejected earlier answer, write it to `{{run}}/baseline.md` and
  add what the user disliked (in their words) to `{{run}}/task.md`.

## Step 2: Pick three lenses

Read [lenses.md](./references/lenses.md) and choose 3 lenses that will produce
genuinely different answers for this task, targeting what is most likely to go
wrong.

## Step 3: Run the council (3 waves, 5 calls)

Read [prompts.md](./references/prompts.md), substitute `{{...}}` placeholders,
and write the 5 prompt files into `{{run}}/prompts/`:
- `proposer-A.md`, `proposer-B.md`, `proposer-C.md`
- `chair.md`
- `verifier.md`

### Primary orchestration: `run_workflow`

Execute all 3 waves in a single `run_workflow` script using `phase`, `parallel`,
and `agent` with `workspace="inherit"` and `schema={"type": "string"}` (each
agent must pass its one-line status to `finish`). Wrap each `agent()` call in
an `async def` helper with a `try/except` for 1x retry so a single proposer
failure does not cancel siblings in `parallel()`. Wait for the background
workflow notification rather than polling.

```python
async def run_with_retry(prompt_path, role_name):
    msg = (
        f"Read {prompt_path} and follow it exactly. It is your whole brief. "
        "When finished, pass your one-line status reply to the `finish` tool."
    )
    for attempt in range(2):
        try:
            return await agent(
                prompt=msg,
                schema={"type": "string"},
                role=role_name,
                workspace="inherit",
            )
        except Exception:
            if attempt == 1:
                raise

phase("Proposers")
await parallel(
    [("A", f"{run}/prompts/proposer-A.md"),
     ("B", f"{run}/prompts/proposer-B.md"),
     ("C", f"{run}/prompts/proposer-C.md")],
    lambda item: run_with_retry(item[1], f"Proposer {item[0]}"),
)

phase("Chair")
await run_with_retry(f"{run}/prompts/chair.md", "Chair")

phase("Verifier")
await run_with_retry(f"{run}/prompts/verifier.md", "Verifier")
```

### Fallback orchestration: `define_subagent` + `invoke_subagent`

If `run_workflow` is unavailable, define a subagent with `define_subagent`
(`EnableWriteTools: true`) and invoke the 3 waves with `invoke_subagent`,
passing `"Read <path> and follow it exactly. It is your whole brief."`:

1. **Wave 1**: Invoke proposers A, B, and C in parallel in one turn, then stop
   calling tools to wait for reactive wakeup (never poll).
2. **Wave 2**: Invoke the chair, then wait for reactive wakeup.
3. **Wave 3**: Invoke the verifier, then wait for reactive wakeup.

If any subagent call fails, re-run it once; never do its work yourself.

## Step 4: Report

Read only `{{run}}/final.md` and `{{run}}/verify.md`. Give the user:
- The final answer in full (from `final.md`).
- 2–4 bullets on what the council settled (from `verify.md`: disputes resolved,
  vetoes, fixes).
- One line on cost: `5 subagent calls`.

If the answer changes files in the user's project, ask before applying it.
