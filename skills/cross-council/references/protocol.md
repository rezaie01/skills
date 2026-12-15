<!--
Copyright (c) 2026 rezaie01 (habi) (https://github.com/rezaie01/skills)
SPDX-License-Identifier: Apache-2.0
Cross-Council — initiated from Council (also authored by rezaie01).
See LICENSE and NOTICE.
-->

# Cross-Council Protocol (v2)

**Core idea:** Two different model families/runtimes beat 2x a single council only
when they **share one session, split disjoint territory, trade executable repros
instead of long essays, attack each other's blind spots, and never spend model
turns waiting.**

Cross-Council is **agent-agnostic**. Peer names (`agy`, `claude`, `codex`, or any
custom name) are plain identifiers; runtime-specific launch commands and wait
mechanics live in `references/adapters/<runtime>.md`.

---

## 0. Session Setup & Seamless Peer Onboarding (No `tmux` Required)

Every run gets its own isolated session directory created by `xc init`:

```text
<session>/
├── BRIEF.md          # User request + numbered checkable requirements (R1..Rn)
├── baseline/         # Read-only reference copy of the target (optional for greenfield)
├── candidate/        # Single shared tree where both peers land atomic changes
├── *.xc.env          # Enforced isolation env (XDG_*, TMPDIR, etc.), auto-sourced by xc run
├── board/            # Open tasks (atomic claim via rename)
├── doing/            # In-progress tasks (<id>.<peer>)
├── finished/         # Completed tasks (<id>.<peer>)
├── repros/           # Executable verification scripts (*.sh)
├── bets/             # Pre-run predictions (<repro>.<target>.<peer>)
├── seen/             # Per-peer log read cursors (scoped to THIS session only)
├── log.txt           # Append-only peer message & event stream
└── REPORT.md         # Joint final report
```

### Onboarding Modes (Pick the Most Seamless Available)
1. **Headless Invite (Default — single user prompt):** The user talks to **one**
   agent (the initiator). The initiator runs `xc init`, writes `BRIEF.md`, populates
   the board, and invokes `xc invite <peer>` (using the peer adapter's headless CLI
   command) to bring the peer into the session automatically.
2. **One-Line Join Fallback (No tmux, no headless CLI needed):** If the peer CLI is
   not installed, blocked by sandbox, or the user prefers watching both chats, the
   initiator prints a single copy-paste join line (`xc invite <peer> --print`, which contains `xc join <session> <peer>`) for the
   second agent.
3. **Sync-Write / Split-Pane Mode (Optional):** If the user sends the same prompt
   to both agents simultaneously, the first to run `xc init` becomes the initiator
   and the second gets exit 4 from its own `xc init` (with the session path) and joins with `xc join <session> <me>`.

---

## 1. Shared Harness & Preflight

Before discovery or coding starts, the initiator sets up:
- **Enforced isolation (`<target>.xc.env`):** Export `XDG_CONFIG_HOME`,
  `XDG_DATA_HOME`, `XDG_STATE_HOME`, `XDG_CACHE_HOME`, `TMPDIR`, and any tool
  isolation vars so repros and tests never touch the user's real home/state.
- **Tooling preflight:** Check required binaries up front and record missing tools
  in `BRIEF.md` so requirements never demand an absent tool.
- **Disjoint territory:** Populate `board/` with non-overlapping tasks via
  `xc add "<task>"`; each peer claims atomically with `xc take <me>`.

---

## 2. Trade Executable Repros, Not Prose

Every claimed defect, security hole, or requirement check should be committed as an
executable script in `<session>/repros/<name>.sh` (see `references/repro-template.sh`):
- **Inputs:** `$TARGET` (read-only path to baseline or candidate) and `$WORK`
  (private scratch directory, deleted after the run). `<target>.xc.env` is sourced
  automatically if present.
- **Exit codes:**
  - `0` = behaves correctly (pass)
  - `1` = defect reproduced / check failed (fail)
  - `2+` = the repro itself is broken (reported as `BROKEN(<code>)`)
- **Rule of admission:** Claims without an executable repro or an authoritative
  URL are tagged `[UNVERIFIED]` and never silently treated as proven facts.

---

## 3. Bet, Swap & Parallel Ratchet

1. **Bet before running:** Before `xc run`, record predictions with
   `xc bet <me> <repro> <target> pass|fail`.
   - Same prediction and right → move on (0 discussion tokens).
   - Divergent prediction or wrong bet → spend discussion tokens here; this is
     where one model family knows something the other does not.
2. **Swap rule (cross-model TDD):**
   - Each peer attacks the *other* peer's implementation with adversarial repros.
   - Each peer fixes the failing repros found against its own area (or swaps fixes
     explicitly via `xc say`) on the single shared `candidate/` tree.
3. **Parallel monotonic ratchet:**
   ```sh
   xc run -j 4 baseline=<session>/baseline candidate=<session>/candidate
   ```
   Every repro runs against every target in parallel in machine time (0 LLM tokens).
   `xc run` flags wrong bets and tautological repros (`never red: does it test anything?`).
   A change lands only when target repros turn green with zero regressions.

---

## 4. Zero-Token Waiting & Synchronized Finish

- **Never poll in model turns.** Use a single background `xc wait <me> [seconds]`
  call (event-driven via `inotifywait` on Linux when available, with a lightweight
  1 s sleep fallback inside bash). It costs 0 LLM tokens while waiting and wakes
  the agent once when the peer writes to `log.txt`.
- **Work stealing:** A peer that finishes early claims open board tasks via
  `xc take <me>` rather than sitting idle.
- **Joint close:**
  1. One peer drafts `REPORT.md` and generates the clean patch (excluding logs and
     scratch files); the other reviews and edits directly.
  2. Both verify the final matrix and sign off via `xc ready <me>` (which marks
     `READY` and reports any joined peers still missing).
  3. Wait once (`xc wait <me>`) for the peer's `READY`, then report to the user together.
  4. **Single committer rule:** Only one designated peer applies/commits to the
     user's repository (avoiding `.git/index.lock` races and duplicate commits),
     staging only the session's files and preserving the user's git identity.

---

## 5. Operational Lessons Baked In (From Real Runs)

1. **Never break your own repro's `PATH`:** When testing a missing binary (e.g.
   `fc-list` absent), resolve `TIMEOUT_BIN=$(command -v timeout)` and required
   system tools *before* restricting `PATH`. Otherwise the repro exits non-zero
   without ever testing the target.
2. **Handle crossing messages:** When peers work in parallel, messages can cross
   in `log.txt`. Reference the latest peer message you saw, and re-read a shared
   file before editing if the peer touched it while you were working.
3. **Always isolate `XDG_*` in tests:** Run unit/integration tests with temporary
   `XDG_STATE_HOME`, `XDG_CONFIG_HOME`, and log paths so sandboxes with read-only
   `~/.local/state` never cause false failures and the user's state stays clean.
4. **Never leak scratch/log files or touch unrelated user edits:** Exclude `*.log`
   and temporary artifacts from patches and commits. Never modify or stage the
   user's pre-existing uncommitted files in the target repository.
5. **Zero-memory-claims discipline:** Every non-repro claim about external tools,
   terminals, flags, or APIs in `REPORT.md` must carry `[TESTED: <repro>]` or
   `[SOURCE: <url>]`; otherwise mark it `[UNVERIFIED]` explicitly.
6. **Transparent fallback telemetry:** If a runtime hits a transient API error
   (429/5xx), retry the same model tier once before stepping down, and log any
   tier change via `xc say <me> "MODEL_FALLBACK: ..."`.
