<!--
Copyright (c) 2026 rezaie01 (habi) (https://github.com/rezaie01/skills)
SPDX-License-Identifier: Apache-2.0
See LICENSE and NOTICE in the repository root.
-->

# Intake, Should-State & Provisional Plan Gate

Use this reference during Phase 2 after completing shallow read-only recon (Phase 1).

## Target Traits & Aspect Index (`A01`–`A20`)

**Binary traits** (judge each independently):

- `runs continuously`: a service, daemon, schedule, or long-lived session.
- `has external consumers`: people or programs other than its maintainer depend on it.
- `holds persistent state`: something it writes or owns outlives a run.
- `crosses a trust boundary`: data, code, or control passes between parties or privilege levels.
- `has a UI`: a person reads or operates a surface, including terminal and keybinding surfaces.
- `is consumed by an agent`: an automated agent reads it as instructions or calls it.
- `exists only as design`: nothing is built yet.

**Scoping rule:** Triggers are OR-combined and only **nominate** an aspect (`always` nominates it for every target). Then answer the diagnostic question's condition: mark `In-Scope` if the condition holds (or, for an unconditional question, if the answer could affect the target); otherwise mark `Don't apply` with a one-line reason. `exists only as design` never nominates by itself — it changes what counts as evidence (`specified`). Evidence discovered later can reopen a `Don't apply`. Flaws outside `A01`–`A20` are recorded as `X`.

| ID | Aspect | Diagnostic Question | Trait Triggers |
| --- | --- | --- | --- |
| A01 | Architecture | Do the components, their boundaries, and the direction of dependency and control fit the purpose with no more moving parts than it needs? | `always` |
| A02 | Codebase Quality | Where there is authored source or configuration, can a maintainer locate, change, and remove one behavior without editing unrelated places? | `always` |
| A03 | UI | Where the target presents a visual or textual surface to people, does that surface make state and primary actions unambiguous and consistent? | `has a UI` |
| A04 | UX | Where a person operates it to reach a goal, can they predict what an action will do, see what happened, and recover from mistakes? | `has a UI`, `has external consumers` |
| A05 | Developer Experience | Where someone will change it, is there a reproducible path from a clean environment to a verified change with timely feedback? | `always` |
| A06 | Security | Where it crosses a trust boundary or holds secrets or privileges, what can an untrusted party or input cause, and what stops it? | `crosses a trust boundary`, `holds persistent state`, `is consumed by an agent` |
| A07 | Performance | Where delay or resource use affects someone, do the main paths meet that need at realistic sizes? | `runs continuously`, `has external consumers`, `has a UI` |
| A08 | Reliability | Where wrong, lost, or duplicated results matter, do operations stay correct under repetition, concurrency, and interruption? | `runs continuously`, `holds persistent state` |
| A09 | Scalability | Where load, data, or users can grow, which design decision caps growth first, and is that cap within reach during the expected lifetime? | `runs continuously`, `has external consumers`, `holds persistent state` |
| A10 | Testing | Where a regression would be costly, can the risky behaviors be verified repeatably before they reach use? | `always` |
| A11 | Observability | Where it can fail out of sight, can someone learn that it failed and why from what it records or reports? | `runs continuously` |
| A12 | Resilience | Where a dependency or part can fail, is the failure contained, surfaced, and recoverable rather than spreading or passing silently? | `runs continuously`, `crosses a trust boundary` |
| A13 | Data Management | Where state outlives a run, does each item have one authoritative owner, enforced integrity, a safe way to change shape, and a way back after loss? | `holds persistent state` |
| A14 | API & Integration Design | Where another program, agent, or team depends on an interface, is its contract explicit and able to change without silently breaking them? | `has external consumers`, `is consumed by an agent` |
| A15 | Accessibility | Where people use an interface, can those relying on keyboard, assistive technology, or adjusted display settings complete the core tasks? | `has a UI` |
| A16 | Documentation & Knowledge | Where anyone relies on memory or explanation to use or change it, is the needed knowledge written down, findable, and true? | `always` |
| A17 | Deployment & Operations | Where it is installed, deployed, or kept running, can a known state be reproduced, upgraded, and rolled back? | `runs continuously`, `holds persistent state` |
| A18 | Extensibility | Where variation or third-party additions are an actual requirement, can they be added at a defined seam without editing the core? | `has external consumers`, `is consumed by an agent` |
| A19 | Privacy & Compliance | Where personal or regulated data is handled, is each collection, flow, retention, and disclosure justified and controllable? | `holds persistent state`, `crosses a trust boundary` |
| A20 | Product Fit | Does what is built or proposed solve a real need at a complexity and upkeep its purpose justifies? | `always` |

## Execution Depth Modes

- **Basic (default):** One compact confirmation message presenting the inferred
  summary below and asking only for corrections to purpose, constraints, scale,
  risk, lifetime, or aspect scope. Proceed once confirmed (or use defaults in
  non-interactive runs, marking inferred intent `[Assumed]`).
- **Deep (opt-in):** Run multi-round design-tree grilling:
  - Ask every decision whose prerequisites are already settled in one numbered
    round, each with a recommended default.
  - Look up inspectable facts yourself — ask only for user decisions and intent.
  - Recompute open branches after each reply and stop once the frontier is empty.

## Provisional Plan Template

Present this compact summary before Phase 3 deep-reading:

```markdown
### Provisional Architectural Review Plan
- **Target & boundary:** <path/scope, or concept-only>
- **Inferred purpose:** <1–2 sentences> `[Inferred — unconfirmed]`
- **Constraints (scale / risk / lifetime):** <known facts + open gaps>
- **Active traits:** <comma-separated list from the 7 binary traits>
- **Provisional `In-Scope` aspects:** <A## list with 1-phrase reason each>
- **Provisional `Don't apply` aspects:** <A## list with 1-phrase reason each>
- **Not inspected / skipped surfaces:** <secret-bearing filenames listed only, excluded dirs>
- **Defaults:** Basic intake · Review-only until ratification

Reply to confirm, adjust scope/constraints, or switch to Deep grilling.
```

Scope is **provisional**: Phase 3 may reopen any `Don't apply` aspect if
concrete evidence uncovers material risk.
