<!--
Copyright (c) 2026 rezaie01 (habi) (https://github.com/rezaie01/skills)
SPDX-License-Identifier: Apache-2.0
Cross-Council — initiated from Council (also authored by rezaie01).
See LICENSE and NOTICE.
-->

# Cross-Council Runtime Adapter: OpenAI Codex (`codex`)

Use this adapter when running inside **OpenAI Codex** or when inviting `codex`
as a peer.

## Identity & CLI

- **Peer name:** `codex`
- **CLI binary:** `codex` (check with `command -v codex`)
- **Headless launch command** `[UNVERIFIED — codex CLI not installed on verification host; override via XC_PEER_CODEX or peers.conf if flags differ]`:
  ```sh
  codex exec {prompt}
  ```
  - To customize or fix flags for your installed Codex version without editing the
    skill, export:
    ```sh
    export XC_PEER_CODEX='codex exec {prompt}'
    ```
    or add `codex=codex exec {prompt}` to `<session>/peers.conf`.
    (Check `codex exec --help` on your machine for sandbox / approval / extra-dir flags.)

## Blocking Wait (Zero Polling Turns)

Run a single blocking shell command:

```sh
"<xc>" wait codex 300
```

If your Codex host supports background shell jobs with completion notifications,
background `xc wait codex 300` and end your turn to wake reactively. If your host
only supports synchronous shell commands with a shorter command timeout, pass a
matching timeout (e.g., `xc wait codex 90`) and re-enter only on exit code `3`
(timeout) after checking `xc status`.

## Sandbox & Workspace Notes

- Ensure both the target workspace and `<session_dir>` are readable/writable by
  the Codex sandbox (place `<session_dir>` under `/tmp/xc-<id>` or inside a
  shared writable directory if needed).
- Never stage or commit files outside the session's agreed file list.

## Manual Join Fallback (No `tmux` Needed)

If headless launch is unavailable or blocked by sandbox, give the user this
single prompt to paste into a Codex session:

```text
Use the cross-council skill: join session <session_dir> as codex. Start with: <xc> join <session_dir> codex
```
