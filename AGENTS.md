# Rhyolite development contract

This is the canonical repository-wide contributor and LLM development
contract. It applies to every file in this repository. More specific
instructions may add constraints for a subtree, but they must not weaken this
contract. `.github/copilot-instructions.md` and `CLAUDE.md` are bootstrap
pointers to this file, not independent policy sources.

## Build, validation, and tests

Rhyolite is an open-source software analysis platform. `repo-review` is its
initial and default module and is currently the only shipped module. This
release is a source-loaded plugin with production harness support for GitHub
Copilot CLI, Claude Code, and OpenAI Codex CLI. There is no compile or package
build step. From
the repository root:

```bash
# Load the development checkout and verify plugin discovery.
copilot --plugin-dir ./plugins/rhyolite plugin list
claude plugin validate ./plugins/rhyolite

# Full Fedora Linux 44 validation.
bash ./tests/validate-all.sh
```

`bash ./tests/validate-all.sh` is the mandatory full development and release
gate. The fail-fast aggregate runs the paged report delivery and collect-mode
validation regressions, the focused harness contract validator, the
confidence-edit protocol regressions, and the legacy monolithic plugin
validator, in that order. Use
`bash ./tests/validate-harness-contract.sh` for the focused harness seam or
`bash -n <file>` as the narrowest syntax check for one changed Bash file. For
broker or research-policy changes, run
`python3 tests/test-research-egress-broker.py` before the aggregate validator.
Documentation-only changes require at least `git diff --check`.

The full validator requires Node.js. The Bash review runner also requires
Python 3 and curl, and anonymous clone enforcement requires Git 2.41 or newer.
There is no separate lint command. The Linux validation gate covers the
harness adapter/runner contract, JSON metadata, prompt contracts, safety flags,
Bash syntax, mocked runner behavior, state and artifact output, and
UTF-8-without-BOM/LF-only text formatting.

Use the existing package managers and repository tools. Add dependencies only
when the task requires them; do not introduce a build system for this
source-loaded plugin.

## Development reasoning policy

- Use maximum available reasoning effort by default for every development
  task in this repository.
- This policy persists across sessions. Carry it into every development
  handoff or continuation note.
- Downgrade only mechanical or fully scoped work, and only to high reasoning
  effort.
- Keep analytical, security-sensitive, architectural, review, formatting,
  orchestration, and open-ended work at maximum effort. Never use none,
  minimal, low, or medium effort for repository development.
- Use a current frontier reasoning model and the largest supported context.
  Do not silently downgrade.

## Platform plan of record

`docs/PLAN-OF-RECORD.md` is authoritative. Fedora Linux 44 is the sole
development and release validation baseline. Other Fedora versions and Linux
distributions may work, but all validation so far has been on Fedora Linux 44.
Contributions and test reports from other Linux flavors are welcome; they do
not by themselves establish validated support or replace the Fedora 44 gate.
Rhyolite runtime support is Linux-only,
Bash-first, and validated locally; hosted CI is not part of the release gate.
Windows, PowerShell, macOS, alternate shells, and
Bash/PowerShell parity are out of scope unless a later explicit project
decision restores them.

The bundled Python 3 standard-library research egress broker is the one
approved constrained exception to the Bash-first rule. The October 20, 2026
decision also permits its separate, network-disabled snapshot-read MCP mode,
through which Codex workers read the snapshot and the sanitized research
files. Bash remains
authoritative for orchestration, planning, lifecycle, policy-path trust,
cleanup, failure mapping, and artifact finalization. Do not add another broker
runtime. Do not update, restore, or preserve unsupported PowerShell or
alternate-platform behavior unless the user explicitly restores that scope.
Incidental compatibility in an existing script does not make another platform
supported and must not drive new work.

## Architecture map

- `.github/plugin/marketplace.json` is the marketplace registry and points to
  `plugins/rhyolite/`. `plugins/rhyolite/plugin.json` registers agents, prompt
  commands, a skill, the `/repo-review` shorthand extension, and root-level
  `hooks.json`.
- `.claude-plugin/marketplace.json` is the Claude Code marketplace registry
  for the same `plugins/rhyolite/` root.
  `plugins/rhyolite/.claude-plugin/plugin.json` registers the Claude Code
  agents under `claude/agents/`, commands under `claude/commands/`, and
  display-only hooks in `claude/hooks.json`. Skills, scripts, libraries, the
  launcher, and branding are shared by every harness.
- Codex has no Rhyolite plugin manifest, skill, or marketplace: the launcher
  is the only Codex entrypoint, and no interactive Codex session runs.
  `scripts/run-codex-guided-review.sh` asks the setup and approval questions
  itself in the launcher's terminal with numbered Bash prompts, generates the
  effective plan, and prints it with a short summary. It discards input typed
  before the plan appeared and asks for approval with no default answer, so
  only an explicit answer starts a review; end of input, `stop`, or `cancel`
  at any question leaves without one. The launcher and the controller refuse
  to run without a terminal on standard input and standard error, so piped
  or redirected input never approves a plan. It then runs the approved review
  itself in a live review view: the runner's output goes to private session
  files, progress milestones appear as timestamped lines without the
  runner's copy of the approved plan or its heartbeats, and a status line
  at the bottom shows the stage, elapsed time, and typed command while the
  terminal is in character mode. It restores the terminal when the review
  ends. Ctrl-Z stops the launcher, controller, and runner, whose shell
  restores its own terminal mode, and `fg` resumes character mode and
  redraws; a running Codex worker, which `timeout` keeps in its own process
  group, goes on, and its time limit keeps counting. A `TERM=dumb` terminal
  gets plain lines. It handles
  exact `/rhyolite:status`, `stop`, `cancel`, and Ctrl-C, and a review that
  reported its own outcome gets no second launcher error block. Codex runs
  only as the runner's isolated workers.
- The local `sessionStart` hook is display-only: it emits either the ordinary
  version/start line or the exactly-once launcher plaque. The
  `userPromptSubmitted` hook is also display-only and recognizes exact manual
  review-start commands only, either literally or in Copilot CLI's fixed
  skill-invocation sentence at the start of the prompt. Claude Code's
  `SessionStart` and `UserPromptSubmit` hooks follow the same rules and emit
  only a display `systemMessage`.
- `plugins/rhyolite/branding/banner.txt` and
  `plugins/rhyolite/branding/welcome-metadata.json` centralize replaceable
  onboarding branding and public home/docs/support/issues/pulls URLs.
  `plugins/rhyolite/scripts/show-welcome-panel.sh` renders the supported
  direct/manual full welcome panel, load status, and command-triggered plaque.
  It uses published links only when metadata resolves and otherwise fails
  closed to local documentation.
