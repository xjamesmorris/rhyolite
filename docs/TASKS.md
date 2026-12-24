# Rhyolite task tracker

This file tracks open Rhyolite engineering, verification, and release tasks
and their priorities. It records work state only:
[AGENTS.md](../AGENTS.md) remains the canonical development contract, and
[PLAN-OF-RECORD.md](PLAN-OF-RECORD.md) remains the platform plan. Users
still report bugs and request features through the routes in
[SUPPORT.md](../SUPPORT.md).

**Last updated:** 2026-12-24

## Priorities

| Priority | Meaning |
| --- | --- |
| P0 | Blocks confidence in the current release or a safety boundary. Do next. |
| P1 | A user-facing failure without a workaround, a missing release verification, or a public-repository gap. Schedule soon. |
| P2 | A reliability or usability improvement with a workaround, or a report that needs triage. |
| P3 | Deferred design work, a documented limitation, or a contributor convenience. |

Status values:

- **Open:** work has not started.
- **Needs triage:** confirm the problem statement before work starts.
- **Verify:** fixed; live verification is pending.
- **Deferred:** needs an explicit project decision before work starts.

## Summary

| ID | Priority | Status | Task |
| --- | --- | --- | --- |
| T30 | P1 | Verify | Observe proposed-change scope 2/3 and multi-scan review live |
| T31 | P1 | Verify | Observe the security completion gate live |
| T29 | P1 | Verify | Observe the new security scan lane features live |
| T26 | P2 | Needs triage | Check Claude Code's managed settings before a review |
| T28 | P2 | Open | Keep orchestrators from forging local-review consent |
| T20 | P3 | Open | Report security-relevant files that the security pass did not open |
| T27 | P3 | Open | Check `/etc/codex` when a direct-runner Codex plan is made |
| T32 | P3 | Open | Keep worker output from imitating the runner's failure lines |
| T11 | P3 | Deferred | Deferred review and platform features |

## Tasks

### T30 (P1, Verify): Observe proposed-change scope 2/3 and multi-scan review live

- **Problem:** Exact proposed-change scope 1 completed live against the KAP
  RFC v4 patchset, but native scope 2/3, independent scans, iterative lanes,
  and local `brief-only` research are verified only by mocked Copilot and
  Claude harnesses. Local `--branch BRANCH [--base-ref REF]` selection,
  immutable `RefSelection` approval, ref-movement rejection, and shallow
  merge-base checks are also mock-verified only. The privacy boundary, dual
  terminal consent, relaunch and refusal handover, changed-assets provenance
  scope, and patchset-scoped consolidation need live confirmation before
  release confidence is complete.
- **Next step:** with one explicitly approved non-sensitive local patchset and
  its independent public subject URL, complete a scope 3 review with two scans
  and two per-lane iterations under Copilot, then Claude. Use `--branch` and
  explicit `--base-ref` for at least one run. The current sanitized KAP source
  has only `refs/heads/kap/rfc-v4`, so either regenerate it with an approved
  base ref or use another approved source; do not guess a parent commit.
  Confirm the plan's `ChangeReview.RefSelection`,
  `LocalResearchDisclosure`, both terminal affirmations,
  `research-request.txt` contains only the bounded brief, every scan and
  ledger-recovery request restates the range, and the canonical report limits
  provenance to changed assets and affected lineage context. Record both run
  IDs and inspect refusal/relaunch artifacts if either provider declines a
  request.
- **Done when:** one Copilot and one Claude run complete, or their truthful
  failure artifacts establish a harness defect; neither research request
  contains a local path, source/patch bytes, refs, identities, commit bodies,
  or scan reports; and every defect found is fixed or separately tracked.
- **Source:** proposed-change scope expansion, Claude Fable 5.2 review, and
  Claude Opus 5.5 branch-ref review, 2026-12-03 through 2026-12-04.

### T31 (P1, Verify): Observe the security completion gate live

- **Problem:** The completion gate, the review worker's
  `RHYOLITE_SECURITY_PASS_STATUS_V1` block, and the one same-session request
  for it were verified with mocked harnesses before the live run below. Still
  unknown: how reliably each harness and model returns the block, and whether
  a worker that skipped part of its pass says so.
- **Progress:** run `20261224-103639-bc164bd9d8980d4c` (Copilot CLI
  1.0.130-6, scope 1, six scans, eight cross-lane iterations) repeated run
  `20261224-003129-cbe4ce616a626249` with `--reuse-scans` and another
  consolidation model. All seven briefings completed, every scan finished
  its eight iterations, and the review ended as `Completed`. Its first final
  reply held a valid block that reported every activity complete
  (`DedicatedPass.Request` `NotNeeded`). Nothing in the report contradicts
  the block, and the session record shows that the worker opened every file
  of the snapshot. Live count so far: one review, no `Recovered`, and no
  `Unconfirmed` result. The gate has not yet rejected a live review. That run
  used the block before its `REVIEW ID` field, which the runner now requires
  first, so the current block has no live run yet.
