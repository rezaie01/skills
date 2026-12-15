<!--
Copyright (c) 2026 rezaie01 (habi). Cross-council was initiated from council;
both are habi's ideas and work. See LICENSE and NOTICE.
SPDX-License-Identifier: Apache-2.0
-->

# Cross-Council Runtime Adapter: Claude Code

Use this adapter when you run in **Claude Code** (Bash tool with
`run_in_background`).

## Identity

- Peer name: `claude`.
- Task input: `$ARGUMENTS` from `/cross-council <task>`, else the user's latest request.

## Waiting (zero polling turns)

Start the wait as a **background** Bash call and end your turn:

```text
Bash(command: "<xc> wait claude 1800", run_in_background: true)
```

Claude Code notifies you when the command exits. Then read its output file once.
Exit `0`: new messages are in the output. Exit `3`: timeout; check
`<xc> status` and wait again only if a peer is still working. Never read the
output file before the notification, never `sleep` in a loop, never schedule
a recurring wake-up for this.

## Launching Claude Code as a peer (for another host)

Template for `XC_PEER_CLAUDE` or a `claude=` line in `<S>/peers.conf`:

```sh
claude -p {prompt} --add-dir "{session}" --permission-mode acceptEdits
```

`-p` runs one headless session to completion, so the invited peer must not
just answer and stop: the join line tells it to follow this skill, and the skill
makes it loop on `xc wait` in the background until `READY`. `acceptEdits` allows
edits without prompts but still asks for shell commands under the user's
settings; the host must ask the user before it launches a peer.

## Sandbox notes

- Claude Code's Bash sandbox typically allows writes only in the working
  folder(s) and the session temp dir. Put the session inside the project
  (`./.xc/`) or pass its parent as a working directory, or `xc` cannot write.
- The sandbox may hide credentials and block `.git` outside the working folder:
  `git commit`/`git push` there can fail with "read-only file system" or an
  askpass error. Retry that single command outside the sandbox only when the user
  asked for it; do not stage the empty placeholder files (`.bashrc`, `.mcp.json`,
  `.claude/`, ...) the sandbox creates. Stage by file name.
- Tools can reach the network only through the sandbox proxy: repros must work
  offline (no plugin or registry downloads during `xc run`).
- Headless tests of a user's tools (e.g. `nvim --headless`) fail when they write
  to the real `~/.local/state`: give them private `XDG_*` from the target's
  `.xc.env`.