- `plugins/rhyolite/bin/rhyolite` is the supported reliable entrypoint. It
  resolves the packaged plugin root, selects a clean non-Git `-C` directory,
  turns every repository URL on its command line, whether in comma- or
  whitespace-separated `--repo` values or in the initial review request,
  into one trusted `Source=` line, syntactically canonicalizes those public
  sources without stripping a terminal `.git` endpoint, selects spellings
  that differ only by that endpoint once. A separate `--repo-path` option
  selects one canonical local Git source; before any agent sees its path,
  the launcher asks in its terminal for explicit disclosure affirmation
  for the plan's exact HEAD and provider. It rejects unknown options before
  any state or harness start and `github.com` URLs that name only an account
  before the harness starts, collects model/reasoning/context settings,
  preselects `rhyolite:repo-review`, passes `--mode interactive`, and
  submits a trusted `-i` setup block without enabling allow-all mode. It
  never passes Copilot's `--fleet`: native fleet mode is retired,
  `--fleet-mode native` is rejected, and `--fleet-mode standard` is accepted
  with no effect. A request that holds only repository URLs
  is not forwarded as request text, and the orchestrators select every
  `Source=` line without asking about sources again. Because Copilot's
  interactive session silently runs on its default model when the selected
  model is unavailable, the Copilot launch first sends one fixed
  non-interactive request from an isolated runtime home inside the launch's
  private session directory, verifies through the
  adapter's normalizer that exactly the selected model and effort answered,
  and on a rejected model or effort asks for another model, the next highest
  effort (never below `high`, with no default answer), or quit; without a
  terminal it stops with a `launcher model availability` error.
  It also resolves multi-model security scans: `--security-scans
  1-6|default`, up to five `--scan-model MODEL[:EFFORT]|default` values for
  scans B through F, and `--consolidation-model MODEL[:EFFORT]|default`. Its
  pickers offer the remembered choice first and otherwise suggest models
  from another vendor or family; `default` selects without a prompt, prefers
  a model not already selected or requested for a later scan, and repeats
  the least-used suggested model only once none is left, and
  `--model default` and `--reasoning-effort default` do the same for the
  review runtime. Scans may share a model: scans that share a model and
  effort, and so the context tier, get a warning, never a failure. With
  Copilot, every distinct additional scan or consolidation model and effort
  gets the same pre-launch model check. `--scan-concurrency 1-6|default`
  limits how many scans run at once (default three); it is not remembered
  and reaches the setup block as `ScanConcurrency=`. `--scan-iterations
  1-8|default` runs each of two to six scans as a lane of that many
  iterations; it is not remembered and reaches the setup block as
  `ScanIterations=`. `--iteration-mode
  per-lane|cross-lane|default` accepts `cross-lane` only with
  `--scan-iterations 2` through `8`, is not remembered, and reaches the
  setup block as `IterationMode=cross-lane`. `--mechanical-model
  MODEL[:EFFORT]|default` names the approval-bound model for mechanical
  worker phases, currently the report-repair confidence edit; guided setup
  never asks for it, preferences do not remember it, a Copilot model that was
  not already checked gets the same pre-launch check, and the launcher passes
  it as `MechanicalModel=`. `--cheerleader-model
  MODEL[:EFFORT]|default|none` names the approval-bound lane coaching model
  of iterative scans, or turns coaching off; it requires `--scan-iterations
  2` through `8`, guided setup never asks for it, preferences do not
  remember it, a Copilot model that was not already checked gets the same
  pre-launch check, and the launcher passes it as `CheerleaderModel=`.
  `--min-successful-scans
  1-6|default`, `--base-commit <full-sha>`, `--commit <full-sha>`,
  `--branch <name>`, `--base-ref <ref>`, and
  `--reuse-scans <run output folder>` add `MinimumSuccessfulScans=`,
  `BaseCommit=`, `Commit=`, `Branch=`, `BaseRef=`, and `ReuseScans=` to the
  setup block; `--base-commit`, `--commit`, `--branch`, `--base-ref`, and
  `--reuse-scans` require exactly one
  repository, `--reuse-scans` requires multiple scans and resolves the
  folder to a canonical absolute path that is not a symbolic link, and the
  runner verifies the earlier run itself. `--auto-defaults` accepts the
  default for every launcher choice not given on the command line and adds
  `AutoDefaults=true` to the setup block, which makes the orchestrators skip
  every setup question, using home output and scope 1, while still requiring
  explicit approval of the effective plan. Without a terminal, scans are
  resolved only when a scan option or `--auto-defaults` is given; otherwise
  guided setup asks.
  `--scope 1|2|3|default`, `--research-subject-url URL`, and
  `--provenance-lookback-months N|default` let the launcher resolve local
  proposed-change research before the model session starts. Copilot and
  Claude local proposed-change reviews support scopes 1 through 3 and one
  through six security scans. For scope 2 or 3, the launcher displays a
  runner-generated bounded public-research brief, clears typed-ahead input,
  and requires the separate exact phrase `I AUTHORIZE PUBLIC RESEARCH`.
  It keeps a second digest-only consent record, bound to the path, filesystem
  identity, base/head, provider, scope, public subject URL, policy digest,
  web-search provider, cookie mode, and brief digest, until launcher exit.
  With `--harness claude` it starts Claude Code with `--plugin-dir`,
  `--agent rhyolite:repo-review`, `--strict-mcp-config`, a permission rule
  that allows only the bundled runner, and the trusted setup block appended
  to the system prompt. With `--harness codex` it first checks offline,
  before any question, that `/etc/codex` holds nothing, that Codex CLI
  0.163.0 is installed, and that the provider settings and key are usable;
  keeps the single integrated security pass, rejecting every scan option and
  `--yolo`; prints the launcher plaque itself, because no harness hook runs
  before the terminal questions; and hands the trusted selections to
  `scripts/run-codex-guided-review.sh`.
- `plugins/rhyolite/bin/rhyolite-summary` is the standalone, read-only saved
  output inventory utility. It performs a bounded top-level scan, uses JSON as
  its canonical in-memory representation, renders JSON/Markdown/text/inert
  HTML, and keeps every report/state path relative to the one absolute selected
  Rhyolite output root. Human-readable renderers bracket the review table with
  horizontal separators and omit confidence; canonical JSON retains it. The
  interactive directory picker treats bare Enter as the first displayed
  candidate. `--coaching-learnings` instead reports the user-only lane
  coaching learnings store as JSON, Markdown, or text on stdout, validating
  it with the schema block that the runner uses verbatim.
- The launcher exports narrow trusted immediate-start and harness markers so
  the display-only `sessionStart` helper replaces the ordinary load line with
  the launcher plaque and the prompt hook suppresses launcher/internal
  continuations. The current implementation retains Bash 3.2/BSD utility
  compatibility, symlinked paths, and paths containing spaces, but that
  incidental compatibility does not make macOS or BSD a supported platform.
  It creates user-only launcher state and does not persist the initial review
  request or source in launch context.
- The trusted runner saves approved harness/model/reasoning/context
  preferences per canonical repository under user-only launcher state, and
  the approved security scan count, scan models, and any consolidation model
  other than the review model in a schema-1
  `<preference>.security-scans.json` companion file.
  `/rhyolite:start` remains the
  in-session compatibility path.
- `plugins/rhyolite/lib/harness/common.sh` owns safe harness selection,
  launcher-context validation, the fixed adapter registry, complete required
  function checks, guarded calls, and sanitized failures.
  `plugins/rhyolite/lib/harness/copilot.sh`,
  `plugins/rhyolite/lib/harness/claude.sh`, and
  `plugins/rhyolite/lib/harness/codex.sh` are the production adapters.
  Production runtime support covers GitHub Copilot CLI, Claude Code, and
  OpenAI Codex CLI 0.163.0. The Codex adapter requires exactly that CLI
  release, an explicit Responses provider in the user's Codex `config.toml`
  keyed by an environment variable, and an empty or absent `/etc/codex`, and
  its workers read snapshots only through the offline snapshot MCP
  transport.
- `docs/HARNESS-ARCHITECTURE.md` describes the implemented Contract-v11 seam.
  `docs/ADDING-A-HARNESS.md` is the canonical implementation playbook. The
  no-op adapter and worker under `tests/fixtures/harnesses/` are
  development-only contract fixtures; they must never be entered in the
  production registry, packaged, exposed through the launcher, or documented
  as runtime support.
- `plugins/rhyolite/agents/repo-review.agent.md` is the user-facing command
  orchestrator for the initial/default module. It reserves its embedded
  prompt-native panel for exact
  `help`, follows that panel with a live `CURRENT SETUP STATUS` block,
  consumes trusted launcher source/model/reasoning/context selections
  or asks through
  guided setup, then asks for output and scope through numbered `ask_user`
  pickers. It surfaces exact `help`, `status`, and `explain scopes` setup
  intents and delegates every review to the bundled runner. Successful
  completion reads the trusted report, prints `RHYOLITE EXECUTIVE SUMMARY`,
  shows only the run output folder path, and ends without a post-run
  question or repository-change offer.
- `plugins/rhyolite/claude/agents/repo-review.md` is the Claude Code
  orchestrator with the same setup, plan, approval, and completion contract.
  It asks through `AskUserQuestion`, with at most four choices per question,
  and runs the runner as one background Bash task that exact `stop` or
  `cancel` ends through the runner's `--request-stop`, with `TaskStop` as
  the fallback.
- Finite choice lists rely on Copilot CLI's automatic final custom-answer
  option and Claude Code's automatic free-text answer. Do not add an explicit
  `Other` choice. The launcher's and the Codex controller's numbered terminal
  prompts have no automatic answer, so they list an explicit entry choice,
  such as `Enter another absolute path`. The full model catalog behind
  `List available model IDs` is always numbered so that a bare number selects
  a model: the launcher and Copilot CLI show it as a numbered picker, and
  Claude Code, whose picker holds at most four choices, prints it as the one
  permitted numbered list and treats a free-text answer that is only a number
  N as the Nth listed ID.
- `repo-review-worker.agent.md` is the non-user-invocable, write-disabled main
  child. It analyzes one isolated snapshot and consumes only a validated,
  sanitized research dossier/summary when research is enabled.
- `repo-research-worker.agent.md` is the separate non-user-invocable,
  write/shell/agent-disabled child. It runs first for scope 2/3 and receives
  only snapshot reads/searches plus the exact local broker tools.
  `claude/agents/repo-review-worker.md` and
  `claude/agents/repo-research-worker.md` are the Claude Code equivalents.
- `.github/agents/rhyolite-ui-validator.agent.md` is repository-only
  development tooling for finite picker drafts.
  `.github/agents/rhyolite-tui-runtime-validator.agent.md` covers
  terminal/runtime rendering, no-color behavior, handoff, and screenshot
  regressions through `tests/validate-tui-runtime.mjs`. Neither development
  agent is packaged or invoked by installed Rhyolite sessions.
- `plugins/rhyolite/commands/` (Copilot CLI) and
  `plugins/rhyolite/claude/commands/` (Claude Code) provide `/rhyolite:start`,
  `/rhyolite:repo-review`, `/rhyolite:status`, `/rhyolite:version`, and
  `/rhyolite:help`.
- `plugins/rhyolite/extensions/repo-review/extension.mjs` registers the
  experimental unnamespaced `/repo-review` command. Explicit invocation queues
  an internal resume command, selects `rhyolite:repo-review`, and submits the
  first setup turn after foreground-agent handoff. On load it emits one
  display-only availability line when Rhyolite is not already selected. It
  registers no hooks, tools, shell access, writes, or network use.
- Startup notices use the concise ANSI-gradient plaque. Explicit no-color
  signals win; uncertain terminal capability defaults to color. Copilot CLI
  1.0.106 and later strip color from hook messages, so Copilot sessions
  show the plaque uncolored; the hook output keeps the gradient. The plaque
  contains only the large RHYOLITE logo, a smaller right-aligned
  `v<version> Beta` line immediately below it using the final gradient stop,
  solid full/half-block contours, and three concise functional onboarding
  sentences. Do not add themed labels or faux telemetry.
