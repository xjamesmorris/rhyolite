# Platform plan of record

**Decision date:** September 30, 2026

**Constrained broker exception approved:** October 1, 2026

**Claude Code production harness approved:** October 7, 2026

**Offline snapshot-read broker mode approved:** October 20, 2026

**OpenAI Codex CLI production harness approved:** October 29, 2026

**Codex setup and approval questions moved to the launcher terminal:**
October 30, 2026

**Explicit, isolated local Git review approved:** November 18, 2026

## Decision

Rhyolite is a **Linux-only, Bash-first** product for this release, with
**Fedora Linux 44** as its development and release validation baseline.

- All validation so far has been on Fedora Linux 44.
- Runtime support is Linux-only. Other Fedora versions and Linux
  distributions may work; contributions and test reports from other Linux
  flavors are welcome, without implying validated support.
- Bash is the canonical launcher, helper, runner, and validation
  implementation.
- The bundled Python 3 standard-library research egress broker is the one
  approved constrained exception. Its separate offline snapshot-read MCP
  mode, using the same Python runtime with no network/auth authority, is how
  Codex workers read the snapshot and the sanitized research files. Bash
  remains authoritative for
  orchestration, planning, lifecycle, policy trust, cleanup, failure mapping,
  and artifact finalization.
- Validation is local only. Hosted continuous integration is not part of
  the current release gate.
- Non-Linux operating systems and alternate shells are not
  supported or validated.
- GitHub Copilot CLI, Claude Code, and OpenAI Codex CLI are the supported
  production review harnesses. Claude Code was approved after the evidence
  recorded in [CLAUDE-HARNESS-EVIDENCE.md](CLAUDE-HARNESS-EVIDENCE.md), and
  OpenAI Codex CLI 0.163.0 after the evidence recorded in
  [CODEX-HARNESS-EVIDENCE.md](CODEX-HARNESS-EVIDENCE.md). The fixed harness
  registry is limited to those three IDs. The Contract-v11 seam does not
  advertise or imply support for other CLIs.
- Public HTTPS sources retain anonymous, pinned transport. A separate
  `--repo-path` selection permits only committed content from an explicitly
  selected, self-contained local Git repository. The runner binds its path,
  filesystem identity, and HEAD commit to the plan, imports objects without
  sharing them with the source, and keeps the snapshot and isolated clone
  read-only before workers start. It never reads dirty worktree files or
  runs target code. Ordinary local whole-repository review uses scope 1
  without public research;
  before any model sees the local source, the operator must separately
  affirm that its path and committed content are non-sensitive and
  authorized for the selected model provider ID and host. A local source does not make
  provider-backed review offline. URL and local sources cannot be mixed.
- Proposed-change review binds one exact merge-free ancestor range with
  `--base-commit` and `--commit` and supplies the head snapshot plus
  runner-generated diff, range manifest, and changed-path base evidence.
  For one explicit local source, `--branch BRANCH [--base-ref REF]` may
  resolve those SHAs offline: the branch must be the current committed local
  branch; the base is its single merge base with one unambiguous local or
  remote-tracking ref, or with its configured local upstream when
  `--base-ref` is omitted. Automatic remote-tracking upstreams are rejected;
  select one explicitly. The plan approval-binds `ChangeReview.RefSelection` and execution
  rechecks every ref and resolved commit. Remote refs remain unsupported
  because remote plan-only resolution stays offline.
  Copilot and Claude support scopes 1 through 3 and one through six security
  scans; Codex remains scope 1 with one integrated pass. Every security phase
  is explicitly patchset-scoped. Scope 2 adds changed-subsystem claims,
  community, and prior-art research; scope 3 limits lineage and generated-code
  provenance to changed assets plus necessary affected context. A local scope
  2/3 run, as approved by the December 3, 2026 safety decision, uses an
  independent public subject URL, cookies off, a bounded path/subject brief,
  and separate terminal consent; its networked worker
  receives no local snapshot, patch, identity, or scan report. It may accept
  a shallow local source only when the complete approved range is already
  present; ordinary local whole-repository review still requires complete
  history.
