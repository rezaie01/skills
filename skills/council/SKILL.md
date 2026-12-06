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
3 proposers, 1 chair, and 1 verifier.

Determine the task text from the user's request that triggered this skill. If
no new task text was provided, use the user's latest request in the conversation
and treat your last answer to it as the baseline to beat.

## Step 1: Write the brief (no subagent)

Create a run directory inside your conversation scratch directory:

`<appDataDir>/brain/<conversation-id>/scratch/council/<yyyymmdd-hhmmss>/`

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
- `workspace`: `"branch"` if proposers will edit/build project files in parallel, else `"inherit"`.
- `ui_task`: `"yes"` if the task involves UI, layout, or visual output, else `"no"`.

## Step 2: Pick three lenses

Read [lenses.md](./references/lenses.md) and choose 3 orthogonal lenses that
will produce genuinely different answers for this task, targeting what is most
likely to go wrong. Default `model` is `"inherit"` for all three; optionally
vary `model` (`"pro"`, `"inherit"`, `"flash"`) for cognitive diversity.

## Step 3: Run the council (3 waves, 5 calls)

Read [prompts.md](./references/prompts.md), substitute `{{...}}` placeholders,
and write the 5 prompt files into `{{run}}/prompts/`:
- `proposer-A.md`, `proposer-B.md`, `proposer-C.md`
- `chair.md`
- `verifier.md`

### Primary orchestration: `run_workflow`

Run all 3 waves in one `run_workflow` call with `Description="Council: <short goal>"`
and `Args={"run_dir": "{{run}}", "workspace": "<inherit|branch>", "proposers": [{"id": "A", "lens": "<lens A>", "model": "inherit"}, ...]}`.
Subagents return deliverables via `finish` (`schema`)—never `write_file` to
the parent `brain/` directory. The script writes the files into `run_dir`.

