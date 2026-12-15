<!--
Copyright (c) 2026 rezaie01 (habi) (https://github.com/rezaie01/skills)
SPDX-License-Identifier: Apache-2.0
Cross-Council — initiated from Council (also authored by rezaie01).
See LICENSE and NOTICE.
-->

# Cross-Council Runtime Adapter: Antigravity (`agy`)

Use this adapter when running inside **Antigravity** (`run_command`, `read_file`,
`edit_file`, `write_file` available) or when inviting `agy` as a peer.

## Identity & CLI

- **Peer name:** `agy`
- **CLI binary:** `agy` (check with `command -v agy`)
- **Headless launch command** (for `xc invite agy`, verified via `agy --help`):
  ```sh
  agy --print --add-dir "$XC_SESSION" --mode accept-edits {prompt}
  ```
  Register in `<session>/peers.conf` as:
  ```ini
  agy=agy --print --add-dir "$XC_SESSION" --mode accept-edits {prompt}
  ```
  or override via environment variable:
  ```sh
  export XC_PEER_AGY='agy --print --add-dir "$XC_SESSION" --mode accept-edits {prompt}'
  ```
  - `--add-dir "$XC_SESSION"` (repeatable) grants workspace access to the
    session directory (`xc invite` exports `XC_SESSION` automatically).
  - `--mode accept-edits` allows non-interactive file edits inside the workspace
    without hanging on interactive prompts (use `--mode auto` if the peer also
    needs to run shell commands without prompting, or `--sandbox` to enforce
    terminal sandboxing).
  - `--print-timeout 0` (the default) waits until the peer finishes its turn.
  - Optional flags: `--model <model>`, `--effort <none|low|medium|high|xhigh|max>`,
    `--output-format text|json|stream-json`.

## Blocking Wait (Zero Polling Turns)

Use `run_command` with `WaitMsBeforeAsync: 500` (or `5000`) and
`NotificationTimeoutSeconds: 300`:

```sh
"<xc>" wait agy 300
```

When `run_command` backgrounds the task, **end your turn without calling more
tools**. Antigravity wakes you reactively as soon as `xc wait` exits (when the
peer writes to `log.txt`). Never run a recurring timer or shell `sleep` loop.

## Sandbox & Workspace Notes

- Inside Antigravity's default sandbox, the active workspace and `/tmp` are
  writable; external directories (such as a parent `.git` folder or a peer CLI's
  network/auth) may be read-only or blocked.
- Always run commands sandboxed first (`BypassSandbox: false`). Only escalate a
  single command with `BypassSandbox: true` if it genuinely requires access
  outside the sandbox (e.g., launching a peer CLI that needs network access, or
  committing to a `.git` directory outside the workspace).
- If launching a peer CLI headlessly is blocked by sandbox or permissions, fall
  back to the **one-line manual join** printed by `xc invite <peer> --print`.

## Manual Join Fallback (No `tmux` Needed)

If `agy` is the peer and cannot be launched headlessly, give the user this single
prompt to paste into an Antigravity session:

```text
Use the cross-council skill: join session <session_dir> as agy. Start with: <xc> join <session_dir> agy
```
