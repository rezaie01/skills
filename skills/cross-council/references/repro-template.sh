#!/usr/bin/env bash
# Copyright (c) 2026 rezaie01 (habi) (https://github.com/rezaie01/skills)
# SPDX-License-Identifier: Apache-2.0
# Cross-Council — initiated from Council (also authored by rezaie01).
# See LICENSE and NOTICE.
#
# Repro template for `xc run`.
# Contract:
#   Inputs:  $TARGET (read-only target tree), $WORK (private temp dir, cleaned up after),
#            $XC_TIMEOUT_BIN (portable timeout binary — safe even if you restrict PATH)
#            If <target>.xc.env exists, `xc run` sources it before running this script.
#   Exits:   0 = behaves correctly (pass)
#            1 = defect reproduced / requirement failed (fail)
#            2+ = repro itself is broken (reported as BROKEN)
set -eu

# 1. Resolve required system binaries BEFORE any PATH manipulation (lesson R5).
#    If a test restricts PATH to simulate a missing binary, invoke tools via these vars.
# TARGET_BIN=$(command -v mytool) || { echo "missing mytool" >&2; exit 2; }

# 2. Prepare isolated scratch directories inside $WORK (never write into $TARGET or $HOME).
mkdir -p "$WORK/work" "$WORK/xdg/config" "$WORK/xdg/state" "$WORK/xdg/cache" "$WORK/tmp"
cp -r "$TARGET" "$WORK/work/target"
chmod -R u+w "$WORK/work/target"

export XDG_CONFIG_HOME="$WORK/xdg/config"
export XDG_STATE_HOME="$WORK/xdg/state"
export XDG_CACHE_HOME="$WORK/xdg/cache"
export TMPDIR="$WORK/tmp"

# 3. Run the check against $WORK/work/target.
#    - Return exit 1 with a concise stderr diagnostic when the defect is reproduced.
#    - Return exit 0 when the target behaves correctly.
#    - Return exit 2+ only if test setup itself failed.
#
# Example:
# if ! grep -q "expected_behavior" "$WORK/work/target/somefile"; then
#   echo "defect: expected_behavior missing" >&2
#   exit 1
# fi

exit 0