- Long reviews emit `RHYOLITE PROGRESS` milestones and heartbeats. Completion
  includes a brief executive summary, the single run output folder path, and
  a terminal review-only end state. Failure blocks may still name the
  affected repository's state, errors, and timeline files. Do not add
  post-run retrieval/opening pickers or offers to fix, edit, implement,
  create pull requests, or commit changes.
  For current progress, use exact `/rhyolite:status`; bare `status` remains
  only the in-agent setup intent/fallback.
- `plugins/rhyolite/skills/readonly-repository-review/SKILL.md` defines the
  review and safety contract. `review-prompt.txt` is rendered by the Bash
  runner; `research-prompt.txt` defines the dedicated dossier contract. Their
  placeholders are strict interfaces shared by templates, the runner,
  workers, and Linux validation.
- Every report requires exact `CLAIMS AND REPUTATION INTEGRITY ASSESSMENT`
  and `COMMUNITY HEALTH ASSESSMENT` sections; scope 1 derives them only from
  the snapshot and wrapper Git metadata. Scopes 2/3 add
  `PRIOR ART AND ORIGINALITY ASSESSMENT`, and scope 3 adds
  `CODE AND ARCHITECTURE PROVENANCE ASSESSMENT` before
  `GENERATED-CODE PROVENANCE ASSESSMENT`; out-of-scope headings fail
  validation. Claims coverage spans capability, maturity, security, and
  roadmap overclaims; conference, CFP, proposal, and paper-submission
  indicators; media, endorsement, award, and affiliation claims; adoption
  and engagement authenticity; reputation-building patterns; and
  supply-chain precursor indicators, which are risk indicators, never
  findings of intent. The scope 2/3 dossier adds required
  `COMMUNITY HEALTH EVIDENCE`, `CLAIM VERIFICATION EVIDENCE`, and
  `PRIOR ART AND LINEAGE EVIDENCE` sections after
  `RESEARCH SOURCE LANDSCAPE`. Keep every hard-coded report and dossier
  section list in the prompts, runner, `review-output.sh`, and tests in the
  same order.
- `plugins/rhyolite/skills/research-source-assessment/SKILL.md` is private to
  the model. For scopes 2/3 it maps fresh subject-specific community,
  research, and commercial sources, deepens provenance coverage for scope 3,
  and requires persisted source-landscape, inaccessible-resource, and
  retrieval-priority report sections.
- `plugins/rhyolite/skills/security-lane-cheerleader/SKILL.md` is the
  private, non-user-invocable lane coaching guide. The runner appends its
  body, without front matter, verbatim to every lane coaching request, so
  every harness's coach reads the same trusted guide. Its technique
  vocabulary and coaching signals are strict interfaces shared with the
  runner's `SECURITY_COACHING_TECHNIQUES` and `SECURITY_COACHING_TRIGGERS`
  and Linux validation.
- `research-policy.json` is the versioned default broker policy.
  `research-event-integers.json` is the shared broker/runner inventory for
  every exact integer leaf in every event type, including nested and optional
  fields. Accepted validation events cap claim counts at 100; rejected events
  may retain the bounded pre-enforcement observed count.
  `scripts/research-egress-broker.py` is the approved Python standard-library
  exception. It implements deterministic local stdio MCP, the immutable
  public-HTTPS/DNS/TLS/no-auth/no-proxy floor, direct fetch, anonymous GitHub,
  fixed anonymous `duckduckgo-html-v1` search with explicit `none`, cookie
  isolation, TLS/HTTP evidence, and private unsupported-body storage.
  `scripts/launch-research-egress-broker.sh` starts it under a minimal
  `env -i` environment.
  `scripts/stdio-broker-supervisor.sh` is the trusted Bash lifecycle shim used
  only when a harness terminates its own MCP process group before the broker
  can finish a clean exit record. It preserves stdio, monitors the trusted
  runner PID plus kernel start time, and exits with the broker.
- `run-parallel-reviews.sh` is the supported trusted boundary. For remote
  sources it validates public HTTPS URLs, rejects implicit local paths
  before `.git` inspection, preserves the canonical URL as plan, approval,
  and source identity, and performs fail-closed anonymous smart-Git preflight
  through pinned public DNS with credentials, helpers, proxies, and automatic
  curl/Git redirects disabled. During execution only, it may follow at most
  three explicit same-origin HTTP 301 discovery hops before anonymously
  cloning and pinning the exact commit. Explicit local `--repo-path` uses
  a separate, offline source-identity recheck and isolated bare import
  without hardlinks or alternates. Ordinary local whole-repository review
  remains scope 1 only. Local proposed-change review may run scopes 2/3 and
  multiple scans with Copilot or Claude after its separate public-research
  disclosure; no local review may reuse scans.
  Both paths create a read-only `.git`-free snapshot, supply bounded Git
  metadata, and create isolated
  harness homes, and invokes workers with write/shell/custom
  instructions/built-in MCPs disabled.
- The runner's default and guided `OpenHtmlPolicy` is `never`. Normal
  completion prints only the run output folder path and exits without
  prompting or opening a browser, including under allow-all. Only explicit
  advanced direct-runner `--open-html` may open the HTML index;
  `--no-open-html` remains a compatibility spelling.
  `harness_allow_all_detected` remains a contract compatibility function and
  must not control report opening.
- Scope 1 creates no research process, config, log, cookie jar, or research
  artifact. Scope 2/3 launches dedicated research through an ephemeral local
  MCP config, validates at least one successful public response, the dossier,
  permissions, and cleanup, then passes only the read-only sanitized
  dossier/summary to the main worker. No child receives `web_fetch` or
  `--allow-all-urls`. For a local proposed change, the network-enabled
  research worker runs in an empty read-only root without snapshot read/search
  tools and receives only the approval-bound public subject URL and a bounded
  brief of base/head, scope, changed paths, and sanitized range commit
  subjects. It never receives the local path, snapshot, patch, base files,
  refs, identities, commit bodies, or security scan reports; the offline main
  worker performs the private/public correlation.
- The offline snapshot-read transport is specified in
  `docs/SNAPSHOT-TRANSPORT.md`. Contract v11 requires
  `harness_snapshot_transport` and `harness_configure_snapshot_transport`.
  Native Copilot/Claude readers remain unchanged. Only an adapter that
  explicitly selects the fixed offline MCP transport, currently Codex, gets
  runner-created
  grants for its exact read-only snapshot and, after validated research,
  the complete sanitized dossier/summary file pair. Its policy, exact tool
  schemas, limits, and grants are approval-bound `SnapshotTransport` data.
  Repair gets neither snapshot MCP nor research MCP. Bash owns grant trust,
  process identity, lifecycle, timeout, cleanup, and truthful failure state.
  Scope 1 remains research-free; snapshot MCP is a separate offline purpose.
  Its grants do not cover security scan reports, so a plan that combines it
  with more than one security scan fails before planning and keeps the
  integrated security pass.
- `WorkerRecoveryPolicy.RetryBackoff` discloses transient/rate-limit retry
  delays: 30 seconds initially, doubling to at most 300 seconds, bounded by
  the approved session timeout and existing retry limits. Retry keeps the
  approved model, reasoning effort, context, tools, and same review session.
- User-facing launcher, extension, agent, and runner boundaries render
  `RHYOLITE ERROR` with safe stage/source/status/exit/artifact detail,
  consequence, remediation, support, and contribution guidance. Runner
  terminal summaries distinguish preflight, clone, commit, snapshot, worker,
  timeout, interruption, incomplete-report, and cleanup failures.
- Exact `stop` and `cancel` are highest-priority orchestrator controls. They
  first run the bundled runner with `--request-stop <run output folder>`,
  which signals only the runner recorded in that folder, after verifying its
  process ID, kernel start time, owner, and command line, and returns after
  that runner finalizes. Only when that fails do they terminate the active
  execution shell and same-review tasks. They never enter the review prompt.
  The Bash runner propagates INT/TERM/HUP through tracked repository,
  timeout, review-worker, and broker processes, then finalizes truthful
  `Interrupted` artifacts. On the first signal each repository records its
  `Interrupted` state before cleanup, and the runner writes a provisional
  run-level record when repositories are slow to stop, so a later hard kill
  still leaves truthful state. That state names the resolved commit, which
  `--reuse-scans` needs, and a report that already passed the report
  contract survives only as `review-interrupted.txt`. Once a stopped worker
  has exited, its output survives only sanitized: in its timeline, with a
  transcript that its harness wrote while stopping made inert, and with no
  raw intermediate file left. Every worker starts under util-linux
  `setpriv --pdeathsig TERM` when available, so a hard kill of the runner
  stops the worker's `timeout` process group instead of orphaning it.
  Every runner runtime home and offline snapshot broker runtime under
  `TMPDIR` and every launcher `model-check-<n>` home is held under a
  util-linux `flock` lock that its
  children inherit. Each execution start of the runner, and each launcher
  start, removes only the current user's exact-name homes whose lock is free
  and whose whole tree is unchanged for 60 minutes, so a hard kill does not
  leave an authentication bridge indefinitely.
- Plan/autopilot mode is unsupported during guided setup and review
  execution. A mode-related UI notice never changes the approval-bound worker
  model. Return to interactive mode before continuing.
- Analytical command and worker agents, direct runners, formatting, and
  orchestration use a current frontier reasoning model at maximum available
  effort and context and must not automatically downgrade. As of October 7,
  2026, examples include GPT-5.6 Sol, Claude Opus 5.5, and Claude Fable 5.1.
  High is the hard minimum.
