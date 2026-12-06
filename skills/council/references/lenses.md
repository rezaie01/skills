# Council Lens Deck

Pick 3 orthogonal lenses that will produce genuinely different approaches for
the task, targeting what is most likely to go wrong. Avoid picking 3 variants
of the same angle so proposers do not anchor on the same blind spots.

| Lens | How it works |
| --- | --- |
| **Direct expert** | Solve it the way a top practitioner would on a good day, then check every requirement. |
| **Independent method** | Solve it by a different method than the obvious one (other algorithm, other derivation, other structure) so the results can cross-check each other. |
| **Adversary first** | List the ways an answer to this task usually fails, then build the answer that avoids each one. |
| **Minimal** | The smallest, simplest answer that meets every requirement. Cut everything else. |
| **Reader first** | Start from the person who will use it: what they must do with it and what would confuse them. |
| **Constraint first** | Let the tightest stated constraint drive the whole design. |
| **Builder/tester** | Build it, then actually run or check it (code, numbers, commands) and fix what fails. |

## Default Presets

- **Code / tech**: Builder/tester, Adversary first, Minimal
- **Math / logic**: Direct expert, Independent method, Builder/tester
- **Writing / creative**: Reader first, Constraint first, Direct expert
- **Decisions / design**: Adversary first, Minimal, Direct expert
- **UI / visual**: Reader first, Builder/tester, Minimal (set `ui_task: yes`)

## Optional Model Diversity

By default, all 3 proposers use the `"default"` tier (inheriting the active
session's model). For high-stakes or ambiguity-heavy tasks where single-model
blind spots are a risk, assign distinct abstract capability tiers across the 3
proposers (`"strong"`, `"default"`, `"fast"`), mapped by the active runtime
adapter and subject to quota availability. If the active runtime does not
support per-subagent model selection, keep all 3 on `"default"` and rely on
lens orthogonality.
