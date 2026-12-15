#!/usr/bin/env bash
# Self-tests for xc. Run: bash scripts/test-xc.sh   (exit 0 = all pass)
# Copyright (c) 2026 rezaie01 (habi). See LICENSE and NOTICE.
# SPDX-License-Identifier: Apache-2.0
set -u
XC=$(cd "$(dirname "$0")" && pwd -P)/xc
T=$(mktemp -d "${TMPDIR:-/tmp}/xc-test.XXXXXX"); trap 'rm -rf "$T"' EXIT
pass=0 fail=0
ok() { if eval "$2"; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "FAIL: $1" >&2; fi; }
cd "$T" || exit 2

S=$("$XC" init --title demo); export XC_SESSION=$S
ok "init creates session + current pointer" '[ -d "$S/board" ] && [ "$(cat .xc/current)" = "$S" ]'
ok "second init joins the open session (exit 4, same path)" 'out=$("$XC" init 2>/dev/null); [ $? -eq 4 ] && [ "$out" = "$S" ]'
ok "init --new forces a new session" 'n=$(sleep 1; "$XC" init --new) && [ "$n" != "$S" ] && echo "$S" > .xc/current'
ok "found via .xc/current without XC_SESSION" '(unset XC_SESSION; mkdir -p sub/deep && cd sub/deep && "$XC" status >/dev/null)'
ok "unknown command exits 2" '"$XC" bogus 2>/dev/null; [ $? -eq 2 ]'
ok "bad name refused" '! "$XC" say "Bad Name" hi 2>/dev/null'

# board: tagged tasks go to their owner first, untagged to anyone; atomic under a race
"$XC" add "[agy] docs" >/dev/null; "$XC" add "untagged" >/dev/null; "$XC" add "[claude] engine" >/dev/null
ok "take prefers own tag" '"$XC" take claude | grep -q "engine"'
ok "take falls back to untagged, never another owner's" '"$XC" take claude | grep -q untagged && ! "$XC" take claude >/dev/null'
ok "take by id" '"$XC" take claude 001 | grep -q docs'
ok "done moves task" '"$XC" done claude 001 && [ -e "$S/finished/001.claude" ]'
ok "done refuses foreign task" '! "$XC" done agy 002 2>/dev/null'
for i in $(seq 1 30); do "$XC" add "t$i" >/dev/null; done
( for i in $(seq 1 40); do "$XC" take a >/dev/null; done ) & ( for i in $(seq 1 40); do "$XC" take b >/dev/null; done ) & wait
ok "race: 30 tasks, no double claim" '[ "$(ls "$S/doing" | sed "s/\..*//" | sort | uniq -d | wc -l)" -eq 0 ] && [ "$(ls "$S/board" | wc -l)" -eq 0 ]'

# messages: wait wakes on the other side's write, ignores own, times out with 3
"$XC" read claude >/dev/null
( sleep 1; "$XC" say agy "hello claude" ) &
t0=$SECONDS; out=$("$XC" wait claude 20); wait
ok "wait wakes on peer message" 'echo "$out" | grep -q "hello claude" && [ $((SECONDS - t0)) -le 4 ]'
"$XC" say claude "mine" >/dev/null 2>&1
ok "wait ignores own messages and times out (3)" '"$XC" wait claude 1 >/dev/null; [ $? -eq 3 ]'
"$XC" say agy "crossing" >/dev/null
ok "say warns about unread (crossing)" '"$XC" say claude "reply" 2>&1 >/dev/null | grep -q crossing'
ok "read is empty after say marked seen" '[ -z "$("$XC" read claude)" ]'

# join: catch-up in one call
ok "join <session_dir> <who> works without XC_SESSION" '(unset XC_SESSION; cd / && "$XC" join "$S" bob | grep -q "== BRIEF")'
ok "join prints brief and log" '"$XC" join agy | grep -q "hello claude"'

