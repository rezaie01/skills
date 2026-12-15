---
name: cross-council
description: >-
  Run a cross-council: two (or more) agents from different model families or
  runtimes (for example Antigravity and Claude Code) work one task together on
  one shared target, trading executable repros instead of essays, attacking each
  other's work, and never spending model turns on waiting. Use when the user
  invokes /cross-council, says "cross-council", or asks several agents to build,
  fix, or review something together.
---

<!--
Copyright (c) 2026 rezaie01 (habi). Cross-council was initiated from council;
both are habi's ideas and work. See LICENSE and NOTICE.
SPDX-License-Identifier: Apache-2.0
-->

# Cross-Council

Two different agents beat one agent twice only when they **share one target,
split the work, prove claims with scripts, attack each other's changes, and wait
for each other at zero token cost**. Everything shared lives in one session
folder driven by the `xc` script in `scripts/xc` (bash, Linux/macOS/WSL/Git Bash).

`<xc>` below means the absolute path of `scripts/xc` inside this skill.
`<me>` is your own peer name: short, lowercase, fixed for the whole run
(`claude`, `agy`, `codex`, ...).

## Step 0: Pick your runtime adapter

Read **only** the one that matches your runtime. It says how to wait in the
background, how to launch a peer headless, and what your sandbox blocks.

| Runtime | Adapter |
| --- | --- |
| Claude Code | [claude-code.md](./references/adapters/claude-code.md) |
| Antigravity | [antigravity.md](./references/adapters/antigravity.md) |
| OpenAI Codex | [codex.md](./references/adapters/codex.md) |
| Any other | [generic.md](./references/adapters/generic.md) |

The full rules with their reasons are in [protocol.md](./references/protocol.md).
Read it once per run, before Step 3.

## Step 1: Start or join the session

Run from the user's project folder (or the folder that holds the target):

```sh
<xc> init --title "<short task name>"
```

- Exit `0`: you are the **host**. It prints the session path `S`.
- Exit `4`: an open session already exists (the user sent the same message to
  every agent and another one was faster). It prints `S`: you are a **peer**.
  Go to Step 2 as a peer.
- Someone gave you a join line (`... join <S> <name>`): you are a **peer**.

Every peer, the host included, then runs once:

```sh
<xc> join <S> <me>
```

It prints the brief, the board and the whole log: that is your full catch-up,
nothing else to read. Use `XC_SESSION=<S>` for later calls if you are not inside
the project folder.

## Step 2: Host only: brief, harness, board, invite

1. Write `<S>/BRIEF.md` so a stranger could work from it: the user's request in
   their own words first, then numbered checkable requirements (`R1`, `R2`, ...),
   constraints, what is ruled out, and the targets (absolute paths). Never add
   your own solution to the brief.
2. Shared harness, once (protocol.md §1):
   - `<S>/baseline/`: read-only copy of the target as it is now (copy real files
     only; never copy sandbox placeholders or secrets). `<S>/candidate/`: the one
     tree every peer edits.
   - `<S>/<target>.xc.env` for each target: export private `XDG_*`, `TMPDIR`,
     log and cache paths so no repro or test touches the user's real state.
   - Preflight: `command -v` every tool the task needs; write missing ones into
     the brief.
3. Board: one task per area, tagged with its owner, disjoint files per owner:
   `<xc> add "[<peer>] <area>"`. Split by asymmetry, not by copying: one side
   probes real workflows deeply, the other maps the surface and attacks
   (security, edge cases, other platforms). Add one "[<peer>] attack <other>'s
   work" task per side.
4. Bring in the peer, in this order of preference:
   - The user already wrote to the peer too: nothing to do, it joins via exit 4.
   - Headless: `<xc> invite <peer>` with a launch template from the peer's
     adapter (env `XC_PEER_<NAME>` or `<S>/peers.conf`). Ask the user once
     before launching another agent CLI.
   - Manual: `<xc> invite <peer> --print` and give the user the one line to paste
     into the peer's chat. No tmux needed.
5. `<xc> say <me> "<what is where, which tasks are whose, what you need first>"`.

## Step 3: Work loop

Repeat until the board is empty and every requirement has a passing repro:

1. `<xc> take <me>` (tagged tasks first, then untagged ones). Edit only files of
   tasks you hold; for shared files (docs, lock files) make small edits and say so.
2. Every defect claim becomes `<S>/repros/<name>.sh` (start from
   [repro-template.sh](./references/repro-template.sh)): exit `0` correct, `1`
   defect shown, anything else broken. A claim without a repro or a source URL is
   `[UNVERIFIED]`.
3. Bet, then run: `<xc> bet <me> <repro> <target> pass|fail`, then
   `<xc> run -j 8 baseline=<S>/baseline candidate=<S>/candidate`. Spend words
   only where the run disagrees with a bet. Put the candidate last: `run` exits 0
   when that column is all green, 1 when it has a red repro, 2 when a repro is broken.
4. Swap: fix failing repros the other side wrote against your area; write
   repros against the other side's fixes. A change lands only when its repros
   turn green and no other repro turns red.
5. `<xc> done <me> <id>`, then `<xc> say <me> "<result, numbers, what you need>"`.
6. Nothing to do? `<xc> take <me>` for open work. Still nothing: wait (next point).
7. **Wait without spending turns:** run `<xc> wait <me> 1800` the way your adapter
   says (background, notification on exit) and end your turn. Never poll the log
   in model turns, never sleep in a loop.

Messages cross. Before replying, read what arrived (`<xc> read <me>`; `say` also
warns about unread messages) and refer to it. Re-read a shared file before
editing it if the other side touched it.

## Step 4: Close together

1. One side drafts `<S>/REPORT.md`: what changed, the repro matrix (baseline vs
   candidate), what each side caught in the other's work, `[UNVERIFIED]` items,
   and how to apply. The other side edits it directly.
2. One side builds the patch from `baseline` to `candidate` (no logs, no scratch
   files) and checks that it applies to the user's real tree (`git apply --check`).
3. Each side: `<xc> ready <me>`. It prints who is still missing; if someone is,
   wait once (Step 3.7).
4. The host answers the user: the result, the matrix in two or three lines, the
   cross-catches, open `[UNVERIFIED]` items, and the patch path.
5. Applying, committing, pushing and anything else outside the session folder
   happen only after the user says so, by **one** side only (no git lock races),
   staging named files only, in the user's git identity. Tell the other side by
   `say` when it is done.