```python
from pathlib import Path

run = Path(args["run_dir"])
workspace_mode = args.get("workspace", "inherit")
proposers = args["proposers"]

PROPOSER_SCHEMA = {
    "type": "object",
    "properties": {
        "solution": {"type": "string"},
        "key_decisions": {"type": "array", "items": {"type": "string"}},
        "checks_run": {"type": "string"},
        "risks": {"type": "array", "items": {"type": "string"}},
        "screenshots": {"type": "array", "items": {"type": "string"}},
    },
    "required": ["solution", "key_decisions", "checks_run", "risks"],
}
CHAIR_SCHEMA = {
    "type": "object",
    "properties": {
        "draft": {"type": "string"},
        "decision_table": {"type": "string"},
        "points": {"type": "integer"},
        "vetoes": {"type": "integer"},
        "disputes": {"type": "integer"},
    },
    "required": ["draft", "decision_table", "points", "vetoes", "disputes"],
}
VERIFIER_SCHEMA = {
    "type": "object",
    "properties": {
        "final": {"type": "string"},
        "verify_report": {"type": "string"},
        "problems_found": {"type": "integer"},
        "fixed": {"type": "integer"},
        "requirements_status": {"type": "string"},
    },
    "required": ["final", "verify_report", "problems_found", "fixed", "requirements_status"],
}

FALLBACK_CHAIN = {"pro": "inherit", "inherit": "flash", "flash": "flash_lite"}

async def run_agent(prompt_path, role_name, schema, model="inherit", workspace="inherit", isolate=False, extra=""):
    msg = (
        f"Read {prompt_path} and follow it exactly. It is your whole brief. "
        "Do NOT write to the parent brain/ directory; return your result via `finish`."
    )
    if extra:
        msg += f" {extra}"
    cur_model = model
    for attempt in range(2):
        try:
            return await agent(
                prompt=msg,
                schema=schema,
                role=role_name,
                workspace=workspace,
                model=cur_model,
            )
        except Exception as exc:
            log(f"{role_name} attempt {attempt + 1} ({cur_model}) failed: {exc}")
            if attempt == 0:
                cur_model = FALLBACK_CHAIN.get(cur_model, "flash_lite")
            elif isolate:
                return {"_error": str(exc)}
            else:
                raise

phase("Proposers")
raw_results = await parallel(
    proposers,
    lambda p: run_agent(
        run / "prompts" / f"proposer-{p['id']}.md",
        f"Proposer {p['id']} ({p['lens']})",
        PROPOSER_SCHEMA,
        model=p.get("model", "inherit"),
        workspace=workspace_mode,
        isolate=True,
    ),
)

valid_ids = []
for p, res in zip(proposers, raw_results):
    if "_error" in res:
        log(f"Proposer {p['id']} dropped: {res['_error']}")
        continue
    valid_ids.append(p["id"])
    md = (
        f"## Solution\n{res['solution']}\n\n"
        f"## Key decisions\n" + "\n".join(res["key_decisions"]) + "\n\n"
        f"## Checks run\n{res['checks_run']}\n\n"
        f"## Risks\n" + "\n".join(res["risks"]) + "\n"
    )
    if res.get("screenshots"):
        md += "\n## Screenshots\n" + "\n".join(res["screenshots"]) + "\n"
    (run / f"proposal-{p['id']}.md").write_text(md)

if len(valid_ids) < 2:
    raise RuntimeError(f"Only {len(valid_ids)} proposer(s) succeeded; need at least 2.")

avail = f"Available proposals: {', '.join(valid_ids)}."
phase("Chair")
chair_res = await run_agent(
    run / "prompts" / "chair.md",
    f"Chair ({'+'.join(valid_ids)})",
    CHAIR_SCHEMA,
    extra=avail,
)
(run / "draft.md").write_text(chair_res["draft"])
(run / "chair.md").write_text(chair_res["decision_table"])
log(f"Chair: {chair_res['points']} points, {chair_res['vetoes']} vetoes, {chair_res['disputes']} disputes")

phase("Verifier")
ver_res = await run_agent(
    run / "prompts" / "verifier.md",
    "Verifier (Red-team)",
    VERIFIER_SCHEMA,
    extra=avail,
)
(run / "final.md").write_text(ver_res["final"])
(run / "verify.md").write_text(f"{ver_res['verify_report']}\n\nRequirements: {ver_res['requirements_status']}\n")
log(f"Verifier: {ver_res['problems_found']} found, {ver_res['fixed']} fixed ({ver_res['requirements_status']})")
```

Wait for the background workflow notification rather than polling.

### Fallback orchestration: `define_subagent` + `invoke_subagent`

If `run_workflow` is unavailable, define a subagent with `define_subagent`
(`EnableWriteTools: true`, `EnableSubagentTools: false`) and invoke the 3 waves
with `invoke_subagent` (pass `Workspace: "branch"` for proposers if code-mutating),
passing `"Read <path> and follow it exactly. It is your whole brief. Do NOT write to the parent brain/ directory."`
Subagents return their structured deliverable in their final response; you write
each wave's files (`proposal-*.md`, `draft.md`/`chair.md`, `final.md`/`verify.md`)
into `{{run}}/` before launching the next wave:

1. **Wave 1**: Invoke proposers A, B, and C in parallel in one turn, then wait for reactive wakeup. If 1 fails after 1 retry (falling back to `"flash"`), proceed with 2 proposals.
2. **Wave 2**: Invoke the chair (noting which proposals are available), then wait for reactive wakeup.
3. **Wave 3**: Invoke the verifier (noting which proposals are available), then wait for reactive wakeup.

## Step 4: Report

Read only `{{run}}/final.md` and `{{run}}/verify.md`. Give the user:
- The final answer in full (from `final.md`).
- 2–4 bullets on what the council settled (from `verify.md`: `D#`/`Req #` disputes resolved, vetoes, fixes).
- One line on cost: `5 subagent calls` (or `4 subagent calls (2-proposal fallback)`).

If the answer changes files in the user's project (or used `workspace="branch"`), ask before applying or merging it.