- **Next step:** repeat a multi-scan review on Copilot CLI to check the
  block with its `REVIEW ID` field, then run one scope-1 review with one scan
  on Copilot CLI, Claude Code, and Codex CLI, and one multi-scan review on
  Claude Code. For each, record `SecurityCompletion` from `state.json`,
  above all `DedicatedPass.Status` and `DedicatedPass.Request`, and compare
  the block with what the report says about its pass. When a live review is
  first rejected at stage `security completion`, for example after another
  prose-only briefing, check that its artifacts agree and that its scan work
  is preserved.
- **Done when:** each harness has a live run whose status block matches its
  report, `Recovered` and `Unconfirmed` results are counted, and any model
  that often omits the block or reports it wrongly is tracked.
- **Source:** run `20261224-003129-cbe4ce616a626249`, which ended as
  `Completed` with an incomplete security pass, 2026-12-24.

### T29 (P1, Verify): Observe the new security scan lane features live

- **Problem:** Numbered model pickers, the mechanical model override, up to
  six scan lanes with duplicate warnings and a concurrency limit, per-lane
  and cross-lane iterations, the failed-lane analysis, iterative scan
  reuse, lane coaching, and coaching learnings were verified with mocked
  harnesses only.
- **Progress:** run `20261127-195157-3e1deb442a4fc79d` (Copilot CLI
  1.0.118-2, three scans, three per-lane iterations) verified per-lane
  iterations, lane reviews, the coaching signals, `coaching-log.jsonl`,
  `coaching-outcomes.json`, the learnings store, and
  `rhyolite-summary --coaching-learnings`, and its one failed iteration got
  a correct `security-scans/lane-failure-analysis.md`. No coaching session
  ran, because no signal fired. The two defects that the run found are
  fixed; see
  [RUN-FAILURE-INCIDENT-2026-11-27.md](RUN-FAILURE-INCIDENT-2026-11-27.md).
  Run `20261224-103639-bc164bd9d8980d4c` (Copilot CLI 1.0.130-6, six scans,
  eight cross-lane iterations, `--scan-concurrency 3`) verified cross-lane
  iterations and their briefings, at most three scan or coaching sessions at
  once, reuse of an iterative run's first iterations, and lane coaching: a
  signal fired before 32 of the 42 later iterations, and each time a
  validated coaching note was written. It wrote `coaching-outcomes.json` and
  did not update the learnings store, because its plan did not remember
  preferences. The run took 3 hours 58 minutes: a scan iteration took 3 to
  30 minutes, a briefing under 4, and each round after the first 23 to 36.
  The largest iteration request grew from 32 KiB in the second iteration to
  117 KiB in the eighth. Its mechanical model was approved but not needed.
- **Next step:** with Claude Code, approve a review
  with `--security-scans 3 --scan-iterations 3`, once per iteration mode,
  and confirm each lane's iterations and lane reviews or briefings, any
  coaching note under `security-scans/scan-<x>/coaching-<n>/`,
  `coaching-log.jsonl`, `coaching-outcomes.json`, and
  `./rhyolite-summary --coaching-learnings --format text`. Force one lane
  failure, for example with an unavailable scan model and
  `--allow-unlisted-model`, and read
  `security-scans/lane-failure-analysis.md`. With Copilot CLI, still observe
  a plan whose scans share a model and effort, a report repair on
  `--mechanical-model`, and `--reuse-scans` with the folder of a per-lane
  run, which also reuses later iterations and lane reviews. Record
  significant coaching observations in
  [COACHING-EVIDENCE.md](COACHING-EVIDENCE.md).
- **Done when:** each feature has a recorded live run ID with Copilot CLI
  and Claude Code, or a recorded reason why it cannot be observed, and every
  defect found is tracked.
- **Source:** the scan lane, iteration, and coaching work of November 2026.

### T26 (P2, Needs triage): Check Claude Code's managed settings before a review

- **Problem:** Rhyolite refuses to start a Codex review while `/etc/codex`
  holds anything, because Codex applies that system configuration to every
  session and it can add hooks, MCP servers, or notify commands to a worker.
  The Claude Code adapter has no equivalent check. Claude Code applies
  administrator-managed settings above every other source: on Linux,
  `managed-settings.json`, `managed-settings.d/`, and `managed-mcp.json` in
  `/etc/claude-code/`, and settings that it fetches from the administrator
  console for an organization account. Rhyolite has not verified which of
  them reach a worker despite its isolated runtime home and restricted
  command line.
