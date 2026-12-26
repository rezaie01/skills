<!--
Copyright (c) 2026 rezaie01 (habi) (https://github.com/rezaie01/skills)
SPDX-License-Identifier: Apache-2.0
See LICENSE and NOTICE in the repository root.
-->

# Repository Instructions

## Provider-Agnostic Mandate

Every skill in this repository **must be provider- and model-agnostic**.

- Keep `skills/<name>/SKILL.md` and general `skills/<name>/references/` files free of hardcoded runtime tool identifiers, host-specific slash commands, and host-specific YAML frontmatter keys.
- New skills use only portable frontmatter keys (`name` and `description`).
- Isolate any optional runtime-specific bindings exclusively under `skills/<name>/references/adapters/<runtime>.md`, paired with a `generic.md` fallback.
- Place maintainer test suites in `tests/` unless a test script is intentionally shipped as part of a skill's user-facing tooling.

## Pre-Push Check

Before committing or pushing any skill addition or modification:

1. Run `./scripts/check-provider-agnostic.sh` and resolve every violation.
2. Manually check for semantic lock-in that regexes cannot catch (hardcoded slash commands, model names, or provider-specific workflow assumptions outside `references/adapters/`).
3. If a proposed change or skill introduces provider lock-in, **raise the issue and do not push it**.
4. Run the relevant maintainer tests in `tests/` (for example `./tests/test-arch-review.sh`).
5. Before pushing, inspect commit metadata and messages with `git log --format='%an %ae %cn %ce%n%B' <upstream>..HEAD` to ensure zero private emails or unintended disclosures.
6. Keep commits strictly free of private paths, usernames, hostnames, emails, tokens, and session-only artifacts.