- Codex is supported only through the launcher, and no interactive Codex
  session runs. The launcher's Bash controller asks the setup and approval
  questions itself in the terminal, generates the plan, runs the approved
  review, and handles status and stop, because a Codex session cannot run
  the runner without a shell, which no Rhyolite model session receives.
  Since the October 30, 2026 decision, no native Codex question session
  asks those questions: each needed a manual Ctrl-D to return to the
  launcher, showed Codex's generic interface, and cancelled a question left
  unanswered for two minutes. Rhyolite ships no Codex plugin manifest,
  skill, or marketplace. Codex supports one approved model, so independent
  security scans and report-writer handover are unavailable.

Contributions and test reports for other Linux flavors can help establish
compatibility evidence, but do not replace the Fedora Linux 44 release gate.
Expanding validated platform support requires a new explicit project
decision; compatibility must not be preserved speculatively.

## Immediate engineering policy

1. New features and fixes target Linux and Bash only, except for the approved
   local Python research broker. Do not add alternate shells, platforms,
   broker runtimes, or PowerShell parity.
2. Do not add alternate-platform implementations, branches, or parity
   assertions unless a later decision explicitly restores that scope.
3. `bash ./tests/validate-all.sh` on Fedora 44 is the authoritative
   full validation gate. It runs the focused harness contract validator
   before the legacy monolithic plugin validator.
4. No hosted workflow is required or shipped. Maintainers run release
   validation locally on Fedora Linux 44.
5. Public documentation describes the Linux/Bash workflow, identifies Fedora
   Linux 44 as the only platform validated so far, and welcomes contributions
   and test reports from other Fedora versions and Linux distributions.

## Contributor and harness guidance

- [../AGENTS.md](../AGENTS.md) is the canonical repository-wide contributor
  and LLM development contract. Tool-specific files point to it rather than
  maintaining divergent policy copies.
- [HARNESS-ARCHITECTURE.md](HARNESS-ARCHITECTURE.md) describes the implemented
  Contract-v11 seam.
- [ADDING-A-HARNESS.md](ADDING-A-HARNESS.md) is the required implementation
  playbook for Contract v11 and any future production adapter.
- The contract retains approval-bound harness execution identity and
  validated runtime selection. Remote sources keep plan schema 5 and
  state schema 6; explicit local sources use plan schema 6 and state
  schema 7 to bind `LocalIdentity`, nullable `RemoteUrl`, and
  `LocalDisclosure`; proposed-change review uses plan schema 7 and state
  schema 8 for either source kind with approval-bound `ChangeReview`.
  The validated provider summary has `Id`, `Host`,
  and `ForwardedEnvVarNames`.
- Contract v5 moves the dedicated scope 2/3 research worker behind four
  adapter functions and gates scope 2/3 on the adapter's `web_research`
  capability. The runner keeps broker lifecycle, validation, cleanup, and
  artifacts.
- Contract v6 adds `harness_normalize_worker_output`: the adapter translates
  its CLI's raw worker stdout into a readable narrative plus the exact final
  assistant reply for the review, research, and report-repair phases and
  fails closed on a substituted model or reasoning effort. Copilot children
  run with `--output-format json` because Copilot print-mode text is
  terminal-rendered Markdown, not the assistant reply. The research broker
  persists the accepted canonical dossier in its transient runtime root, so
  validated research survives a final reply that fails to reproduce it.
- Contract v7 adds `harness_detect_worker_violation`: while a worker runs,
  the runner polls the adapter every five seconds and the adapter scans only
  the output appended since a runner-owned cursor, so a recorded model,
  effort, or subagent outside the approved plan terminates the worker within
  seconds instead of after the session completes. No worker receives a
  subagent tool on any harness: Copilot CLI lets a `task` argument
  override every configured subagent model, so the Copilot review worker
  performs the dedicated security pass itself, like the Claude Code worker,
  and any recorded subagent fails the phase.
