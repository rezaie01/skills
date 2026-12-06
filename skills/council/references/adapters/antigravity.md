# Council Runtime Adapter: Antigravity

Use this adapter when running in **Antigravity** (`run_workflow` or `define_subagent` / `invoke_subagent` available).

## Runtime Bindings

- **`{{run}}`**: `<appDataDir>/brain/<conversation-id>/scratch/council/<yyyymmdd-hhmmss>`
- **`{{scratch_dir}}`**:
  - Proposer & Verifier: `your own <appDataDir>/brain/<conversation-id>/ (or /tmp)`
  - Chair: `/tmp`
- **Workspace mapping**:
  - `readonly` $\to$ `"inherit"`
  - `isolated` $\to$ `"branch"`
- **Model tier mapping**:
  - `strong` $\to$ `"pro"`
  - `default` $\to$ `"inherit"`
  - `fast` $\to$ `"flash"`
  - `fallback` $\to$ `"flash_lite"`
  - Retry chain: `"pro" -> "inherit" -> "flash" -> "flash_lite"`
- **`{{return_instruction}}`**:
  - Primary (`run_workflow`):
    - Proposer: `Return via the finish tool (matching PROPOSER_SCHEMA).`
    - Chair: `Return via the finish tool (matching CHAIR_SCHEMA).`
    - Verifier: `Return via the finish tool (matching VERIFIER_SCHEMA).`
  - Fallback (`define_subagent`/`invoke_subagent`):
    - Proposer: `Return your entire response using these exact top-level markdown headings in order (no extra preamble): ## Solution, ## Key decisions, ## Checks run, ## Risks (and ## Screenshots if UI task is yes). Do not use top-level "## Key decisions", "## Checks run", "## Risks", or "## Screenshots" inside ## Solution.`
    - Chair: `Return your entire response using these exact top-level markdown headings in order (no extra preamble): ## Draft, ## Decision table, ## Summary (listing points, vetoes, disputes as integers). Do not use top-level "## Decision table" or "## Summary" inside ## Draft.`
    - Verifier: `Return your entire response using these exact top-level markdown headings in order (no extra preamble): ## Final, ## Verify report, ## Summary (listing problems_found, fixed, requirements_status). Do not use top-level "## Verify report" or "## Summary" inside ## Final.`

## Primary Orchestration: `run_workflow`

Run all 3 waves in one `run_workflow` call with `Description="Council: <short goal>"`
and `Args={"run_dir": "{{run}}", "workspace": "<readonly|isolated>", "proposers": [{"id": "A", "lens": "<lens A>", "model": "default"}, ...]}`.
Subagents return deliverables via `finish` (`schema`)—never `write_file` to the
parent `brain/` directory. The script writes all canonical files into `run_dir`.

```python
from pathlib import Path

run = Path(args["run_dir"])
WORKSPACE_MAP = {
    "readonly": "inherit",
    "read-only": "inherit",
    "shared": "inherit",
    "inherit": "inherit",
    "isolated": "branch",
    "branch": "branch",
}
MODEL_MAP = {
    "strong": "pro",
    "default": "inherit",
    "fast": "flash",
    "fallback": "flash_lite",
}
FALLBACK_CHAIN = {"pro": "inherit", "inherit": "flash", "flash": "flash_lite"}

raw_ws = args.get("workspace", "readonly")
if raw_ws not in WORKSPACE_MAP:
    raise ValueError(f"Unknown workspace mode: {raw_ws!r}")
workspace_mode = WORKSPACE_MAP[raw_ws]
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

async def run_agent(prompt_path, role_name, schema, model="default", workspace="inherit", isolate=False, extra=""):
    msg = (
        f"Read {prompt_path} and follow it exactly. It is your whole brief. "
        "Do NOT write to the parent brain/ directory; return your result via `finish`."
    )
    if extra:
        msg += f" {extra}"
    cur_model = MODEL_MAP.get(model, model)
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
        model=p.get("model", "default"),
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

## Fallback Orchestration: `define_subagent` + `invoke_subagent`

If `run_workflow` is unavailable, define a subagent with `define_subagent`
(`EnableWriteTools: true`, `EnableSubagentTools: false`) and invoke the 3 waves
with `invoke_subagent` (pass `Workspace: "branch"` for proposers when
`workspace` is `isolated`), passing:
`"Read <path> and follow it exactly. It is your whole brief. Do NOT write to the parent brain/ directory."`

Mechanically split the returned top-level markdown sections (without editing
content) and write each wave's files into `{{run}}/` before launching the next wave:

1. **Wave 1**: Invoke proposers A, B, and C in parallel in one turn, then wait for reactive wakeup. If 1 fails after 1 retry (stepping down via the retry chain `"pro" -> "inherit" -> "flash" -> "flash_lite"`), proceed with 2 proposals (abort if < 2). Write each succeeded response to `{{run}}/proposal-<ID>.md`.
2. **Wave 2**: Invoke the chair (noting `Available proposals: <IDs>.`), then wait for reactive wakeup. Retry once on failure (stepping down via the retry chain). Write `## Draft` $\to$ `{{run}}/draft.md` and `## Decision table` (plus `## Summary`) $\to$ `{{run}}/chair.md`.
3. **Wave 3**: Invoke the verifier (noting `Available proposals: <IDs>.`), then wait for reactive wakeup. Retry once on failure (stepping down via the retry chain). Write `## Final` $\to$ `{{run}}/final.md` and `## Verify report` followed by `\n\nRequirements: <requirements_status>\n` $\to$ `{{run}}/verify.md`.
