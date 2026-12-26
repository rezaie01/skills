<!--
Copyright (c) 2026 rezaie01 (habi) (https://github.com/rezaie01/skills)
SPDX-License-Identifier: Apache-2.0
See LICENSE and NOTICE in the repository root.
-->

# Architectural Review Aspects (A01–A20)

### Core Philosophy

`arch-review` targets **maximum quality with appropriate complexity — evaluated by purpose, scale, risk, and lifetime, never as a mandatory checklist.**

### Reading Rules (apply with every aspect)

1. **Findings, not scorecards.** Principles are lenses. Report only where a gap or strength changes an architectural verdict. "No finding" is a valid result.
2. **Tiers are neutral catalogue labels, not priorities.** `Baseline` marks properties commonly relevant once an aspect applies; `Advanced` marks higher-rigor properties usually justified only by higher scale, risk, longevity, or blast radius. Derive target priority per target from **consequence × likelihood × cost to reverse** — never carry tier labels into findings.
3. **Evidence states.** Classify every claim as `present` (observed; cite file, setting, output, or quoted text), `absent` (inspected where it would live and missing; name that place), `specified` (stated in a design, not yet built), or `unknown` (not inspected or not inspectable). Never turn `unknown` into `absent` or `present`. A declared config is not proof of running behavior.
4. **Bare concepts / designs.** Judge decisions, not missing files. Silence on a decision the purpose depends on is an open question; report it as `absent` from the design, never from a running system.
5. **Architectural level.** Every finding names a component, boundary/seam, state owner, trust boundary, data/control flow, or hard-to-reverse decision, plus a concrete consequence. Line-level code details count only as evidence of such a pattern.
6. **One root cause, one finding.** File under the aspect where the deciding change belongs; list other affected aspects as cross-references.
7. **`X`: Unclassified / Cross-Cutting Findings.** Any material architectural flaw that falls outside `A01`–`A20` — or emerges only from the interaction of multiple aspects with no single owner — is recorded under **`X`** using the same evidence and priority rules. Never drop a real flaw to keep the taxonomy tidy. Each `X` finding records: **Title & cross-cut** (what fails and which aspects interact), **Evidence** (state + cited location or `unknown` gap), and **Consequence × likelihood × reversibility** (why it changes the verdict).

---

## A01: Architecture

- **Diagnostic question**: Do the components, their boundaries, and the direction of dependency and control fit the purpose with no more moving parts than it needs?
- **Evidence cues**:
  - *Look at*: module/package layout, import and sourcing order, config override hierarchy (dotfiles/IaC), process/service topology, component diagrams and documented trade-offs (concepts).
  - *Absent vs. unknown*: `absent` = traced dependencies reveal no boundary separating policy from volatile mechanisms, or circular/cross-layer coupling; `unknown` = runtime wiring or topology not observable.
  - *Route elsewhere*: persistent-state ownership and schemas → A13; required extension seams → A18; organization inside a single component → A02.
- **Principles**:
  - `[Baseline]` **Boundaries Follow Reasons to Change**: Responsibilities that change together live together; a likely change stays inside one component.
  - `[Baseline]` **Directed, Narrow Dependencies**: Components collaborate through explicit contracts without cycles or reaching into internals.
  - `[Advanced]` **Cheap Reversal Where Reversal Is Likely**: Volatile vendors, stores, and transports sit behind localized adapters; stable ones need no speculative wrapper.
  - `[Advanced]` **Minimal Moving Parts**: Every extra process, service, or layer answers a demonstrated need rather than hypothetical scale.

## A02: Codebase Quality

- **Diagnostic question**: Where there is authored source or configuration, can a maintainer locate, change, and remove one behavior without editing unrelated places?
- **Evidence cues**:
  - *Look at*: where one feature or setting lives, duplicated rules, override chains, dead/orphan config, generated files mixed with authored ones, type/schema strictness. For a bare concept with no authored implementation, mark `Don't apply`.
  - *Absent vs. unknown*: `absent` = the same rule is maintained in multiple places with nothing keeping them equal, or dead paths cannot be removed cleanly; `unknown` = uninspected areas (sampled areas support claims about the sample only).
  - *Route elsewhere*: line-level style and naming nits → omit; failure handling → A12; component boundaries → A01.
- **Principles**:
  - `[Baseline]` **Locality of Behavior**: One behavior can be understood and changed from a small, discoverable set of places.
  - `[Baseline]` **One Definition per Rule**: Knowledge that must agree is defined once or enforced automatically.
  - `[Advanced]` **Invalid States Excluded by Construction**: Types, schemas, enums, or strict loading reject contradictory combinations structurally.
  - `[Advanced]` **Zero-Friction Deletability**: Removing an obsolete feature, host, or rule leaves no hidden hooks, orphan settings, or side effects.

## A03: UI

- **Diagnostic question**: Where the target presents a visual or textual surface to people, does that surface make state and primary actions unambiguous and consistent?
- **Evidence cues**:
  - *Look at*: screens, terminal/TUI output, status lines, dotfile themes, shared components or style tokens, wireframes/mockups (concepts).
  - *Absent vs. unknown*: `absent` = an inspected state (error, empty, loading, mode, disabled) lacks distinct presentation, or layouts clip/overflow; `unknown` = appearance inferred from source without rendering or screenshots.
  - *Route elsewhere*: task flow and recovery → A04; contrast, keyboard access, and assistive tech → A15.
- **Principles**:
  - `[Baseline]` **Visual Hierarchy & Visible State**: Primary actions are immediately scannable, and modes/conditions that change behavior look unmistakable.
  - `[Baseline]` **Layout Survives Real Content**: Supported viewports, splits, and extreme content (long strings, empty states) never clip or hide essential controls.
  - `[Advanced]` **Shared Presentation Source**: Repeated visual patterns derive from common components or tokens rather than per-view one-offs.

## A04: UX

- **Diagnostic question**: Where a person operates it to reach a goal, can they predict what an action will do, see what happened, and recover from mistakes?
- **Evidence cues**:
  - *Look at*: core user flows, CLI commands/keybindings, defaults, confirmation and undo paths, post-action messages, journey specs (concepts).
  - *Absent vs. unknown*: `absent` = a traced destructive or lossy action has no guard/undo, or errors give no next step; `unknown` = real user behavior without observation or walkthrough.
  - *Route elsewhere*: visual presentation → A03; contributor/agent build workflow → A05; programmatic interface contract → A14.
- **Principles**:
  - `[Baseline]` **Destructive Steps Are Recoverable**: Undo, soft delete, preview, or confirmation is proportional to what can be lost.
  - `[Baseline]` **Truthful Outcomes & Recovery**: Success, partial success, and failure are clearly distinguishable and explain what to do next in plain language.
  - `[Advanced]` **Short Frequent Paths**: Sensible defaults keep common tasks brief while advanced control remains reachable.
  - `[Advanced]` **Work Survives Interruption**: Drafts, progress, and context persist across reloads or drops where redoing them is costly.

## A05: Developer Experience

- **Diagnostic question**: Where someone will change it, is there a reproducible path from a clean environment to a verified change with timely feedback?
- **Evidence cues**:
  - *Look at*: bootstrap/install scripts, dependency pins, shared task runners, local/CI parity, machine-specific assumptions, reload and debug paths, onboarding plans (concepts).
  - *Absent vs. unknown*: `absent` = setup depends on undeclared state or divergent local vs. CI checks found by tracing; `unknown` = whether setup actually runs (if not executed) or iteration speed (if not measured).
  - *Route elsewhere*: written documentation → A16; test coverage → A10; release and rollback → A17.
- **Principles**:
  - `[Baseline]` **Declared, Reproducible Prerequisites**: Tools, versions, and environment assumptions are explicit and pinned so a clean setup works without tribal steps.
  - `[Baseline]` **Safe Place to Try**: Changes can be exercised locally without endangering live data or the only working configuration.
  - `[Advanced]` **Targeted, Fast Feedback**: One component or check can be run and diagnosed quickly without spinning up the entire system.

## A06: Security

- **Diagnostic question**: Where it crosses a trust boundary or holds secrets or privileges, what can an untrusted party or input cause, and what stops it?
- **Evidence cues**:
  - *Look at*: entry points, authn/authz gates, permissions/tokens, secret storage and history, network/firewall/SSH exposure (dotfiles/live setups), downloaded/executed content, agent instructions and tool grants, threat models (concepts). Never reproduce secret values.
  - *Absent vs. unknown*: `absent` = a traced path from untrusted input to a privileged effect lacks enforcement, or secrets sit in plaintext artifacts; `unknown` = external ACLs, live IAM, or upstream identity controls not inspectable.
  - *Route elsewhere*: lawful/minimal use of personal data → A19; accidental component failure → A12.
- **Principles**:
  - `[Baseline]` **Enforcement at the Boundary**: Authorization and input validation/encoding happen where the untrusted side cannot bypass them; untrusted data is never executed as instructions.
  - `[Baseline]` **Least Privilege & Contained Secrets**: Each identity or component holds only needed rights; secrets stay out of artifacts and logs and use vetted cryptography.
  - `[Advanced]` **Fail Closed in Layers**: Auth or policy failures deny rather than allow, and independent controls ensure one bypass does not expose critical assets.
  - `[Advanced]` **Controlled Supply Chain**: Fetched code, packages, and dependencies come from known origins with pinned, verified versions.

## A07: Performance

- **Diagnostic question**: Where delay or resource use affects someone, do the main paths meet that need at realistic sizes?
- **Evidence cues**:
  - *Look at*: startup and hot paths, N+1 or unbounded loops/scans, timeouts/pagination/queue caps, dotfile startup hooks, resource limits (live setups), stated targets and benchmarks (concepts).
  - *Absent vs. unknown*: `absent` = no bound or deferral exists on a traced path whose cost grows with input; `unknown` = actual speed without measurement (do not state a bottleneck as observed from reading alone).
  - *Route elsewhere*: capacity ceilings under growth → A09; stalled/hung dependencies → A12.
- **Principles**:
  - `[Baseline]` **Bounded Cost per Operation**: Work, memory, queues, and waiting on main paths have explicit limits matching realistic input sizes.
  - `[Baseline]` **Expensive Work Off the Critical Path**: Slow or repeated work is deferred, batched, cached, or indexed where a caller waits.
  - `[Advanced]` **Measured Budgets & Tail Latency**: Where speed matters, targets (including P99/startup) are measured from real profiles and guarded against regressions.

## A08: Reliability

- **Diagnostic question**: Where wrong, lost, or duplicated results matter, do operations stay correct under repetition, concurrency, and interruption?
- **Evidence cues**:
  - *Look at*: multi-step writes, transaction boundaries, locks, re-runnable installers/jobs, atomic symlink/config swaps (dotfiles), consistency invariants and SLOs (concepts).
  - *Absent vs. unknown*: `absent` = a traced interruption or repeated run leaves inconsistent state with nothing repairing it; `unknown` = race frequency or unexercised runtime concurrency.
  - *Route elsewhere*: dependency failure handling → A12; data ownership, schemas, and backup/restore → A13.
- **Principles**:
  - `[Baseline]` **Safe Re-Execution (Idempotency)**: Retrying or re-running an operation reaches the same intended state without duplicate side effects.
  - `[Baseline]` **No Half-Applied State**: Related changes commit atomically or can be detected, completed, or cleanly rolled back.
  - `[Advanced]` **Explicit Reliability Targets**: Acceptable failure or downtime is stated (e.g., SLOs/error budgets) and drives engineering trade-offs.

## A09: Scalability

- **Diagnostic question**: Where load, data, or users can grow, which design decision caps growth first, and is that cap within reach during the expected lifetime?
- **Evidence cues**:
  - *Look at*: expected volumes, single writers, in-memory/node-local state, global locks, partition keys, quotas, scaling/shedding rules (live setups and concepts). Without a plausible growth path, mark `Don't apply`.
  - *Absent vs. unknown*: `absent` = no intake limit exists where demand can exceed capacity, or irreplaceable local state blocks scaling; `unknown` = future demand with no stated expectation (state which assumption a finding depends on).
  - *Route elsewhere*: speed at current size → A07.
- **Principles**:
  - `[Baseline]` **Known First Limit**: The constraining resource or lock is identifiable and comfortably above expected demand.
  - `[Advanced]` **Growth Without Redesign**: Stateless compute, partitionable keys, and non-blocking access allow adding capacity when demand requires it.
  - `[Advanced]` **Deliberate Overload Behavior**: Excess work is refused, queued within bounds, or shed by priority, with tenant isolation preventing noisy neighbors.

## A10: Testing

- **Diagnostic question**: Where a regression would be costly, can the risky behaviors be verified repeatably before they reach use?
- **Evidence cues**:
  - *Look at*: test suites, CI triggers, dry-run/syntax/schema checks (dotfiles/IaC), smoke checks (live setups), what fakes replace, acceptance criteria (concepts). A missing test framework alone is not a finding.
  - *Absent vs. unknown*: `absent` = a named risky behavior has no automated or repeatable verification in inspected places; `unknown` = pass status of unrun checks or external CI not visible.
  - *Route elsewhere*: local setup friction → A05; live runtime signals → A11.
- **Principles**:
  - `[Baseline]` **Risk Is Covered**: Automated verification targets behaviors whose failure matters most rather than chasing line coverage.
  - `[Baseline]` **Trustworthy, Behavior-Focused Signal**: Checks stay deterministic (isolated from timing/order/live networks), assert public outcomes so safe refactors stay green, and actually fail when the behavior breaks.
  - `[Advanced]` **Real Seams Verified**: Integration/contract checks exercise real stores and wire formats, complemented by invariant/property/fuzz checks on tricky boundaries.

## A11: Observability

- **Diagnostic question**: Where it can fail out of sight, can someone learn that it failed and why from what it records or reports?
- **Evidence cues**:
  - *Look at*: structured logs, exit statuses, metrics, health/readiness probes, alerts, log routing/forwarding (live setups), planned telemetry schema (concepts).
  - *Absent vs. unknown*: `absent` = a traced failure path emits nothing retrievable, or readiness probes unconditionally report healthy; `unknown` = monitoring backends outside the inspected artifact.
  - *Route elsewhere*: containing failures → A12; interactive messages shown to users → A04.
- **Principles**:
  - `[Baseline]` **Failures Reach Someone**: Important failures surface automatically without waiting for users to notice damage.
  - `[Baseline]` **Diagnosable from Records**: Structured output identifies the operation, component, and cause without leaking secrets.
  - `[Advanced]` **Cross-Boundary Correlation**: Trace/request IDs follow one operation across processes or services to pinpoint slow or failing hops.
  - `[Advanced]` **Health Reflects Usefulness**: Probes verify genuine readiness to serve work, not merely that a process is alive.

## A12: Resilience

- **Diagnostic question**: Where a dependency or part can fail, is the failure contained, surfaced, and recoverable rather than spreading or passing silently?
- **Evidence cues**:
  - *Look at*: external calls/tools, missing-dependency paths, timeouts, retries/backoff, fallbacks, ignored errors, restart policies (dotfiles/live setups), dependency failure matrix (concepts).
  - *Absent vs. unknown*: `absent` = an inspected dependency call has no bound/failure path, swallows errors silently, or shares an unbounded pool across critical and optional work; `unknown` = fault behavior neither exercised nor documented.
  - *Route elsewhere*: correctness under retry/interruption → A08; detecting and diagnosing → A11.
- **Principles**:
  - `[Baseline]` **Explicit Failure Policy at Boundaries**: Every important dependency defines an outcome (stop, retry, degrade, or report); failures are never swallowed silently.
  - `[Baseline]` **Bounded Waiting & Retrying**: Explicit timeouts and bounded/jittered retries keep a struggling dependency from stalling or amplifying load.
  - `[Advanced]` **Limited Blast Radius**: Bulkheads, circuit breakers, or kill switches ensure an optional dependency failing leaves core functionality usable.
  - `[Advanced]` **Proven Recovery**: Automatic or manual recovery paths (e.g., dead-letter queues, failover, fault drills) are exercised before real incidents occur.

## A13: Data Management

- **Diagnostic question**: Where state outlives a run, does each item have one authoritative owner, enforced integrity, a safe way to change shape, and a way back after loss?
- **Evidence cues**:
  - *Look at*: databases, schemas/constraints (types, nullability, uniqueness, foreign keys), state files, caches, sync direction, migrations, backup/restore scripts and drill logs, retention/export paths (live setups/concepts).
  - *Absent vs. unknown*: `absent` = multiple writable owners for one entity, invariants enforced only in app code, or irreplaceable state lacking a restore path; `unknown` = external managed backups or live schemas outside view, or untested restores.
  - *Route elsewhere*: atomicity of operations → A08; personal-data minimization/rights → A19.
- **Principles**:
  - `[Baseline]` **One Canonical Owner**: Every authoritative item has one owner; copies and caches have a defined refresh direction.
  - `[Baseline]` **Storage-Enforced Integrity**: Types, nullability, uniqueness, and relational invariants are enforced at the storage layer rather than trusted to callers alone.
  - `[Baseline]` **Verified Recovery**: Irreplaceable state has automated backups with tested restore procedures — an untested backup is only a guess.
  - `[Advanced]` **Safe Evolution & Lifecycle**: Versioned, reversible/expand-contract migrations coexist across upgrades, while retention, archival, provenance, and open export prevent unbounded growth and lock-in.

## A14: API & Integration Design

- **Diagnostic question**: Where another program, agent, or team depends on an interface, is its contract explicit and able to change without silently breaking them?
- **Evidence cues**:
  - *Look at*: HTTP/RPC endpoints, CLI flags and exit codes, file/config schemas, events, agent tool/skill definitions, parsed outputs, version markers, error payloads (code, configs, concepts).
  - *Absent vs. unknown*: `absent` = consumers rely on undocumented behavior, inconsistent error semantics, or unversioned breaking changes; `unknown` = downstream consumer expectations outside view.
  - *Route elsewhere*: internal module boundaries → A01; plugin/extension lifecycle → A18.
- **Principles**:
  - `[Baseline]` **Explicit, Typed Contract**: Inputs, outputs, side effects, and structured errors are consistent and clear enough to use without reading internals.
  - `[Baseline]` **Controlled, Non-Breaking Change**: Breaking changes are detectable and managed via additive evolution, explicit versions, or deprecation windows.
  - `[Advanced]` **Safe Repeated Use**: Write endpoints define idempotency semantics and large list calls use stable cursor pagination.
  - `[Advanced]` **Single Machine-Readable Source**: Where multiple consumers exist, validation, docs, and clients derive from one authoritative schema.

## A15: Accessibility

- **Diagnostic question**: Where people use an interface, can those relying on keyboard, assistive technology, or adjusted display settings complete the core tasks?
- **Evidence cues**:
  - *Look at*: focus and keyboard routes, native semantics/labels, color usage, zoom/reflow, motion/high-contrast/font-scaling settings (code, dotfile themes, live checks, concepts). For a single-user setup, stated personal needs set the bar.
  - *Absent vs. unknown*: `absent` = an inspected core control has no keyboard path, accessible name, or non-color cue; `unknown` = real assistive-technology behavior or computed contrast not tested.
  - *Route elsewhere*: general visual consistency → A03; general task friction → A04.
- **Principles**:
  - `[Baseline]` **Alternative Access & Keyboard Parity**: Core tasks work via keyboard alone with visible focus and never rely on pointer, color, or sound alone.
  - `[Baseline]` **Semantic Labels & Readable Reflow**: Structure and state are exposed to assistive technology, and content stays legible and usable at 200%+ zoom.
  - `[Advanced]` **Verified by Default & Sensory Respect**: Shared components bake in access tested with real assistive technology and honor OS preferences (reduced motion, high contrast, font scaling).

## A16: Documentation & Knowledge

- **Diagnostic question**: Where anyone relies on memory or explanation to use or change it, is the needed knowledge written down, findable, and true?
- **Evidence cues**:
  - *Look at*: quickstart/README, public interface reference, ADRs/decision rationale comments, runbooks, agent instructions; compare claims against the actual artifact.
  - *Absent vs. unknown*: `absent` = surprising/hard-to-reverse decisions lack stated rationale, or documented steps contradict actual behavior (misleading text counts as a flaw); `unknown` = private or external knowledge bases outside scope.
  - *Route elsewhere*: broken setup workflow → A05; undefined interface contract → A14.
- **Principles**:
  - `[Baseline]` **True Where It Matters**: Getting-started steps and interface claims match current behavior; misleading documentation is a defect.
  - `[Baseline]` **Rationale for Costly Decisions**: Major constraints, trade-offs, and rejected options are recorded where a future maintainer would otherwise undo them.
  - `[Advanced]` **Drift-Resistant Knowledge**: Docs live beside the artifact and verify links or runnable examples automatically.

## A17: Deployment & Operations

- **Diagnostic question**: Where it is installed, deployed, or kept running, can a known state be reproduced, upgraded, and rolled back?
- **Evidence cues**:
  - *Look at*: CI/CD pipelines, declarative IaC/container definitions, install/apply scripts (dotfiles), live-vs-declared drift checks, rollback paths, ownership metadata, postmortem artifacts (concepts/live setups).
  - *Absent vs. unknown*: `absent` = an inspected update path lacks rollback, relies on undocumented manual edits, or has no named owner; `unknown` = live platform controls or production pipelines outside view.
  - *Route elsewhere*: contributor setup → A05; persistent data restore → A13; alerting/telemetry → A11.
- **Principles**:
  - `[Baseline]` **Reproducible Declarative State**: Installations and deployments derive from versioned definitions and repeatable pipelines rather than manual server rituals.
  - `[Baseline]` **Reversible Change & Ownership**: Upgrades can be rolled back safely, including their effect on state, and deployed components name an explicit owner with recovery steps.
  - `[Advanced]` **Drift Detection**: Differences between declared and running state are surfaced continuously via immutable artifacts or reconciliation.
  - `[Advanced]` **Staged Exposure**: Where blast radius warrants it, canary/feature-flag rollouts limit exposure and halt on regressions.

## A18: Extensibility

- **Diagnostic question**: Where variation or third-party additions are an actual requirement, can they be added at a defined seam without editing the core?
- **Evidence cues**:
  - *Look at*: configuration options, hooks, plugin/adapter registries, override/drop-in directories (dotfiles/live setups), forks/patches, how recent variations were added, planned extension boundaries (concepts).
  - *Absent vs. unknown*: `absent` = a required variation can only be added by patching or copying core internals; `unknown` = unstated future needs (these do not justify a finding).
  - *Route elsewhere*: general coupling/replaceability → A01; external contract stability → A14.
- **Principles**:
  - `[Baseline]` **Configure Instead of Fork**: Required variations attach through documented override points or narrow seams without editing core logic.
  - `[Baseline]` **No Speculative Seams**: Abstraction added without a present or committed variation is a complexity cost to report.
  - `[Advanced]` **Bounded, Composable Extensions**: Additions run under declared compatibility ranges, predictable composition order, and bounded permissions/failure isolation.

## A19: Privacy & Compliance

- **Diagnostic question**: Where personal or regulated data is handled, is each collection, flow, retention, and disclosure justified and controllable?
- **Evidence cues**:
  - *Look at*: collected fields, logs/telemetry, third-party transfers, sync/telemetry opt-out defaults (dotfiles), retention/deletion paths covering caches and downstream stores, stated legal obligations. Do not assert a legal violation without applicable law, contract, or consent terms.
  - *Absent vs. unknown*: `absent` = an inspected personal-data flow lacks a stated purpose, retention bound, or deletion path, or writes raw PII into logs; `unknown` = legal jurisdiction, third-party processors, or consent records held elsewhere.
  - *Route elsewhere*: unauthorized access/security controls → A06; general storage/retention mechanics → A13.
- **Principles**:
  - `[Baseline]` **Minimal & Purpose-Bound**: Only strictly needed personal data is collected, kept, and sent, with guardrails preventing silent reuse outside its stated purpose.
  - `[Baseline]` **Visible & Controllable**: Affected people understand what happens and can export or delete their data across primary stores and caches where applicable.
  - `[Advanced]` **Exposure Reduced by Design**: Local-first processing, encryption, segregation, or pseudonymization keeps sensitive identifiers out of logs, analytics, and non-production environments.

## A20: Product Fit

- **Diagnostic question**: Does what is built or proposed solve a real need at a complexity and upkeep its purpose justifies?
- **Evidence cues**:
  - *Look at*: stated goal and audience, actual usage, feature surface vs. goal, existing alternatives, upkeep burden (dotfiles/live setups), explicit non-goals and success criteria (concepts). An unstated purpose is a question to ask, not a flaw to assume.
  - *Absent vs. unknown*: `absent` = a stated goal has no supporting path, or major complexity serves no active purpose; `unknown` = demand, adoption, or satisfaction without data or user statements.
  - *Route elsewhere*: excess technical moving parts for a valid feature → A01; interaction friction → A04.
- **Principles**:
  - `[Baseline]` **Purpose Served End to End**: Solves a real recurring need cleanly within how its users actually work.
  - `[Baseline]` **Complexity Pays Rent**: Parts or features that do not serve the purpose — or duplicate an adequate existing solution — are candidates for removal.
  - `[Advanced]` **Outcome Feedback Loop**: Observed usage or stated criteria verify whether it succeeds and steer iteration.