# run: verdicts, bets, never-red, broken, PATH-stripping repro, parallel speed
mkdir -p base cand
echo bad > base/state; echo good > cand/state
cat > "$S/repros/state.sh" <<'R'
grep -q good "$TARGET/state"
R
cat > "$S/repros/broken.sh" <<'R'
exit 7
R
cat > "$S/repros/nopath.sh" <<'R'
# a repro that strips PATH must still be able to time out its child
PATH=/nonexistent "$XC_TIMEOUT_BIN" 5 /bin/sh -c 'exit 0'
R
for i in 1 2 3 4; do printf 'sleep 1\n' > "$S/repros/slow$i.sh"; done
"$XC" bet claude state base pass; "$XC" bet agy state cand pass
t0=$SECONDS; out=$("$XC" run -j 12 base=base cand=cand); rc=$?; took=$((SECONDS - t0))
ok "run exit 2 when a repro is broken" '[ $rc -eq 2 ]'
mv "$S/repros/broken.sh" "$T/broken.sh"
ok "run exit 0 when the last target is green although baseline is red" '"$XC" run base=base cand=cand >/dev/null; [ $? -eq 0 ]'
ok "run exit 1 when the last target is red" '"$XC" run cand=cand base=base >/dev/null; [ $? -eq 1 ]'
mv "$T/broken.sh" "$S/repros/broken.sh"
ok "matrix verdicts" 'echo "$out" | grep -E "^state +fail +pass" >/dev/null'
ok "wrong bet flagged, right bet silent" 'echo "$out" | grep "^state" | grep -q "claude bet pass" && ! echo "$out" | grep "^state" | grep -q "agy bet"'
ok "broken repro reported" 'echo "$out" | grep -q "BROKEN(7)"'
ok "never-red repro flagged" 'echo "$out" | grep "^slow1" | grep -q "never red"'
ok "PATH-stripped repro still has a timeout binary" 'echo "$out" | grep -E "^nopath +pass +pass" >/dev/null'
ok "parallel: 10 one-second cells under 5 s" '[ $took -lt 5 ]'
ok "repro timeout -> broken, not hang" 'printf "sleep 30\n" > "$S/repros/hang.sh"; out=$(XC_TIMEOUT=1 "$XC" run base=base); rm "$S/repros/hang.sh"; echo "$out" | grep "^hang" | grep -q "BROKEN(124)"'

# invite: print mode and headless launch through a fake peer command
ok "invite without command prints the join line" '"$XC" invite zed | grep -q "join session $S as zed"'
echo "fakepeer=echo PROMPT={prompt} > \"$T/launched\"" > "$S/peers.conf"
"$XC" invite fakepeer >/dev/null; sleep 1
ok "invite launches peer with quoted prompt" 'grep -q "join session $S as fakepeer" "$T/launched"'
ok "invite expands {session} {workdir} {peer}" 'XC_PEER_PH="echo {session}:{workdir}:{peer} > \"$T/ph\"" "$XC" invite ph >/dev/null; sleep 1; grep -qx "$S:$T:ph" "$T/ph"'
ok "invite via env overrides peers.conf" 'XC_PEER_ENVPEER="echo {prompt} > \"$T/env\"" "$XC" invite envpeer >/dev/null; sleep 1; grep -q "as envpeer" "$T/env"'

# agy's attacks (015): spaces in target paths, invite cwd, '&'/'|' in paths, two --new in one second
mkdir -p "sp ace/t&x|y"; echo good > "sp ace/t&x|y/state"
ok "run: target path with spaces and & |" '"$XC" run odd="sp ace/t&x|y" 2>&1 | grep -E "^state +pass" >/dev/null'
ok "invite runs the peer in the project dir, not .xc/" 'XC_PEER_CWD="pwd -P > \"$T/cwd\"" "$XC" invite cwd >/dev/null; sleep 1; [ "$(cat "$T/cwd")" = "$(cd "$T" && pwd -P)" ]'
mkdir -p "$T/a&b|c"; ( cd "$T/a&b|c" && S2=$("$XC" init) && XC_SESSION=$S2 XC_PEER_AMP="printf %s {prompt} > \"$T/amp\"" "$XC" invite amp >/dev/null ); sleep 1
ok "invite keeps & and | in paths literal" 'grep -q "a&b|c/.xc/" "$T/amp" && ! grep -q "{prompt}" "$T/amp"'
ok "two init --new in the same second get two sessions" 'a=$("$XC" init --new) && b=$("$XC" init --new) && [ "$a" != "$b" ] && [ -d "$b/board" ]; echo "$S" > .xc/current'

# ready: tracks joined peers
"$XC" join claude >/dev/null
ok "ready lists missing peers" '"$XC" ready claude | grep -q "waiting for: agy"'
"$XC" ready bob >/dev/null
ok "ready all" '"$XC" ready agy | grep -q "all joined peers are READY"'

echo "xc self-test: $pass passed, $fail failed"; [ $fail -eq 0 ]