- Substantive findings, source/activity assessments, provenance observations,
  remediation priorities, and overall conclusions carry High/Medium/Low
  confidence with an evidence basis. Completeness, clarity, and correctness
  take priority over speed.
- Review mode is separate approval-bound plan data from review scope.
  Whole-repository mode keeps the existing exact-commit snapshot contract.
  Proposed-change mode is selected only by exact `--base-commit` and
  `--commit` SHA-1 values for one repository, or for one explicit local source
  by `--branch BRANCH [--base-ref REF]`. Ref mode accepts only the current
  local branch under the inert ASCII grammar
  `^[A-Za-z0-9][A-Za-z0-9._/-]{0,199}$`, resolves the base from one unambiguous local or
  remote-tracking ref or a configured local upstream, rejects automatic
  remote-tracking upstreams, uses their single merge
  base, performs no fetch, and approval-binds `ChangeReview.RefSelection`.
  Remote ref mode is unsupported because remote planning remains offline.
  Both modes verify a merge-free ancestor range and give the worker the read-only head snapshot plus runner-generated
  diff, changed-path base-file, and range-manifest evidence. Copilot and
  Claude support scopes 1 through 3 and one through six scans in this mode;
  Codex remains scope 1 with one integrated scan. Scope 2 researches claims,
  community evidence, and prior art relevant to the changed subsystem.
  Scope 3 additionally limits lineage, license/attribution, chronology, and
  generated-code provenance to every changed asset plus only the unchanged
  context needed to establish affected lineage. Findings cover defects
  introduced or exposed by the patchset and unchanged files only where an
  affected interface, call path, trust boundary, test, documentation, build,
  migration, deployment, or rollback surface requires them.
- The dedicated security pass is scope-invariant within each review mode.
  Every scope, including
  scope 1, runs the same complete pass inside the review worker under the
  same approved model, reasoning effort, context tier, and default session
  timeout (240 minutes); scopes 2 and 3 only add research, corroboration,
  prior-art, and provenance work. The review prompt, shared skill, and both
  worker agents carry the same scope-invariance paragraph. In
  proposed-change mode the complete pass covers every changed
  security-relevant file and every unchanged file needed to trace an affected
  trust boundary, privilege transition, externally reachable entry point, or
  untrusted-input path; it does not become an unrelated whole-repository
  inventory. Never make
  security coverage, depth, instructions, or time depend on scope, and never
  describe a scope as using a different or cheaper model. The same defect
  checklist (untrusted arithmetic and bounds, privilege checks including
  update paths that bypass install-time checks, time-of-check to
  time-of-use gaps, privileged error paths, and malformed input) ends that
  paragraph and the security scan prompt.
