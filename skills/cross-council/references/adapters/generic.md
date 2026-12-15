<!--
Copyright (c) 2026 rezaie01 (habi) (https://github.com/rezaie01/skills)
SPDX-License-Identifier: Apache-2.0
Cross-Council — initiated from Council (also authored by rezaie01).
See LICENSE and NOTICE.
-->

# Cross-Council Runtime Adapter: Generic (Any Agent Runtime)

Use this adapter for any agent runtime not covered by a dedicated adapter (e.g.,
Gemini CLI, Cursor, Windsurf, OpenCode, Aider, or a custom MCP agent).

## Identity & Registration (Agent-Agnostic Contract)

The `xc` engine never hard-codes agent names. Any lowercase alphanumeric peer
name (`^[a-z][a-z0-9_-]*$`) works out of the box.

To make `xc invite <peer>` launch a custom agent CLI headlessly, add
`<peer>=<cmd>` to `<session>/peers.conf` or export `XC_PEER_<UPPER>` (where
`<UPPER>` is the peer name upper-cased with `-` replaced by `_`):

```sh
export XC_PEER_MYAGENT='myagent --non-interactive --dir "$XC_SESSION" {prompt}'
```

Runtime environment & placeholder provided by `xc invite`:
- `{prompt}` — replaced with the shell-quoted self-contained join prompt
- `$XC_SESSION` — exported in the peer process environment (absolute session path)
- Working directory — set to the project root (parent of `.xc/` when using default layout)

## Blocking Wait (Zero Polling Turns)

1. **Preferred (background shell with reactive wake):** Launch
   `"<xc>" wait <peer> 300` in the background and wait for completion notification.
2. **Synchronous shell fallback:** Run `"<xc>" wait <peer> 90` synchronously; exit
   `0` prints the peer's new messages, exit `3` means timeout (check `xc status`
   before waiting again).
3. **No shell tool / chat-only runtime:** Ask the user to relay `xc status` or
   paste the peer's latest message; never fabricate peer agreement.

## Manual Join Fallback (No `tmux` Needed)

Whenever headless launch is not configured or unavailable, the initiator prints
this one-line prompt for the user to paste into the second agent:

```text
Use the cross-council skill: join session <session_dir> as <peer>. Start with: <xc> join <session_dir> <peer>
```