- Contract v8 adds `harness_worker_outcome` and
  `harness_worker_continuation_argv` plus the `worker_continuation`
  capability. When the adapter has verified continuation (Copilot and
  Claude Code), the
  approval-bound `WorkerRecoveryPolicy` lets the runner continue the review
  worker's own session after a transient model-service failure or a blocked
  automatic model fallback (at most 2 retries), and fetch missing, truncated,
  or invalid report sections in bounded pages through
  `RHYOLITE_REPORT_DELIVERY_V1` (at most 2 resubmission rounds and 20
  continuations). Every page passes the strict section contract and the
  assembled report passes unchanged strict finalization. Every failed
  repository gets a deterministic `failure-analysis.md` and
  `failure-analysis.json`.
- Contract v9 makes a provider refusal of the approved model its own
  `refused` worker outcome, detected live and after exit in any event order,
  with the approved prompt budget and largest prompt recorded. The
  approval-bound `RefusalPolicy` never retries a refusing model or accepts a
  model outside the plan: a declined security scan is skipped and excluded
  from the required scans, and a declined report writer or research worker
  hands over, in a fresh session, to the next approved model that the
  provider has not declined for the repository.
- Contract v10 adds the context compactions recorded in each worker session
  to the worker outcome (schema 3). Both worker agents repeat the security
  scan report contract in their own instructions, which compaction keeps;
  a scan session that ends without a valid report is asked once, in the same
  session, for only its report; three-scan plans require two scans by
  default; and `--reuse-scans` reuses the verified reports of completed scans
  from an earlier run of the same repository and commit.
- Contract v11 adds the explicit `harness_snapshot_transport` and
  `harness_configure_snapshot_transport` seam, keeping native Copilot/Claude
  readers and introducing approval-bound `SnapshotTransport` only for the
  fixed offline MCP protocol. [SNAPSHOT-TRANSPORT.md](SNAPSHOT-TRANSPORT.md)
  specifies exact tools/schemas, bounded grants, phase separation, and Bash
  lifecycle. The Codex adapter is the production user of that protocol.
- `WorkerRecoveryPolicy.RetryBackoff` binds increasing transient/rate-limit
  delays to approval: 30 seconds initially, doubling to at most 300 seconds
  within the approved session timeout and unchanged retry limits.
- Contract v4 added an isolated, fresh, zero-tool report-repair invocation.
  The plan's fixed `ReportRepairPolicy` allows one confidence-edit attempt
  within at most 300 seconds, capped by the session timeout, under the approved
  model settings. Research is never
  repeated, and strict validation plus deterministic preservation remain
  authoritative. The same policy discloses runner-owned, model-free
  `markdown-table-rows` normalization for eligible Markdown tables,
  `confidence-level-delimiters` normalization for assessment confidence
  values whose single level is directly followed by explanatory words, and
  `wrapped-field-labels` normalization for a missing required assessment
  field label wrapped across one line break at a space in its own section.
- The no-op harness is development-only under `tests/fixtures`. It is
  never registered by production code, packaged, exposed through launcher or
  runner choices, or described as supported runtime behavior.
- Any further production harness requires a separate explicit support
  decision, complete safety and capability evidence, Fedora validation,
  packaging and user-documentation updates, and a release. Contract
  generalization alone is not that decision. The Claude Code and Codex
  decisions followed that process.

## Refactor sequence

- [x] Remove alternate-platform launchers, helpers, runners, output
  modules, and tests from the packaged and development trees.
- [x] Remove alternate-platform hook entries and metadata.
- [x] Remove parity assertions from the Linux validator.
- [x] Remove hosted CI workflows.
- [x] Consolidate duplicated orchestration and output logic around the
  Bash implementation.
- [x] Drop non-Fedora compatibility constraints and document the
  supported Linux/Bash/GNU toolchain.
- [x] Add any remaining useful Linux-native installation coverage.
- [x] Re-run public-release export/preflight and update package contents
  after the removal.

## Non-goals

- Maintaining dormant alternate-platform behavior while Linux evolves.
- Keeping duplicate implementations synchronized for possible future
  use.
- Adding compatibility shims that increase the Linux maintenance
  burden.
- Claiming support for an unvalidated operating system or shell.
- Treating a development fixture or a safe harness ID as production support.

## Completion criteria

The platform refactor is complete when no supported documentation,
packaged runtime path, hosted workflow, or required validator depends
on an alternate implementation, and the Linux validator covers the
single Bash implementation end to end.