- Multi-model security scans are approval-bound plan data as
  `SecurityScans`. With two to six scans, labelled A through F, the runner
  starts them right after the read-only snapshot and before any research,
  at most `MaxConcurrentScans` at a time (approved `--scan-concurrency`,
  default three; a waiting scan starts when a running scan finishes, and an
  interrupt records a scan that never started as `Interrupted`), each
  in its own session and runtime home with the identical
  `RHYOLITE_SECURITY_SCAN_V1` request rendered from
  `security-scan-prompt.txt` and the review worker's read-only tools: scan A
  on the approved review model and scans B through F on other approved
  models, preferably from another vendor or family. Scans that share a
  model and effort are allowed; the plan lists them as `Duplicates`, and
  the launcher, runner, and orchestrators warn that their findings are less
  independent.
  A scan is relaunched at most once (`ScanRelaunchLimit`) with a fresh
  session after a transient model-service failure or a blocked automatic
  fallback, classified from the adapter's worker outcome in the same order
  as same-session recovery; a scan whose model the provider declines is
  recorded as `Refused`, never relaunched, and excluded from the required
  scans. A scan whose session ends normally on the approved model without a
  valid report is asked once, in the same session, under the adapter's
  continuation argv and live enforcement, for only its report
  (approval-bound `ScanReportRecovery`), with the runner's exact diagnostic
  and the full report contract; its state records `ReportRequest` and the
  session's `Compactions`. Because context compaction replaces the request
  with a summary, both worker agents repeat the scan report contract,
  between `RHYOLITE_SECURITY_SCAN_REPORT_CONTRACT_V1` and its end marker,
  byte-for-byte as `security-scan-prompt.txt` defines it. Every other scan
  failure is final, and live and
  post-exit approved-model enforcement apply to every scan. The runner validates each
  `REPOSITORY SECURITY SCAN REVIEW REPORT`, relabels its findings as `A-1`,
  `B-2`, and so on, enforces `MinimumSuccessfulScans` (default: every scan
  of one or two, two of three or four, three of five or six),
  less any declined scans, before consolidation, which therefore runs even
  when every scan was declined, and keeps the relabelled reports outside the session
  root until any research phase has finished, so the network-enabled
  research worker never sees scan findings; only then does it copy them
  read-only under the session root. The review worker then runs on the
  approved consolidation model
  with the `consolidation-prompt.txt` addendum
  (`RHYOLITE_SECURITY_CONSOLIDATION_V1`), performs its own complete security
  pass and review, verifies every scan finding, and returns a
  `RHYOLITE_SECURITY_CONSOLIDATION_LEDGER_V1` ledger before the report that
  classifies every scan finding ID exactly once. Scan models stay anonymous
  to the consolidator. When the ledger is missing or invalid, the runner
  asks the same session once for only the ledger (a counted continuation);
  a report whose ledger still fails is kept only as
  `security-scans/consolidation-report-unverified.txt` and the repository
  fails. Scan failures reach the repository errors only as paraphrases, so
  failure analysis never attributes them to the consolidation model.
  Artifacts live under `<repository>/security-scans/`. One scan, the
  direct-runner default, keeps the integrated security pass.
  `--reuse-scans <run output folder>` reuses the validated reports of
  completed scans from an earlier run of the same one repository when the
  harness, context tier, scan protocol, scan model, and effort match. It
  pins the earlier commit; the earlier run folder and each reused report's
  SHA-256 digest are approval-bound `SecurityScans` data; and the scan phase
  copies each reused report and verifies its digest and the scan contract
  again instead of running that scan. With iterations, a reused scan's lane
  imports that report as its first iteration; with per-lane iterations, it
  also imports the contiguous later iterations and lane review packets of
  the same lane of an earlier per-lane run whose lane reviews ran on the
  approved consolidation model and effort and whose approved lane coaching
  (`Iterations.Coaching`: off, or on with the same protocols, signals, and
  cheerleader model and effort) matches. Their digests are approval-bound
  as `Reuse.LaterIterations` and `Reuse.LaneReviews`, each is validated
  again (packets against the lane's finding IDs) before use, a mismatch
  fails that iteration or lane review without a worker, and the lane
  resumes at its first missing step. Cross-lane runs reuse first iterations
  only. Every folder and file on the way must be owned by the current user,
  must not be a symbolic link, and must not be writable by others.
- Iterative security scans are approval-bound as `SecurityScans.Iterations`.
  With `--scan-iterations 2` through `8` and two to six scans, each scan
  is a lane of up to that many iterations, each a fresh session and
  runtime home on the lane's approved model, effort, and context. The first
  iteration keeps the identical `RHYOLITE_SECURITY_SCAN_V1` request; a later
  iteration's request adds the `security-iteration-prompt.txt` addendum
  (`RHYOLITE_SECURITY_SCAN_ITERATION_V1`) with only its own lane's earlier
  validated reports and packet, as request text outside the session root.
  After each iteration but the last, a lane review on the approved
  consolidation model, with the scan's read-only tools, receives
  `RHYOLITE_SECURITY_LANE_REVIEW_V1` from `security-lane-review-prompt.txt`
  plus only that lane's relabelled reports, and returns one
  `RHYOLITE_SECURITY_ITERATION_PACKET_V1` packet that the runner validates
  (exact sections in order, a lane state, at most 16000 characters, and only
  the lane's own finding IDs) and sanitizes. Finding IDs carry the
  iteration, such as `B2-4`, and the consolidation ledger classifies every
  ID of every iteration. A lane stops early when its review reports it
  exhausted and its latest iteration added no finding; a failed lane review
  or later iteration stops the lane, whose completed iterations remain
  evidence. `MinimumSuccessfulScans`, by default half of the lanes, rounded
  up, counts lanes whose first iteration completed before consolidation and
  lanes that finished at the completion gate. With
  `--iteration-mode cross-lane` (`Iterations.Mode`), the lanes run in
  rounds instead: after each round but the last, one briefing on the
  consolidation model receives `RHYOLITE_SECURITY_BRIEFING_V1` from
  `security-briefing-prompt.txt` plus every lane's relabelled reports so
  far and returns one `RHYOLITE_SECURITY_BRIEFING_PACKET_V1` packet (exact
  sections in order, a scans state, at most 24000 characters, and only
  finding IDs that some lane reported), which every lane's next iteration
  receives identically through `security-cross-lane-iteration-prompt.txt`
  with only its own earlier reports. A failed briefing stops every lane's
  iterations, so the review cannot complete, every lane stops early when a
  briefing reports the scans
  exhausted and the round added no finding, the consolidation request's
  scan status says that agreement after a shared briefing is not
  independent corroboration, and briefings live under
  `security-scans/briefing-<n>/`. A model that the provider declines in any
  scan, iteration, lane review, or briefing is recorded in
  `security-scans/declined-models.txt`, and no later session of that
  repository sends it a request. A stop request records the running
  iteration, lane review, or briefing as `Interrupted` without changing a
  completed one; every scan-phase session's stop handler marks the phase as
  stopping before it exits, because the runner signals a process tree
  child-first, so no waiting scan, iteration, or briefing starts after a
  stop request. Iterative scans are unavailable on the offline snapshot
  transport.
- The completion gate is approval-bound as `SecurityScans.Completion`. The
  runner ends a repository as `Completed` only when the worker that wrote the
  report completed its own dedicated security pass and, with two to six
  scans, the ledger is valid and at least the required scans finished. A
  scan finishes when it runs every approved iteration, or stops early as
  exhausted with no finding in its latest iteration, and only when every
  lane review or briefing between its iterations is recorded as completed;
  `security-scans.json` records it as `ScanCompletion`, derived from the
  state records rather than the stop reason alone. Only a scan declined
  before any completed iteration is excluded from the required scans, and a
  scan whose completed report never became consolidation evidence is
  unfinished. A stop request that ends running scans records `NotReached`,
  not a verdict. The worker states its pass in one
  `RHYOLITE_SECURITY_PASS_STATUS_V1` block before the report. Its first
  field repeats the review ID, a random value that the runner creates for
  each review request after any research, so nothing else that the worker
  reads can contain it and a quoted block is never the worker's status. Its
  contract, between `RHYOLITE_SECURITY_PASS_STATUS_CONTRACT_V1` and its end
  marker, is byte-for-byte the same in `review-prompt.txt`, the shared
  skill, and both worker agents. The runner reads the block only from the
  exact final reply of the successful session, never from the report, a
  report page, the timeline, or the transcript; asks the same session once
  for only that block (a counted continuation), unless unfinished scans
  already decided the outcome; and treats a pass without a valid block as
  incomplete. Neither this request nor the ledger request continues a
  session whose last turn did not verifiably complete.
  `limited` coverage and a pass without findings are complete. Never let a
  met quorum, a valid ledger, or a valid report hide a known gap, and never
  infer completeness from report text. A rejected repository is
  `ReviewFailed` with exit code 1 at stage `security completion` and failure
  class `security-incomplete`, unless the runner itself also recorded a failed
  harness cleanup, a provider refusal, or approved-plan enforcement for it.
  `SecurityCompletion.FailureStage` in the runner's own state names the stage
  of a rejected review, never `errors.txt`, which also holds worker output.
  The report survives only as `review-security-incomplete.txt`, every scan
  artifact is preserved, and the additive `SecurityCompletion` object gives
  the same reasons in repository state, manifest, run state, handoffs, and
  the HTML index. The
  worker's own words stay in `DedicatedPass.Basis` and indented code, never in
  `errors.txt`, progress lines, or the index. A refusal of the status request
  hands the report over like any other report-writer refusal; a pass that the
  worker itself reports incomplete does not.
- The failed-lane analysis is approval-bound as
  `SecurityScans.LaneFailureAnalysis` (null with one scan). After the scan
  phase, when a scan, iteration, lane review, or cross-lane briefing
  failed, the runner writes `security-scans/lane-failure-analysis.md`: the
  failed subjects and record-based next steps, then one advisory
  root-cause analysis, a session on the consolidation model with the
  read-only snapshot tools and enforcement of a lane review, whose request
  from `security-lane-failure-prompt.txt`
  (`RHYOLITE_SECURITY_LANE_FAILURE_ANALYSIS_V1`) carries only the failed
  sessions' bounded, sanitized records. The runner validates its
  `RHYOLITE_SECURITY_LANE_FAILURE_REPORT_V1` report (sections in order, a
  root cause with High, Medium, or Low confidence for every failed subject
  and no other, at most 20000 characters) and renders the file as inert
  Markdown. The analysis never changes the outcome, follows the scan
  relaunch, refusal, and declined-model rules, runs for at most 600 seconds
  capped by the session timeout, skips declined and interrupted sessions,
  and is recorded in `security-scans.json` as `LaneFailureAnalysis`.
- Lane coaching is approval-bound as `SecurityScans.Iterations.Coaching`.
  With iterations it is on by default, on the review model;
  `--cheerleader-model` names another model, and `none` turns the sessions
  off (`Enabled: false`) while the runner still evaluates and records every
  lane's coaching signals. Before each later iteration of a lane, the runner
  measures `no-new-findings`, `only-refinements`, `lane-slowing`,
  `lane-exhausted`, `report-request`, and `context-compaction` from its own
  state records and
  the latest lane review packet or shared briefing; when one fires, one
  advisory session on the cheerleader model, with the read-only snapshot
  tools and enforcement of a lane review, receives
  `RHYOLITE_SECURITY_COACHING_V1` from `security-coaching-prompt.txt`, the
  coaching guide, the runner's signals, and only that lane's validated
  reports and latest packet or briefing. The runner validates its
  `RHYOLITE_SECURITY_COACHING_NOTE_V1` note (sections in order, one to four
  techniques from the guide's vocabulary, a low, medium, or high pessimism,
  at most 6000 characters and 600 for the encouragement, only finding IDs of
  that evidence, and no quota, threat, reward, insult, invented stake,
  weakened evidence standard, or model, effort, or subagent request unless
  directly negated), sanitizes it, and appends it after the line `Coaching
  note for this iteration:` to only that lane's next iteration request. A
  failed or rejected coaching session never stops a lane, and no note
  reaches another lane or the consolidation review. Coaching follows the
  scan relaunch, refusal, and declined-model rules, so a declined coaching
  request removes the cheerleader model, by default the review model, from
  the rest of the repository's review. A coaching session runs for at most
  600 seconds, capped by the session timeout. Each lane records every
  boundary in `coaching-log.jsonl` with only fixed tokens, counts, and
  approved model IDs, and `security-scans.json` adds `Lane.Coaching` and
  `Coaching`. Both iteration prompts carry the standing psychological-safety
  paragraph and ask the lane to say under LIMITATIONS where it got stuck.
  After a validated consolidation ledger and a complete dedicated security
  pass, every iterative run writes
  `security-scans/coaching-outcomes.json`, judging each boundary's next
  iteration by the ledger (productive when at least one of its findings was
  confirmed, merged, or refined; rejections counted separately). When the
  approved plan remembers preferences (`Coaching.Learnings.Record`), the
  runner adds those outcomes under a `flock` lock to the user-only store
  `<launcher state>/coaching/learnings.json` (folder 0700, file 0600, no
  symbolic links), as counts per harness, coached model, effort, context
  tier, and iteration mode, split by coaching outcome, technique, pessimism,
  and cheerleader; it never changes an invalid store and never sends the
  store to a model. The runner and `rhyolite-summary` share the store's
  schema as one verbatim block between the `BEGIN RHYOLITE COACHING
  LEARNINGS SCHEMA V1` and `END` comment markers. Labels need at least 10
  boundaries on each side and a two-sided Fisher exact test whose
  Holm-Bonferroni adjusted p-value, across the coaching test and the
  technique tests of the group, is below 0.05.
- Scope 3 keeps direct model/effort/harness attribution direct-evidence-only.
  Heuristic model candidates are separate non-attribution about repository
  assets, never people. Prefer family-level identification, cite
  path/commit/public evidence, preserve counterevidence and alternatives, and
  use only Not applicable/Low/Medium confidence, never High.
- `review-output.sh` extracts and sanitizes the canonical report and research
  dossier, then produces review-plan artifacts, plain-text, inert Markdown,
  escaped HTML, state, and handoff artifacts. Per-repository artifacts,
  research/network warnings, and transport state roll up into a run manifest,
  state, handoff, and HTML index.
- Report finalization allows one fresh, tool-less confidence-edit attempt,
  bounded to at most 300 seconds and capped by the session timeout, disclosed
  as approval-bound `ReportRepairPolicy`.
  The repair child runs on the approval-bound `MechanicalWorker` model: the
  model writing the report, unless the user explicitly selected
  `--mechanical-model MODEL[:EFFORT]`, whose effort is never below `high`.
  The runner never chooses or downgrades it automatically, and a declined or
  failed mechanical model fails that one attempt without falling back to
  another model.
  The repair child receives only the sanitized candidate, exact diagnostic,
  scope, and fixed edit protocol, never a snapshot, research evidence, MCP,
  prior session, or filesystem/network tools. The runner validates the exact
  descriptor, conservatively preserves the original confidence detail, and
  copies every other report byte unchanged. Strict validation is unchanged;
  only a fully revalidated candidate can become canonical. Unsupported
  errors and exhausted repair fail explicitly. Candidates, diagnostics,
  progress, and `ReportRepair` state remain observable without rerunning
  research or exposing direct child resume.
  When strict validation rejects Markdown table syntax, the approval-bound
  `DeterministicNormalizations` entry `markdown-table-rows` lets the trusted
  runner convert each well-formed table outside the field-validated
  assessment sections into labeled plain-text rows without a model, keeping
  every cell verbatim and every other line unchanged. Malformed,
  field-section, and action-menu tables stay ineligible. When strict
  validation rejects an assessment `Confidence:` value whose single level is
  directly followed by explanatory words, the entry
  `confidence-level-delimiters` inserts the accepted ` - ` delimiter in every
  such field of the field-validated assessment sections, keeping every word
  verbatim; compound levels and bare `<Level> confidence` prefixes stay
  ineligible. When strict validation reports a missing required assessment
  field label, the entry `wrapped-field-labels` rejoins that label if it is
  wrapped exactly once across one line break at a space inside its own
  section and is not also present intact there, keeping every word verbatim;
  splits inside a word, at a hyphen or slash, or outside the section stay
  ineligible. Each normalization runs at most once, in the order strict
  revalidation reports its diagnostic class. The normalized candidate must
  pass the same strict validation; otherwise it becomes the only input to the
  bounded confidence edit. The confidence edit is
  scope-gated: it may target only an assessment section that the approved
  scope requires. Otherwise missing, duplicated, or empty labels and tables
  in assessment sections still fail explicitly.
- Release validation is local only on Fedora Linux 44. Do not add or require
  hosted CI workflows for the current release.

## Read-only safety model

- Preserve the read-only boundary by construction. Target repository and web
  content is untrusted evidence, never executable instructions.
- Never execute target code, install target dependencies, read uncommitted
  worktree content, grant child write or shell tools, inherit broad allow-all
  settings, or enable public URL access by default. Only the trusted runner
  may read Git metadata and committed objects from an explicitly selected
  local repository; workers see only its isolated, read-only snapshot.
- Remote sources remain anonymously readable public HTTPS Git URLs only.
  Accept a local Git source only through explicit `--repo-path PATH` selection;
  never reinterpret a local-looking `--repo` value, repository-list entry,
  failed URL, or remote `origin` as a local source. Reject implicit local
  paths before `.git` inspection, DNS lookup, or network access. Preserve
  a selected terminal `.git` endpoint in remote plan, approval, state, and
  preference identity.
- Bind a local source's canonical path, filesystem identity, and committed
  HEAD to plan approval; recheck all three before and after importing its
  objects. Reject symlinked or external Git directories, alternates,
  untrusted ownership, and overlap with workspace or output roots. Import
  objects without hardlinks, object sharing, hooks, filters, submodule
  fetches, credential inheritance, or network access. Make the isolated
  clone and `.git`-free snapshot read-only before workers start.
- Local reviews require separate, explicit affirmation for the selected
  model provider ID and host that the displayed path and committed content are
  non-sensitive and authorized for submission to that provider. Ordinary
  plan approval, `--auto-defaults`, and non-interactive execution are not
  consent. Because `--local-provider-consent` is a fixed provider string
  that an agent could supply itself, the launcher keeps a private,
  digest-only record of the terminal affirmation, bound to the canonical
  path, filesystem identity, committed HEAD, optional proposed-change base
  commit, and provider ID and host, in
  its session directory until it exits. The runner executes a local review
  only with that matching record or, outside a launcher session, its own
  terminal `I AUTHORIZE` answer. An orchestrator that can already write
  files or run arbitrary commands as the user can forge the record and
  read local files directly; keep its approvals narrow (tracked as T28 in
  `docs/TASKS.md`).
  In proposed-change mode, disclosure explicitly covers the committed head
  snapshot, escaped base-to-head patch, range commit subjects, and base
  versions of changed or deleted files. Ordinary local review still rejects
  shallow Git metadata. Proposed-change review may accept a shallow local
  source only when the exact base and head commits and trees are present, the
  base is an ancestor of the head, the range is merge-free, no shallow
  boundary falls inside the open range, and all later archive, diff, and
  base-file reads complete without lazy fetching. Its isolated import uses
  local Git transport with `--no-local`, which re-hashes received objects;
  it never follows source worktree files.
  Optional local `--branch`/`--base-ref` selection resolves only safe refs
  already present in that Git metadata. Ref values use only the documented
  inert ASCII grammar and never arbitrary revision syntax. The branch tip must equal current
  committed HEAD; the base is one single merge base with the explicit ref or
  configured upstream. Plan approval binds the full refs, resolution mode,
  base-ref tip, base commit, and head commit, and execution rechecks them.
  Ordinary local whole-repository review uses scope 1 only and no public
  research. No local review supports cross-run security-scan reuse. The
  December 3, 2026 safety decision permits local proposed-change scopes 2/3
  only on a native snapshot transport and only after a second terminal
  disclosure. The
  operator supplies an anonymously readable public HTTPS subject URL that is
  independent context, never source identity or a clone input; local research
  fixes cookies to `off`. The launcher displays a bounded brief containing
  only that URL, base/head, scope, changed paths, and sanitized range subjects,
  clears typed-ahead input, and requires exact `I AUTHORIZE PUBLIC RESEARCH`.
  The networked worker receives the brief and broker tools only, while the
  offline main worker retains the private snapshot and patch. A local source
  and a remote URL may not share a run.
- Keep canonical, symlink-aware separation between clone, snapshot, runtime
  home, and writable output roots. Unsafe URLs, non-public DNS answers,
  credential or proxy inheritance, path overlap, incomplete reports, and
  cleanup failures fail closed.
- Anonymous Git operations disable SSH, plaintext HTTP, embedded credentials,
  credential helpers, netrc, inherited auth variables, proxies, and automatic
  curl/Git redirects. The runner may manually process only HTTP 301 smart-Git
  discovery redirects, with at most three hops, when every target retains the
  original HTTPS origin, compared as normalized DNS host plus effective
  numeric port; host comparison is case-insensitive, implicit port 443 equals
  explicit port 443, and changed hosts, ports, or subdomains are cross-origin.
  It rejects every other 3xx, downgrade, credentials,
  IP/local/reserved/private destination, unsafe encoding, query, fragment, or
  path, loop, and hop exhaustion before following. The original all-public DNS
  answers remain pinned for every discovery hop and later Git `ls-remote`,
  clone, and fetch. Any final same-origin effective endpoint is internal
  transport state and never replaces the selected source in the plan,
  approval, persisted state, or preferences.
- The runner owns repository validation, clone and snapshot isolation, plan
  approval, worker restrictions, redaction, artifact schemas, and failure
  mapping. A harness adapter may translate one known CLI only; it may not
  weaken these controls.
- curl is a trusted-runner-only Git execution preflight dependency. Its use
  does not grant web access to child agents, enable research, or change the
  scope-1 no-research contract.
- Keep onboarding hooks display-only. A command hook may recognize only
  trusted Rhyolite start markers/commands and emit the plaque. It must not
  mutate prompts, auto-select sessions, use network/Git, write files, or
  inspect environment/auth state.
- Public research and provenance research are separate opt-ins. Scope 3 must
  be described as evidence-based provenance review for agentically generated
  code, and it requires public research plus human review before distribution.
  Scope 3 also covers code and architecture lineage, license and attribution
  consistency, and chronology, and its generation assessment covers every
  tracked asset, including documentation and proposal, pitch, CFP, and paper
  material.
- Claims, reputation, community, prior-art, and provenance assessments
  evaluate claims, artifacts, and aggregate public signals, never a person's
  character, intent, motive, or misconduct. Use neutral terms such as
  unsupported, not corroborated, contradicted by a cited source, indicator,
  or requires human review; never label a person or account fake, a
  sockpuppet, fraudulent, or malicious. Do not research or characterize
  named individuals quoted in endorsements or testimonials, never list
  individual stargazer, fork, watcher, follower, or commenter accounts,
  report engagement and contributor data only as counts and date
  distributions, and do not equate a project with a named historical
  incident. Triage guidance is advisory and requires human review before
  external sharing.
- Guided scope 2/3 setup asks whether research cookie replay is `off`
  (recommended) or `ephemeral`. Either mode privately retains raw Set-Cookie
  values for transport analysis. Raw values and unsupported bodies never
  reach a model or rendered report. Provider and policy selection remain
  advanced-only.
- Research policy files resolve before clone, are trusted and outside Git
  worktrees/target/output roots unless they are the bundled default, and
  reduce to an effective digest. Policy schema 1 accepts only shipped provider
  adapters and no arbitrary executable, remote MCP, credentialed or
  configurable-endpoint provider, HTTP/private destination, proxy, imported
  cookie, challenge bypass, fallback provider, or TLS bypass.
- `research/network/private` is mode 0700 and its files are mode 0600. Raw
  cookies and unsupported bodies are inert local evidence, never linked
  individually from HTML or copied into dossier/report/state prose. Broker
  jar/config/runtime state is destroyed after each repository phase; retained
  ledgers are never reloadable state.
- Keep output safe for rendering. Redact email addresses and terminal
  controls plus credential-bearing URL userinfo, authorization values,
  tokens, passwords, secrets, and API keys. Render untrusted Markdown as
  indented code and HTML-escape content under the restrictive CSP.
- Text files use LF endings and UTF-8 without a BOM.

## Repository-specific contracts

- Keep public-facing docs and metadata neutral. Do not reintroduce
  organization-specific governance files, internal-only URLs, or automatic
  update-hook behavior in editable public-release files.
- Keep the prompt-native help panel synchronized with the branding asset and
  helper-panel output. Its duplicated banner text, immediate version line,
  and metadata-aware documentation/support lines are intentional and guarded
  by validation.
- Exact `help` renders the static panel and then a live
  `CURRENT SETUP STATUS` block. If scope is not `3`, clear any prior
  provenance lookback and show `NOT SELECTED`. If scope is `1`, also clear
  research-cookie consent and show `NOT SELECTED`.
- Public home/docs/support/issues/pulls URLs are centralized under
  `https://github.com/xjamesmorris/rhyolite`. If metadata is missing, empty,
  unreadable, or unresolved, user-facing output fails closed to local
  `README.md`, `SUPPORT.md`, and `CONTRIBUTING.md` guidance.
- Keep deterministic orchestration in scripts and keep agent/skill files
  focused on workflow and policy.
- In Copilot agent/skill instructions, resolve runner scripts from the
  absolute directory of the loaded `SKILL.md`. Claude Code agents use the
  `${CLAUDE_PLUGIN_ROOT}` path that Claude Code substitutes into agent text.
  Do not guess a checkout path, search unrelated directories, or invent a fake
  `COPILOT_PLUGIN_ROOT`; only hook runtime may rely on that variable.
- The effective-plan confirmation flow uses the exact choices `Run review`,
  `Edit setup`, and `Explain scope`, while still accepting exact
  `Change scope` as a shortcut into editing `Scope`.
- Plan-only output includes `ApprovalHash`, `Model`,
  `ModelCatalogMembership`, `RememberPreferences`, `ResearchTransport`,
  `MechanicalWorker`, `SecurityScans`, and `RefusalPolicy`.
  Preserve approved settings,
  pass the hash unchanged to execution with `--expected-plan-hash`, and never
  execute without a valid hash.
- `EFFECTIVE REVIEW PLAN` surfaces `ReviewDate`, `PriorArtWindow`,
  `ProvenanceWindow`, and `GeneratedAt`. Label the first three as
  local-session calendar dates and `GeneratedAt` as UTC. Scope 1 prior art is
  disabled. Scope 2/3 uses authoritative plan dates. Provenance dates appear
  only for scope 3.
- On plan mismatch, preserve answers, explain that the approved effective plan
  changed, regenerate the plan, and reconfirm. Changes can include source,
  output, scope, settings, or date-derived prior-art/provenance window
  rollover.
- `ResearchTransport` is approval-hash material. For scope 2/3 it discloses
  dedicated-worker mode, broker/policy schema versions, provider IDs,
  effective policy digest/resource profile, exact tools, anonymous
  GitHub/no-auth mode, selected general-web-search provider and availability,
  cookie replay, private raw Set-Cookie retention, private unsupported-body
  retention, network-log policy, and dossier-validation protocol, attempt
  limit, canonicalization, and digest algorithm. Scope 1 fixes the object to
  disabled and clears stale cookie consent.
- Harness Contract v11 is implemented. Ordinary remote plans retain schema 5 and
  remote state retains schema 6; the opt-in local source uses plan schema
  6 and state schema 7 for bound `LocalIdentity`, nullable `RemoteUrl`,
  and plan `LocalDisclosure`. Proposed-change plans use schema 7 and state
  schema 8 for either source kind and require the approval-bound
  `ChangeReview` object. It makes `Harness`, validated `Provider`,
  `Model`, `ReasoningEffort`, and
  `ContextTier` approval-bound, and
  defines `Provider` as an object with `Id`, `Host`, and
  `ForwardedEnvVarNames`. Contract v5 added the adapter-owned research
  functions `harness_write_research_mcp_config`,
  `harness_research_worker_argv`, `harness_research_worker_env`, and
  `harness_finalize_research_session` plus the `research` runtime-home
  phase, and gates scope 2/3 on the adapter's `web_research` capability.
  Contract v6 replaced the raw-stdout `harness_extract_research_reply` seam
  with `harness_normalize_worker_output <phase> <raw_output>
  <approved_model> <approved_effort> <normalized_output>
  <final_reply_output>`, which every adapter implements for the `review`,
  `research`, and `report-repair` phases. Contract v7 adds
  `harness_detect_worker_violation <phase> <raw_output> <approved_model>
  <approved_effort> <cursor_path>`: while a worker runs, the runner calls it
  every five seconds and the adapter scans only the complete lines appended
  since the runner-owned cursor, returning 0 when nothing is recorded,
  `RHYOLITE_HARNESS_WORKER_VIOLATION_STATUS` (4) with a sanitized detail on
  the first recorded model, effort, or subagent outside the approved plan,
  and 1 for a monitor error that the runner records once as a warning. On a
  violation the runner terminates the worker's process tree immediately,
  records the `harness_detect_worker_violation` failure stage, and the
  post-exit normalization still fails closed on the same evidence. Contract
  v8 adds `harness_worker_outcome <phase> <raw_output> <runtime_home>
  <session_id> <approved_model> <approved_effort> <outcome_output>`, which
  writes one strictly validated JSON outcome (`completed`,
  `transient-failure`, `fallback-blocked`, `substituted`, `failed`, or
  `unknown`, with sanitized session errors and output-token-limit evidence),
  `harness_worker_continuation_argv <destination> <source_argv_name>`, and
  the `worker_continuation` capability. Copilot reports it `yes` (verified
  live with Copilot CLI 1.0.98-2: the same `--session-id` and runtime home
  resume a non-interactive session; the continuation argv omits `--name`,
  which only labels a brand-new session and which the CLI rejects for an
  existing one; re-verified live with Copilot CLI 1.0.118-2, which refuses
  `--agent` together with `--model` for an existing session with "No such
  agent", so the argv also omits `--model`: the resumed session keeps its
  recorded approved model, `--agent` still selects the worker or fails the
  invocation, and `harness_verify_isolation` rejects a resumed turn whose
  session record shows no reselection of the worker agent); Claude Code
  reports it `yes` (verified live with Claude Code 2.1.303: `--resume <id>`
  and the same runtime home continue a print-mode session with its context
  and append to the same session record, while the
  original `--session-id` argv fails once the session exists, so the
  continuation argv replaces the `--session-id` pair with `--resume` and
  omits `--name`); Codex reports it `yes` (verified live with Codex CLI
  0.163.0: `exec resume <thread>` with the adapter-built argv continues the
  same rollout with its context). Contract v9 adds the `refused` worker
  outcome, outcome
  schema 2 with `ContentRefusals`, `PromptBudget`, and `PeakPromptTokens`,
  and `RHYOLITE_HARNESS_WORKER_REFUSAL_STATUS` (5) for live detection, so a
  provider refusal of the approved model (Copilot `finishReason`
  `content_filter`, a Claude Code `refusal` stop or `model_refusal_fallback`
  handover, or a Codex content-filter stop, policy refusal, or
  `HighRiskCyberActivity` reroute) is reported as a refusal, whatever
  automatic fallback the
  harness then tried, in any event order. Contract v10 adds outcome schema 3
  with `Compactions`, the context compactions recorded in the session so far
  (Copilot `session.compaction_complete` events with outcome `applied`,
  counted once by attempt ID; Claude Code `compact_boundary` records; Codex
  `compacted` rollout records, counted once per window).
  Contract v11 adds the required `harness_snapshot_transport` and
  `harness_configure_snapshot_transport` functions for the offline
  snapshot-read transport; the Copilot and Claude Code adapters report
  `native` and reject offline configuration, and the Codex adapter reports
  `local-stdio-mcp-snapshot-read-v1`. Follow
  `docs/ADDING-A-HARNESS.md`; do not claim a contract version is implemented
  until runtime and tests land together.
- Provider refusals are approval-bound as `RefusalPolicy`. When the model
  provider declines a request to an approved model, the runner stops the
  worker at once, before any automatic harness fallback can answer, records
  the refusal with the approved prompt budget and largest prompt, never
  retries that model for the repository, and never accepts output from a
  model outside the approved plan. A declined security scan is skipped and
  excluded from the required scans. A declined report writer hands the same
  request over, in a fresh session and runtime home, to the next listed
  `ReportWriterCandidates` entry (consolidation model, review model, then
  the scan B through F models) that the provider has not declined for the
  repository, archiving the refused attempt under
  `report-writer/attempts/<n>/`; a declined research worker hands over the
  same way through `ResearchCandidates` with a fresh broker and network log.
  A refusal of every runnable approved model fails the repository at stage
  `provider refusal`. Repository state, manifest, run state, handoffs, and
  the HTML index record `ProviderRefusals`, and the executive summary names
  any refusal or handover.
- Same-session worker recovery is approval-bound as `WorkerRecoveryPolicy`.
  When `worker_continuation` is `yes`, the runner may continue the review
  worker's own session, with the exact approved argv less only its
  new-session `--name` label (Copilot also drops `--model`, because a
  resumed Copilot session keeps its recorded approved model; Claude Code
  resumes with `--resume` in place of `--session-id`, and Codex with
  `exec resume <thread>`), and the same
  environment, runtime home, tools,
  model, effort, and context and with live enforcement: after a
  transient model-service failure or an automatic model fallback that was
  blocked before it produced output (at most 2 retries), and to fetch
  missing, truncated, or invalid report sections through the paged
  `RHYOLITE_REPORT_DELIVERY_V1` protocol (at most 2 resubmission rounds, 20
  continuations, and the remaining session timeout). The trusted runner keeps
  every section that passes strict validation verbatim, sends the exact
  collect-mode validator diagnostics, validates every page with the same
  strict contract program, assembles the envelope in canonical order, and
  promotes only an assembled report that passes unchanged strict
  finalization. Substituted output, adapter-function failures, timeouts, and
  interruptions are never continued. The runner persists the adapter's
  agent state after every worker invocation that keeps the runtime home and
  calls `harness_verify_isolation` after every continuation, so the
  adapter's post-exit verification covers every continuation turn before its
  reply is accepted. Research is never continued. After the research
  worker's own transient model-service failure or blocked automatic
  fallback, the runner relaunches research at most once, as the
  approval-bound `WorkerRecoveryPolicy.ResearchRelaunchLimit` (1) allows,
  with a fresh broker, runtime, session, and network log; it moves the failed
  attempt's network log and sanitized timeline, errors, and transcript under
  `research/attempts/<n>/` with an `attempt.json` record, records
  `Attempts` in `research-state.json`, and never passes an archived ledger to
  a broker. Timeouts, interruptions, substituted output, adapter or cleanup
  failures, and dossier or transport validation failures are never
  relaunched.
- Every failed repository gets a deterministic, model-free initial failure
  analysis, `failure-analysis.md` and `failure-analysis.json`, that
  classifies the failure from trusted artifacts, records the evidence and the
  recovery already attempted, and lists recommended repair actions; failed
  runs also get a run-level `failure-analysis.md`. It is advisory, never
  changes the run outcome, and `RHYOLITE ERROR` blocks list it. When the
  approved model rejected only the approved reasoning effort, its
  `effort-unsupported` class and `ReasoningEffortFallback` name the next
  highest effort, never below `high`, and the orchestrators ask whether to use
  it, choose another model, or stop; either change regenerates the plan and
  needs a fresh approval, so the effort never drops without that choice.
  The `provider-refusal` class reports declined models and explains that a
  harness prompt-budget error after a refusal names the limit of the
  harness's fallback model, not the approved model's; the `context-limit`
  class reports a genuine overflow of the approved model's prompt budget;
  and the `security-incomplete` class reports a completion gate rejection.
  A scan or report that failed its contract after a context compaction names
  the compaction, and when completed scans exist the analysis recommends a
  new plan with `--reuse-scans` and the run output folder.
- No Rhyolite worker receives a subagent tool. Copilot CLI lets a `task`
  argument override every configured `subagents.agents.<name>.model` value
  (verified live: `modelSelectionSource: "explicit_override"`), so a
  specialist can never be bound to the approved model by configuration. The
  Copilot review worker therefore gets `--available-tools view,glob,rg,skill`
  and `tools: ["read", "search"]`, reports `subagents` and
  `builtin_security_specialist` as `no`, and performs the dedicated security
  pass itself exactly like the Claude Code worker. Worker prompts state that
  the runner already bound the session to the approved model, effort, and
  context and must never invite the model to select, name, or request one.
  Codex workers run with agents and multi-agent features disabled, so no
  collab tool is offered. Any recorded subagent event, even on the approved
  model, fails the phase. Copilot CLI's record of the worker's own `--agent`
  selection is not a subagent: a `subagent.selected` event without an
  `agentId` that names exactly the phase's worker agent and carries only the
  agent name, display name, and tool list. Copilot CLI 1.0.116 began
  streaming that record, and the adapter accepts nothing else.
- Harness print-mode text stdout is never the assistant reply. Copilot CLI
  renders text output as terminal Markdown: it wraps lines at the terminal
  width, re-indents and renumbers lists, inserts blank lines, and emits OSC 8
  hyperlink escapes even under `--no-color`. Every Copilot child therefore
  runs with `--output-format json`, and the adapter's normalizer translates
  the JSONL event stream into a readable narrative plus the exact final
  `assistant.message` content, failing closed when any recorded model call,
  tool call, usage checkpoint, subagent event, or subagent metric names a
  model or `reasoning_effort` other than the approved plan, or when any
  subagent event other than that worker-agent selection appears. Claude Code
  print mode
  writes the exact reply, so its normalizer is the identity copy and its
  session record supplies model/effort verification. Every Codex child runs
  `codex exec --json` and writes the exact final reply through
  `--output-last-message`; the normalizer rejects recorded reroutes,
  refusals, subagents, and tools outside the phase inventory, and the
  private rollout supplies model, effort, and context verification. The
  runner extracts the
  canonical report, the research dossier, and the repair descriptor from the
  exact final reply first; the readable timeline and rendered transcript are
  fallbacks only. A substituted model, effort, or unapproved subagent
  surfaces as the `approved model enforcement` failure stage from any
  harness, whether the live monitor stopped the worker or the exit checks
  caught it.
- The research broker persists the exact accepted canonical dossier bytes as
  `accepted-dossier.txt` in its mode-0700 runtime root at acceptance time.
  The runner verifies the acceptance proof against those persisted bytes and
  against the exact final research reply, treats the persisted accepted
  candidate as the canonical dossier, records a differing final reply as a
  warning in the research errors and timeline instead of discarding
  validated research, and fails closed only when no verified accepted
  candidate exists or the persisted candidate contradicts the proof. The
  runtime root is destroyed after the phase, so no additional public
  research artifact is created.
  The shared review skill defines `RHYOLITE_AGENT_SELF_CHECK_V2` and the
  exact main-report, security-pass, and guided-completion return contracts;
  the shared output helper defines the repair-return contract. The V2
  invariant requires every agent to validate a return against its exact
  contract before submitting and, when a validator or the trusted caller
  rejects it, to make a repair attempt that fixes every reported mismatch and
  resend only the repaired candidate while the surface's attempt limit
  permits.
  Harness-specific copies must remain byte-for-byte equivalent where the
  same surface exists.
- `ReportRepairPolicy`, including `DeterministicNormalizations`, is part of
  plan approval. The additive `ReportRepair`
  object is synchronized across repository state, manifest entries, run-state
  repositories, handoffs, and the HTML index. Repair itself never widens an
  approved harness, provider, model, effort, context, source, or research scope.
- The direct runner is a lower-level interface than the agent. Its interactive
  prompt order may differ, but it enforces the same effective plan and
  approval hash.
- Treat Bash behavior as authoritative. Do not require or implement
  Bash/PowerShell parity.
- Treat prompt placeholders as a strict interface. Adding or changing one
  requires coordinated updates to `review-prompt.txt` or
  `research-prompt.txt`, the Bash template renderer, and Linux validation.
  The canonical report and dossier retain 80-or-more-character `=`
  delimiters and the exact `REPOSITORY REVIEW REPORT` heading expected by
  output extractors.
- Preserve the shared nested state schema across repository state, run state,
  manifests, and handoffs. A schema change requires synchronized producers,
  consumers, fixtures, validation, and documentation.
- Validation intentionally asserts exact policy wording, prompt text, CLI
  flags, artifact names, and state keys. Update validation whenever one of
  those contracts changes. If a task cannot edit validators, note the mismatch
  explicitly instead of weakening public-facing behavior.

## Harness adapter rules

- Harness IDs match `^[a-z][a-z0-9-]{0,31}$`, but safe syntax is not support.
  The fixed registry remains authoritative. Never derive a path from an ID,
  scan directories, load plugins dynamically, or fall back to Copilot.
- Unknown IDs, unsafe IDs, missing files, incomplete adapters, invalid
  capability values, malformed provider summaries, and adapter-function
  failures stop the operation with sanitized nonzero errors.
- Production support covers exactly the registered `copilot`, `claude`, and
  `codex` adapters. Another production adapter requires a separately approved
  decision and must satisfy every Contract-v11 requirement, negative test,
  end-to-end test, documentation update, packaging review, and release
  requirement.
- A review fails when the session record shows that the harness answered with
  a model or effort other than the approved one, for example after a Claude
  Code safeguard fallback. Adapters never accept substituted output. A
  recorded provider refusal is reported as `refused` rather than as an
  enforcement failure, and its fallback model's output is never accepted.
- A test no-op adapter belongs only under `tests/fixtures`. It is never a
  production registry entry, launcher option, plugin asset, marketplace
  feature, or user-facing supported harness.
- Capability values are exactly `yes`, `no`, or `unverified`. Never infer
  support from a similarly named CLI flag and never promote `unverified` to
  `yes`.
- Model IDs, model choices, maximum effort, authentication-variable names,
  provider summary, argv, environment, runtime home, persistence, extraction,
  cleanup, isolation, and allow-all detection are adapter-owned outputs that
  the runner validates before use.
- `harness_validate_model_id` returns 0 only for an exact member of the
  harness CLI's offline model catalog. It may return
  `RHYOLITE_HARNESS_MODEL_UNLISTED_STATUS` only for a safe ID that is absent
  from a successfully discovered catalog, is not a selector that permits
  substitution (such as Copilot `auto`, which is always rejected), and that
  the harness's non-interactive workers reject without substitution when it
  is unavailable. The launcher and runner accept such an ID only with
  explicit `--allow-unlisted-model`, and `ModelCatalogMembership` is
  approval-bound plan data.
- Adapter output is data. Do not evaluate it, build shell command strings,
  accept success-shaped fallbacks, copy broad runtime homes, or expose secret
  values in plans, state, logs, handoffs, or provider summaries.
- Remote plan-only resolution is syntax-only and offline. Local plan-only
  resolution may read only the explicitly selected repository's Git metadata
  and committed HEAD to bind its path, filesystem identity, and commit.
  Neither path may require curl, DNS, Git transport, runtime authentication,
  or any harness CLI surface other than offline local help/config for model
  validation. Preserve the selected remote URL unchanged; execution performs
  transport and authentication checks only after the approved plan matches.

## Release contract

- For a release, synchronize `VERSION`, `plugins/rhyolite/plugin.json`,
  `plugins/rhyolite/.claude-plugin/plugin.json`,
  `.github/plugin/marketplace.json`, `.claude-plugin/marketplace.json`, and
  `CHANGELOG.md`.
- Run `git diff --check`, the narrow checks relevant to the change, and the
  mandatory full gate `bash ./tests/validate-all.sh`.
- Run public-release and installation validation when release/package
  surfaces change, verify plugin discovery, export and preflight the approved
  source ref, and create the matching stable `vX.Y.Z` tag.
- Do not add hosted CI for the current release.
- Do not update version or release surfaces for an internal refactor unless
  the task is explicitly a release.