- **Next step:** with the installed Claude Code release, find which managed
  sources and keys still apply to a worker that the runner starts, then
  decide whether the adapter refuses to start while they exist, as Codex
  does, or shows that they cannot widen the worker's authority.
- **Done when:** a Claude Code review either refuses to start or is shown to
  stay isolated when managed settings exist, with a regression test, and
  the threat model covers the case.
- **Source:** Codex hostile-configuration isolation gate, 2026-10-29
  ([CODEX-HARNESS-EVIDENCE.md](CODEX-HARNESS-EVIDENCE.md)).

### T28 (P2, Open): Keep orchestrators from forging local-review consent

- **Problem:** The runner executes a local review only with the launcher's
  private record of the operator's `I AUTHORIZE` answer. The record is not
  a secret: `--plan-only` returns every input to its digest. An
  orchestrator that can already write a file or run any command as the
  user can therefore forge it. Copilot sessions get that ability when the
  user approves `bash` for the session, URL sessions started with `--yolo`
  have it, and so do Claude Code bypass, auto, and possibly acceptEdits
  modes. Such an orchestrator can also read local files directly, so the
  record cannot protect anything there.
- **Next step:** verify live which command label Copilot CLI approves for
  `bash '<runner>' ...` and whether that approval covers `bash -c`, and
  whether Claude Code's disallowed Edit and Write tools also block shell
  redirects. Then decide between harness deny rules with direct runner
  invocation and a launcher-owned Bash controller for local reviews, as
  Codex already uses.
- **Done when:** no orchestrator in a launcher session can create a
  matching record or start a local review without the operator's terminal
  answer, verified live with Copilot CLI and Claude Code, with regression
  tests and threat-model updates.
- **Source:** independent security review of the local-source change,
  2026-11-24.

### T20 (P3, Open): Report security-relevant files that the security pass did not open

- **Problem:** In the T18 comparison neither review opened every
  security-relevant file, and neither report listed the unopened files as a
  limitation, although the security pass requires both. The README now
  documents this limitation; per-report disclosure remains open.
- **Next step:** decide whether the runner can derive a trusted list of
  opened files from the worker session record and compare it with a
  deterministic list of security-relevant tracked files.
- **Done when:** a review discloses security-relevant files that its
  security pass did not open, or the project records why it cannot.
- **Source:** 2026-10-25 T18 comparison.

### T27 (P3, Open): Check `/etc/codex` when a direct-runner Codex plan is made

- **Problem:** The Codex adapter refuses content in `/etc/codex` when the
  runner prepares its run and again before each worker starts, and the
  launcher runs that check before its first question. The direct runner's
  `--plan-only` mode does not, so a direct-runner user can approve a Codex
  plan that execution then refuses before any worker starts.
- **Next step:** decide whether plan-only resolution, which must stay
  offline, runs the same local directory check for the `codex` harness.
- **Done when:** a direct-runner Codex plan fails while `/etc/codex` holds
  anything, or the project records why the execution-time check suffices.
- **Source:** Codex hostile-configuration isolation gate, 2026-10-29.

### T32 (P3, Open): Keep worker output from imitating the runner's failure lines

- **Problem:** `errors.txt` holds the runner's own failure lines and also what
  a worker process wrote to stderr, and the runner reads the failure stage of
  most failed reviews from it. A worker line that imitates a runner line can
  give a failed review the wrong stage and remediation; it can never turn a
  failure into `Completed`. A review that the completion gate rejected is not
  affected, because its stage comes from `SecurityCompletion.FailureStage`.
- **Next step:** write worker stderr to its own file, or mark each of its
  lines, before it reaches `errors.txt`, and keep the harness messages that
  the runner classifies, such as an unavailable model, recognizable.
- **Done when:** a mocked worker that prints every runner failure line to
  stderr changes no failure stage.
- **Source:** independent review of the completion gate, 2026-12-24.

### T11 (P3, Deferred): Deferred review and platform features

Each item needs an explicit project decision before work starts:

- A controlled triage verdict and machine-readable triage fields.
- A conference or CFP context input.
- Broker or provider changes, such as authenticated code search.
- Scope renames.
- Codex proposed-change scope 2/3, independent scans, and iterative lanes;
  this requires a separately approved extension of the offline snapshot
  transport and `brief-only` research isolation.
- Additional platform support and private repository support, as
  [DEVELOPERS.md](../DEVELOPERS.md) describes.

## Updating this file

Give a new task the next free ID, keep the summary table sorted by
priority, and record each task's source and its next step or done-when
condition. Remove a task in the change that completes it, and record
user-facing changes in [CHANGELOG.md](../CHANGELOG.md).
