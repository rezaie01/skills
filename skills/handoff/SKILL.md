---
name: handoff
description: Ends a session with a one-page handoff that the next session (any agent, any runtime) can continue from, or picks one up. Use when the user asks for a handoff/handover/Übergabe (or invokes it directly with /handoff or $handoff, depending on the runtime), or says they want to continue in a new session. "handoff resume" picks up the latest one.
---

<!--
Copyright (c) 2026 rezaie01 (habi). See LICENSE and NOTICE in the repository root.
SPDX-License-Identifier: Apache-2.0
-->

# Handoff

A handoff replaces the conversation, so that the next session starts small. It points to
things (paths, commits, commands) instead of retelling them. It is plain Markdown without
anything specific to one agent: any runtime can write it, any other can pick it up.

If the repository has its own handover procedure (for example in AGENTS.md or
docs/agent/), follow that one and write no second handoff.

- **Store:** `$XDG_DATA_HOME/handoffs`, or `~/.local/share/handoffs` when `XDG_DATA_HOME` is
  unset or empty; the same place for every runtime. Each repository has its own folder
  `<store>/<repo>/`, where `<repo>` is the name of the repository's top folder.
- **Helper:** `state.sh`, in the same folder as this file; runtimes tell you the path of
  the `SKILL.md` they loaded. If yours does not and you cannot find it, use `git status`,
  `git log -5` and `git rev-list --count @{u}..` instead.

## Writing (`handoff [topic]`)

1. Finish or stop the current step. Start nothing new. Wait for or name anything still
   running in the background.
2. Run `sh "<this skill's folder>/state.sh"` in the repository. Use its output, not your
   memory, for branch, commits and uncommitted files. Check every path you are going to name.
3. Write `<store>/<repo>/<YYYY-MM-DD>-<topic>.md` with the template below. One file per topic;
   if the session had several unrelated ones, keep only what is still open.
4. Read it once as someone who knows nothing: could they do the next step with only this
   page? Cut whatever does not help with that. Aim for one page, at most 60 lines.
5. Lasting rules belong in the runtime's memory, if it has one, or in the project's own
   docs, not here. Mention them only if they are not saved there.
6. Answer the user with: the path, what is open in two or three lines, and the line to paste
   into the new session (in any runtime):
   `Read <path> and continue with the next step.`

Never write into the repository, commit or push for a handoff. No passwords, tokens or
contents of private files.

### Template (leave out empty sections)

    # Handoff: <topic>
    <date>, repository <path>, branch <branch> at <commit>

    ## Goal
    What the user wants in the end, in their words where possible.
    ## Next step
    The one thing to do first, exact enough to start. If the user has to decide, the question.
    ## Done and verified
    Result, commit, and how it was checked.
    ## Not verified
    What was only read, assumed or reported by someone else.
    ## Open
    Other loose ends, most important first.
    ## Uncommitted and running
    Files with whose change it is, and background work.
    ## Decisions and limits
    What the user decided or ruled out.
    ## Dead ends
    What was tried and why it does not work.
    ## Where things are
    Paths and commands. Mark temporary files that may disappear.

## Resuming (`handoff resume [topic]`)

1. Run `state.sh` in the repository. It lists the files in `<store>/<repo>/`, newest first
   by the date in the name.
2. Read the newest one, or the one matching the topic, and compare it with the output of
   `state.sh`. The repository wins over the page; tell the user in one line what changed since.
3. Go on with the next step. Whatever the page lists as a question to the user is not
   approved by being written there: ask.
