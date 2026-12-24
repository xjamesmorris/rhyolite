# Changelog

## Unreleased

### Added

- Proposed-change review with exact `--base-commit BASE --commit HEAD`
  ranges for one local or remote repository. The approval-bound mode verifies
  a merge-free ancestor range and gives every review and security phase a
  read-only head snapshot plus an escaped, attribute-neutralized diff, range
  manifest, changed-path base versions, and trusted patchset scope. Local
  callers may select the current branch with
  `--branch BRANCH [--base-ref REF]`; the runner resolves and approval-binds
  the ref names, base-ref tip, single merge base, and head SHA without
  fetching, or uses a safe configured local upstream and fails when none
  exists. Remote-tracking bases must be selected explicitly.
  Remote ref resolution remains intentionally unsupported because remote
  planning is offline. Copilot and Claude support scopes 1 through 3, one
  through six scans, and iterative scans; Codex remains scope 1 with one
  integrated pass. Scope 2/3 research is
  limited to changed claims, subsystems, and assets. Local scope 2/3 requires
  an independent public subject URL and a second exact terminal affirmation;
  its networked worker receives only a bounded path/subject brief, never the
  local snapshot, patch, identities, or scan reports. Broker version `1.2`
  records that subject as `public-context`, not project-controlled source
  identity. Local shallow sources are accepted only when the complete range
  is already present and separately disclosed to the selected provider.
- Lane coaching for iterative scans, adapted from the "cheerleader" consult
  of the BinChomp exploit pipeline (Valentina Palmiotti, BSides Canberra
  2026). Before a lane's next iteration, when its latest iteration added no
  finding or only refined earlier findings, its lane review or shared
  briefing judged it slowing or exhausted, or its session needed a report
  request or was compacted, one advisory session on the cheerleader model,
  with the read-only snapshot tools of a lane review, reads the new private
  `security-lane-cheerleader`
  coaching guide, the runner's signals, and only that lane's evidence, and
  writes a short note: techniques from a fixed vocabulary, the lane's
  pessimism, an analysis, precise questions, bounded next moves, and brief,
  honest encouragement. Rhyolite validates the note, including its size,
  finding IDs, and the absence of quotas, threats, rewards, insults,
  invented stakes, weakened evidence standards, and model requests, and
  appends it to only that lane's next iteration request. Coaching is
  advisory: a failed or rejected note never stops a lane, and a declined
  coaching request follows the refusal policy like any other. `--cheerleader-model MODEL[:EFFORT]`
  chooses the model (default: the review model) and `none` turns the
  sessions off; the launcher passes it as `CheerleaderModel=`. The plan
  binds `SecurityScans.Iterations.Coaching`, each lane records its signals
  and outcomes in `coaching-log.jsonl`, and `security-scans.json` adds
  `Lane.Coaching` and `Coaching`. Every later iteration's request now also
  says that getting stuck is normal, invites reasonable risks with
  hypotheses under an unchanged evidence standard, and asks the lane to say
  where it got stuck. Because notes shape later iterations, `--reuse-scans`
  now reuses later iterations only when the earlier run's lane coaching
  matches the plan's.
- Coaching learnings: every iterative run with a validated consolidation
  ledger and a complete final security pass writes
  `security-scans/coaching-outcomes.json`, which judges each
  lane boundary's next iteration by the ledger. When the plan remembers
  preferences, Rhyolite adds those outcomes, as counts per harness, coached
  model, effort, context tier, and iteration mode, split by coaching
  outcome, technique, pessimism, and cheerleader, to a user-only learnings
  store under the launcher state (`Coaching.Learnings`).
  `rhyolite-summary --coaching-learnings` reports it, labelling coaching or
  a technique helpful or unhelpful for a model only with at least 10
  boundaries on each side and a two-sided Fisher exact test whose
  Holm-Bonferroni adjusted p-value across the group's tests is below 0.05.
  `docs/COACHING-EVIDENCE.md` records the sources, method, and learnings.
- `--reuse-scans` now works with iterative scans. A reused scan imports its
  earlier report as its first iteration; with per-lane iterations it also
  imports the contiguous later iterations and lane review packets of the
  same lane of an earlier per-lane run whose lane reviews ran on the same
  consolidation model and effort, and resumes at its first missing step.
  The effective plan binds each reused report and packet by its SHA-256
  digest (`Reuse.LaterIterations`, `Reuse.LaneReviews`), and the run checks
  each again before use. Cross-lane runs reuse first iterations only.
- Failed-lane analysis: with two to six scans, when a scan, an iteration, a
  lane review, or a cross-lane briefing fails, Rhyolite writes
  `security-scans/lane-failure-analysis.md`. It lists each failed subject,
  its failed sessions and their records, and record-based next steps,
  including a separate class for a session that the harness CLI refused
  before any model call, then an advisory root-cause analysis that one
  fresh session on the consolidation model, with the read-only snapshot
  tools of a lane review, writes from the failed sessions' sanitized
  records. Rhyolite validates
  that analysis, renders the whole file as inert text, and never lets it
  change the review's outcome; the record-based parts are written even when
  the analysis cannot run. The
  effective plan shows the approval-bound `SecurityScans.LaneFailureAnalysis`,
  `security-scans.json` adds `LaneFailureAnalysis`, and a failed
  repository's `failure-analysis.md` points to the file.
- Cross-lane iterative scans: `--iteration-mode cross-lane`, with
  `--scan-iterations 2` through `8`, runs the scan lanes in rounds. After
  each round, one briefing on the consolidation model reviews every lane's
  validated reports, verifies their findings in the snapshot, and writes
  one packet of verified and rejected findings, unexplored areas,
  hypotheses, and guidance that every lane's next iteration receives
  identically, with only its own earlier reports. Lanes are therefore less
  independent after their first round; the default `per-lane` mode keeps
  each lane's own lane review. A failed briefing stops every lane's
  iterations while their completed iterations remain evidence, so the review
  cannot end as `Completed`, and every
  lane stops early when a briefing finds the scans exhausted and the round
  added no finding. The effective plan shows `Iterations.Mode`, the
  `Briefing` model, and `MaxBriefingSessions`; `security-scans.json` adds
  `IterationMode` and `Briefings`, and each briefing is kept under
  `security-scans/briefing-<n>/`. The launcher, the direct runner, and both
  in-session agents accept the option, and plan approval's `Edit setup`
  can change it. It is unavailable with OpenAI Codex CLI.
- Iterative security scans: with two to six scans, `--scan-iterations 2`
  through `8` runs each scan as a lane of up to that many iterations. Every
  iteration is a fresh session on the scan's own model; a later iteration
  starts from only its own lane's earlier validated reports and a packet
  from a lane review that runs on the consolidation model between
  iterations, verifies the lane's findings in the snapshot, and lists
  verified and rejected findings, unexplored areas, testable hypotheses, and
  guidance. Lanes never see each other's work, a lane stops early when its
  review finds it exhausted and its latest iteration added no finding, a
  failed lane review or later iteration stops only that lane while its
  completed iterations remain evidence, and the consolidation ledger classifies every finding of every iteration
  (IDs such as `B2-4`). A later iteration whose report heads its findings
  with its own IDs, such as `Finding B2-1:`, which it can copy from the
  relabelled earlier reports in its request, is renumbered as
  `Finding 1:` before validation instead of failing. The
  effective plan shows the approval-bound `SecurityScans.Iterations` with
  the lane review model and the most scan and lane review sessions;
  `security-scans.json` adds a `Lane` object per scan. The launcher, the
  direct runner, and both in-session agents accept the option, and plan
  approval's `Edit setup` can change it. Iterative scans are unavailable
  with OpenAI Codex CLI. A model that the
  provider declines in any scan, iteration, or lane review is now never
  sent another request for that repository, including by a scan that
  shares the model and starts later. Iterative scans by default require
  half of the scans, rounded up, so up to half of the lanes may fail.
- `--mechanical-model MODEL[:EFFORT]` names the model for mechanical work,
  the tool-less confidence edit that repairs a report's confidence
  formatting, for example a faster model than the one writing the report.
  The launcher, the direct runner, and the Codex controller accept it; the
  effort is never below `high`, and a model without `:EFFORT` uses the
  review effort. The effective plan shows it as the approval-bound
  `MechanicalWorker` and binds it into the approval hash; without the option,
  the edit keeps running on the model writing the report. With Copilot the
  launcher checks a new mechanical model before starting, like scan models.
  Guided setup never asks for it and preferences do not remember it. A
  declined or failed mechanical model fails the one repair attempt like any
  other repair failure, without falling back to another model.
- Rhyolite can now review an explicitly selected local Git repository when
  a public source cannot be fetched. Run
  `./rhyolite --repo-path /absolute/path/to/repository` from an interactive
  terminal with `--harness copilot`, `claude`, or `codex`. The launcher
  shows the exact committed HEAD and the model provider ID and host, and
  starts no agent until you type `I AUTHORIZE` to affirm that the path and
  committed content are non-sensitive and authorized for that provider; you
  then approve the effective plan as usual. Plan approval,
  `--auto-defaults`, and piped input never supply that affirmation. The
  runner accepts only an owned, self-contained worktree or bare repository,
  binds its physical path, filesystem identity, and HEAD to the approved
  plan, checks them again before and after the import, copies the objects
  without hardlinks and without network access into a separate bare clone,
  and reviews only the read-only, `.git`-free committed snapshot, so
  uncommitted files are never read. Linked or symlinked Git metadata,
  alternates, unsafe Git settings, executable hooks, untrusted ownership,
  and overlap with the output folder are rejected. Local reviews run scope 1
  without public research or `--reuse-scans`, and one run cannot mix local
  and URL sources. A local source does not make the review offline: the
  selected model provider processes the snapshot. Local plans use plan
  schema 6 and state schema 7 with `LocalIdentity`, `LocalDisclosure`, and a
  null `RemoteUrl`; URL plans and states keep schemas 5 and 6. The launcher
  keeps a private, digest-only record of the affirmation until it exits,
  and the runner executes a local review only with that record or, outside
  a launcher session, its own `I AUTHORIZE` prompt in a terminal, so a
  `--local-provider-consent <Id@Host>` flag that an agent adds by itself
  never starts one. `rhyolite-summary` lists local reviews by their path.
  See [Quickstart](README.md#quickstart).

### Changed

- Every model list now lets you pick a model by its number. In the
  launcher, `List available model IDs` opens a numbered catalog: type a
  model's number to select it (`NUMBER:EFFORT` in the security scan
  pickers), choose the explicit entry to type another ID, or go back to the
  model menu. The Copilot CLI agent shows the catalog as a numbered
  `ask_user` picker, and the Claude Code agent, whose picker holds at most
  four choices, prints it as a numbered list; in both, an answer that is
  only a number selects that listed model.
- Multi-model security scans now run up to six scans (A through F) instead
  of three: `--security-scans 1` to `6` and up to five `--scan-model`
  values, in the launcher, the direct runner, and both in-session agents.
  Scans may share a model: scans with the same model, reasoning effort, and
  context tier get a warning that their findings are less independent and
  are listed as `Duplicates` in the effective plan, where they previously
  stopped the launch. Default and suggested scan models still prefer
  another vendor or family and repeat the least-used suggested model only
  once none is left. At most three scans run at a time by default; the new
  `--scan-concurrency 1` to `6` changes that, the effective plan shows it as
  `MaxConcurrentScans`, and a waiting scan starts when a running scan
  finishes. The default quorum is now every scan of one or two, two of
  three or four, and three of five or six. Remembered security scan
  preferences accept up to six scans, and the launcher checks each distinct
  Copilot scan model and effort only once.

### Fixed

- A review no longer ends as `Completed` when its mandatory security work is
  known to be incomplete. In run `20261224-003129-cbe4ce616a626249` the first
  cross-lane briefing declined in prose with exit status 0, all six scans
  stopped after one of eight iterations, and the report itself said that its
  security pass was incomplete; the review still ended as `Completed`,
  because the first iterations met the scan minimum and the consolidation
  ledger was valid. Per-lane iterations had the same defect: in run
  `20261216-105613-4f434c912bc0e291` every lane stopped early after a lane
  review that returned no packet. A new completion gate, shown in the
  effective plan as
  `Completion needs:` and approval-bound as `SecurityScans.Completion`, now
  also requires that enough scans finished, by running every iteration or
  stopping early as exhausted, and that the model writing the report states
  in a structured `RHYOLITE_SECURITY_PASS_STATUS_V1` block that it completed
  its own dedicated security pass. The block must repeat a random review ID
  from the request, so a block that the model only quotes does not count.
  This applies to every review, including one with a single integrated
  security pass. A missing or invalid block is requested once in the same
  session, and a pass that found nothing is complete. When a requirement is
  not met, the repository ends as `ReviewFailed` at the new stage
  `security completion` with exit status 1.
  Its report is kept only as noncanonical evidence in
  `review-security-incomplete.txt`, all scan work is preserved, with
  completed scans reusable through `--reuse-scans` where that option is
  available, and `SecurityCompletion` in the state, manifest,
  handoffs, and HTML index, and `failure-analysis.md`, name every reason.
  Reviews that earlier releases recorded as `Completed` are not re-evaluated;
  `rhyolite-summary` JSON shows their new `security_completion` field as
  null. See
  [When a review counts as complete](README.md#when-a-review-counts-as-complete).
- The completed scans of a stopped review can be reused, as after a failed
  review of a whole public repository. An interrupted repository recorded no
  commit, so the `--reuse-scans` plan that its `failure-analysis.md`
  recommended was rejected ("The earlier run did not resolve a commit for
  this repository"). The state now names the resolved commit, and the
  analysis names every completed scan even when the stop arrived during the
  scans. A report that had already passed the report contract when the stop
  arrived is kept as `review-interrupted.txt` instead of being overwritten.
- Same-session recovery works again with Copilot CLI 1.0.118-2. That
  release refuses `--agent` together with `--model` when Rhyolite resumes an
  existing worker session ("No such agent: rhyolite:repo-review-worker"), so
  every Copilot continuation failed: the one-shot request for a scan report,
  the consolidation ledger request, paged report delivery, and retries after
  transient errors. In run `20261127-195157-3e1deb442a4fc79d` this lost the
  third iteration of one scan. The Copilot continuation argv now also omits
  `--model`; the resumed session keeps the approved model that it recorded,
  approved-model enforcement still checks every model call, and `--agent`
  still selects the worker agent or fails the invocation (verified live with
  1.0.118-2). After every worker invocation the Copilot adapter also checks
  the session record and rejects a resumed turn that did not select the
  worker agent again, and failure analysis classifies a refused worker agent
  as a harness invocation problem. See
  [RUN-FAILURE-INCIDENT-2026-11-27.md](docs/RUN-FAILURE-INCIDENT-2026-11-27.md).
- Copilot CLI 1.0.116 also writes the record of a worker's own `--agent`
  selection, a `subagent.selected` event that earlier releases kept only in
  the session record, to the JSON output stream that Rhyolite checks.
  Rhyolite treated it as an unapproved subagent and stopped every security
  scan, review, and research worker about five seconds after it started,
  whatever its model. Rhyolite now accepts only that exact record: one
  without an `agentId` that names the phase's own worker agent and carries
  no model, effort, or other field. Every other subagent event still fails
  the phase. The rejection message now keeps a namespaced agent name such as
  `rhyolite:repo-review-worker` whole instead of reporting `rhyolite` as the
  subagent and `repo-review-worker` as its model.
- Copilot review, security-scan, research, and report-repair children now
  receive the login token that Copilot CLI 1.0.110 stores under `authTokens`
  in the ephemeral authentication bridge, alongside the older `copilotTokens`
  key. Without it every child fell back to the GitHub CLI token lookup, which
  the CLI abandons after five seconds, and failed with `Failed to load
  models` before any scan or review ran. Bridged `authTokens` values are
  never persisted with review artifacts.

### Known limitations

- Copilot CLI 1.0.106 and later remove color escape sequences from hook
  messages before displaying them, so Copilot CLI sessions show the startup
  plaque without its blue gradient. Rhyolite's hook output is unchanged,
  and the Codex launcher, which prints the plaque itself, still shows the
  gradient. See [Known limitations](README.md#known-limitations).

## 0.11.0 - 2026-10-30

### Changed

- With `--harness codex`, the launcher now prints the Rhyolite plaque and
  asks the setup and approval questions itself in the same terminal, with
  numbered prompts like its model prompts. No Codex session opens for these
  questions, so there is no generic Codex screen, no Ctrl-D to return to the
  launcher, no two-minute answer timeout, and no model request before the
  review. The approval question has no default, and anything typed before
  the plan appeared is discarded, so only an answer given after the plan
  starts a review. As before, a Codex launch needs an interactive terminal;
  piped or redirected input now stops it with a `Codex terminal` error
  before any question. The Codex plugin manifest and its two question
  skills are removed.
- A Codex review now runs in a live review view instead of printing the
  runner's raw output, which repeated the whole plan and added a heartbeat
  line every 30 seconds. Progress milestones appear as timestamped lines,
  and a status line at the bottom shows a spinner, the elapsed time, the
  current stage, and the command being typed. Ctrl-C stops the review like
  `stop`. Ctrl-Z pauses the live view and the runner, with the terminal
  back in its normal mode, and `fg` resumes them; a Codex worker that is
  already running keeps working, so use `stop` to end a review. The
  runner's complete output stays in the launcher's private session
  directory.

### Fixed

- A failed Codex review no longer ends with a second `RHYOLITE ERROR` block
  from the launcher, which said that the controller failed and that Copilot
  did not start, after the runner had already reported the failure.

## 0.10.0 - 2026-10-29

### Added

- OpenAI Codex CLI is the third production review harness. Run
  `./rhyolite --harness codex --repo <URL>` with Codex CLI 0.163.0 and an
  explicitly configured Responses provider in your Codex `config.toml`
  whose key is exported. Two short native Codex sessions ask the setup and
  approval questions; the launcher prints a short plan summary, waits for
  Enter before the approval question because Codex cancels a question left
  unanswered for two minutes, offers to ask a cancelled question again, then
  runs the approved review itself and accepts exact `/rhyolite:status`,
  `stop`, and `cancel`. Codex workers read
  the snapshot only through the bundled offline snapshot broker, run in
  private Codex homes that ignore your other Codex settings and Codex
  control variables and never receive a copy of your environment, and
  support scopes 1, 2, and 3 with one model,
  `gpt-5.6-sol`, and the single integrated security pass. Rhyolite refuses
  other Codex releases and any content in `/etc/codex`. The launcher is the
  only Codex entrypoint; there is no Codex marketplace plugin. See
  [Use with OpenAI Codex CLI](README.md#use-with-openai-codex-cli).

### Fixed

- A stopped or cancelled review no longer leaves the stopped worker's raw
  output, which normal runs sanitize and delete, in the run output folder.
  Once the worker has exited, the runner writes that output to the
  repository's `analysis-timeline.txt` with the usual email and credential
  redaction, turns a transcript that the harness wrote while stopping into
  the inert `session.md` document, and deletes every raw intermediate file;
  security scans keep a stopped scan's output the same way. A hard kill of
  the runner still leaves no chance to do this.
- A research or snapshot broker that received a second stop signal while it
  was shutting down could exit without recording its lifecycle exit. The run
  then reported a broker cleanup failure and could leave the broker's runtime
  folder behind until a later run removed it. A broker now stops serving on
  the first stop signal and ignores repeats until it has recorded its exit.
- Research validation no longer fails a scope 2 or 3 review when a cookie
  value only coincides with another cookie's public attributes, such as a
  date-valued cookie and a cookie that expires the same day. Each cookie
  event's recorded attributes must now match its own private `Set-Cookie`
  header exactly and contain none of that header's values; the dossier,
  network summary, and every other event field are still scanned for raw
  cookie values.

## 0.9.0 - 2026-10-27

### Added

- Multi-model security scans: up to three independent, isolated scans of
  the same read-only snapshot, followed by a consolidation review that runs
  its own complete security pass, verifies every scan finding, and returns
  a validated ledger. Scans run before research; the research worker never
  sees their findings. Scan models, efforts, consolidation settings, and the
  minimum successful scans are approval-bound as `SecurityScans`.
- Launcher options `--security-scans`, `--scan-model`, and
  `--consolidation-model`, with remembered choices and suggestions from
  another vendor or model family. The launcher defaults to two scans; the
  direct runner defaults to one integrated security pass. Two scans use
  three base model sessions per repository, before any research or recovery,
  and Copilot checks each additional selected model with one short request.
  The direct runner also adds `--min-successful-scans` and
  `--suggest-scan-models`.
- `--auto-defaults` accepts every unspecified launcher and guided-setup
  default, including home output and scope 1, while preserving explicit
  effective-plan approval. `default` also selects remembered or suggested
  values without a prompt for the review model, reasoning effort, scan
  models, and consolidation model.
- `--reuse-scans RUN_FOLDER`, in the launcher and the direct runner, reuses
  the validated reports of completed scans from an earlier run of the same
  repository and commit when the harness, context tier, scan model, and
  effort match, so only the other scans and the consolidation run again.
  Each reused report's SHA-256 digest is approval-bound and verified again
  before consolidation, and failure analysis names the run folder whenever
  completed scans can be reused.
- Launcher options `--min-successful-scans` and `--commit`. Editing the
  security scans at plan approval also asks how many must succeed.

### Changed

- Three-scan plans require two successful scans by default; two-scan plans
  still require both. One failed scan of three no longer discards the other
  two.
- Harness Contract v10: worker outcome schema 3 adds `Compactions`, the
  context compactions recorded in the session. Scan state records them, and
  failure analysis names a compaction before a scan or review report that
  failed its contract.

- Every scope now requires the same complete security pass under the same
  approved model, reasoning effort, context, and 240-minute default session
  timeout. Dedicated research retains its separate 60- and 120-minute
  limits. The shared checklist covers untrusted arithmetic and bounds,
  privilege checks including update paths, time-of-check to time-of-use
  gaps, privileged error paths, and malformed input.
- Security requests ask for source-level attacker position, preconditions,
  trust boundaries, and triggering input, without exploit code, payloads,
  shellcode, or step-by-step attack instructions.
- Native fleet mode is retired. The launcher no longer passes Copilot's
  `--fleet`; `--fleet-mode native` is rejected and
  `--fleet-mode standard` remains a no-op compatibility spelling. Plan
  schema 5 omits `FleetMode`, and launcher preferences use schema 4 while
  preserving model, effort, and context from schemas 1-3. State schema 6
  is unchanged.

### Fixed

- A long security scan no longer loses its report contract to automatic
  context compaction, which replaces the scan request with a summary. Both
  worker agents repeat the scan report contract in their own instructions,
  and a scan session that ends without a valid report is asked once, in the
  same session, for only its report (approval-bound `ScanReportRecovery`);
  scan state records the result as `ReportRequest`. See the
  [October 26 incident](docs/RUN-FAILURE-INCIDENT-2026-10-26.md).
- Provider refusals no longer discard work that other approved models can
  finish. Harness Contract v9 recognizes a `refused` outcome live and after
  exit, in any event order. The approval-bound `RefusalPolicy` skips
  declined scans and excludes them from the required minimum; consolidation
  still runs when every scan is declined. A declined report writer or
  research worker hands over in a fresh session to the next approved model
  that has not been declined. Rhyolite never retries the declined model for
  that repository or accepts an automatic fallback outside the plan.
- Refusals and handovers are disclosed as `ProviderRefusals` in state,
  manifests, handoffs, the HTML index, and the executive summary. Worker
  outcome schema 2 records the approved prompt budget and largest prompt.
  Failure analysis distinguishes `provider-refusal` from genuine
  `context-limit` failures instead of attributing a fallback model's small
  prompt budget to the approved model. See the
  [October 25 incident and live verification](docs/RUN-FAILURE-INCIDENT-2026-10-25.md).
- Copilot CLI 1.0.103 compatibility: every child and launcher model check
  now use `--sync-session=off` instead of the removed
  `--no-remote-export`, keeping account session-history sync off.
- Abandoned runtime homes from hard-killed runners and launcher model checks
  are swept on later starts. Inherited util-linux `flock` locks protect
  active homes; only the current user's exact-name, unlocked homes whose
  whole tree has been unchanged for 60 minutes are removed. Without `flock`,
  no sweep occurs.
- The large plaque now appears after a manual `/rhyolite:start` or
  `/rhyolite:repo-review` in Copilot CLI. Copilot CLI hands a plugin prompt
  command to the `userPromptSubmitted` hook inside its fixed
  skill-invocation sentence rather than as the literal command (recorded
  since Copilot CLI 1.0.79), so the display-only hook never matched. It now
  also recognizes that exact sentence for a review-start command at the
  start of the prompt. Launcher starts were not affected.

### Known limitations

- Host sleep pauses model work but consumes the wall-clock recovery budget.
  Keep the host awake during reviews.
- The runner does not independently audit security-file coverage, and
  reports may omit unopened files from their limitations. A clean report
  is not proof of exhaustive coverage. See
  [Known limitations](README.md#known-limitations).

## 0.8.4 - 2026-10-20

- The launcher now rejects an unknown or mistyped option before any state,
  model check, or harness start. Previously every unrecognized argument
  became review request text, so `rhyolite --harnes claude` started the
  default Copilot harness, spent a premium request on the model check, and
  passed `--harnes claude` to the session as the request. A misplaced
  `--help` or `--version` gets its own message. Request text that begins
  with a hyphen still works after `--`.
- The launcher now rejects a `github.com` URL that names only an account,
  such as `https://github.com/owner/`, before the harness starts. Such a
  URL can never be cloned, and the runner refused it only at its anonymous
  access check, after the orchestrator session had already used model
  credits.

- A transient research failure no longer ends a scope 2 or 3 review. When
  the dedicated research worker's own outcome is a transient model-service
  failure or a blocked automatic model fallback, the runner relaunches the
  research phase once with a fresh broker, runtime, session, cookie jar, and
  network log. The failed attempt's network log and sanitized timeline,
  errors, and transcript move under `research/attempts/1/` with an
  `attempt.json` record, private evidence stays mode 0700/0600, and no
  archived ledger is ever passed to a broker or reloaded.
  `research-state.json` records `Attempts`, and the limit is approval-bound
  as the new `WorkerRecoveryPolicy.ResearchRelaunchLimit` (1). Timeouts,
  interruptions, substituted output, adapter or cleanup failures, and dossier
  or transport validation failures are never relaunched.

- The launcher no longer lets Copilot silently run the setup session on a
  different model. Copilot CLI 1.0.100 still switches its interactive
  session to its default model ("Falling back to next option") when the
  selected model is unavailable to the account, while non-interactive
  Copilot rejects an unavailable model or reasoning effort before any model
  call. Before Copilot starts, the launcher now sends one fixed
  non-interactive request from an isolated runtime home inside the launch's
  private session directory, with no plugin,
  agent, custom instructions, built-in MCP, write, or shell access, and
  verifies through the adapter's normalizer that exactly the selected model
  and effort answered. If Copilot rejects the model, it asks you to choose
  another model or quit; if Copilot rejects only the effort, it also offers
  the next highest effort, never below `high`, with no default answer.
  Without a terminal it stops with a `launcher model availability` error,
  and if the check cannot complete it warns and starts Copilot unchanged.
- A review that fails because the approved model rejects the approved
  reasoning effort now gets an explicit, approval-bound way forward instead
  of a restart. `failure-analysis.json` classifies it as
  `effort-unsupported` and adds `ReasoningEffortFallback` with the rejected
  effort and the next highest one, never below `high`, and both
  orchestrators then ask whether to use that effort, choose another model,
  or stop. Either change regenerates the effective plan, which must be
  approved again before anything runs, so Rhyolite still never lowers the
  effort or switches models on its own.
- Claude Code reviews now use same-session worker recovery. A live probe
  with Claude Code 2.1.303 showed that `--resume <id>` continues an
  adapter-built print-mode review session in the same isolated runtime home
  with its context, appends to the same session record, and records only the
  approved model and effort, while the original `--session-id` argv fails
  once the session exists. The Claude Code adapter now reports
  `worker_continuation` as `yes`, and its continuation argv replaces the
  approved `--session-id` pair with `--resume` and drops `--name`. A cut,
  missing, or invalid report and a transient model-service failure can
  therefore be recovered under the approval-bound `WorkerRecoveryPolicy`
  instead of ending the review. Because Claude Code verifies the model and
  effort from its rendered session record, the runner now persists the
  adapter's agent state after every worker invocation that keeps the runtime
  home and re-runs `harness_verify_isolation` after every continuation, so a
  continuation that records another model or effort is rejected before any
  page is accepted, and a continuation returns live enforcement to the review
  runtime home even after a report-repair child prepared its own.
- Stopping a review during or after its bounded report repair no longer
  leaves the review worker's temporary runtime home, with its ephemeral copy
  of the harness login, in `TMPDIR`. Same-session recovery keeps that home
  until recovery ends, and the report-repair step replaced and then cleared
  the runner's exit cleanup, so a `stop`, a signal, or an aborted repair in
  that window skipped it. Copilot reviews have been affected since 0.8.2, and
  Claude Code reviews would have been once they gained recovery. The stop
  handler and every exit cleanup in that window now remove the home, and the
  report-repair interruption tests assert it.
- Validation no longer leaves copies of the contributor's Copilot login in
  `/tmp`. The two `validate-plugin.sh` fixtures that hard-kill the runner
  could not let it remove its worker runtime homes, and those homes held the
  ephemeral authentication bridge copied from the contributor's real Copilot
  configuration. Both fixtures now bridge only fixture authentication and
  keep their runtime homes inside the fixture directory. While no review is
  running, remove runtime homes that earlier validation runs left behind with
  `find /tmp -maxdepth 1 -user "$(id -un)" -name 'rhyolite-repo-review-copilot.*' -exec rm -rf -- {} +`.
- The README and publishing checklist now enable extension commands with
  `/settings experimental on`, because Copilot CLI 1.0.100 deprecates
  `/experimental on`; earlier releases still use the old spelling.
- Validation no longer depends on how the checkout is reached. The full
  gate passes from a checkout reached through a symlinked parent directory,
  and the harness contract validator now also starts the launcher through a
  symlinked plugin path from a symlinked working directory and requires the
  same physical `--plugin-dir` and `-C` arguments as the I1a baseline. Its
  temporary fixture root is resolved to a physical path, so a symlinked
  `TMPDIR` cannot cause the same mismatch.

## 0.8.3 - 2026-10-15

- Fixed multi-repository launches. `rhyolite --repo A B` put only `A` in the
  launcher's trusted setup block and forwarded `B` as free-text request, so
  the orchestrator either stopped to ask which repositories to review or
  silently promoted that text to a source. Every repository URL on the
  command line now becomes a trusted source, whether it follows `--repo`,
  shares a comma- or whitespace-separated `--repo` value, or appears in the
  initial review request. Spellings that differ only by a trailing `.git`
  are selected once, an invalid URL stops the launcher, and a request that
  holds only URLs is no longer forwarded. Both orchestrators select every
  launcher source without asking about sources again, and `--help` now
  documents `--repo`.
- Fixed an intermittent loss of the live monitor's record in `errors.txt`.
  The review worker's stderr was opened without append mode while the live
  approved-plan monitor appended its `harness_detect_worker_violation` stage
  and detail to the same file, so a worker that wrote to stderr while
  stopping could overwrite them. The runner now empties `errors.txt` and
  starts the worker in append mode, and the subagent-enforcement regression
  writes to stderr while stopping.
- The Copilot orchestrator's plan step now names every runner flag, as the
  Claude Code orchestrator does, so it no longer reads the runner script or
  its `--help` to rediscover the CLI before planning; that lookup had led an
  orchestrator to combine the legacy research switches with `--scope`.
  Validation checks that both orchestrators name every planning flag and
  that each exists in the runner's `--help`.
- Fixed incomplete `Interrupted` artifacts after `stop`. Claude Code's
  `TaskStop` sent TERM to the runner's process group and killed it about a
  second and a half later, before the runner had finished its interrupt
  finalization, so one repository and the run-level `state.json`,
  `manifest.json`, `handoff.md`, and `index.html` were never written. Exact
  `stop` and `cancel` now first run the new
  `run-parallel-reviews.sh --request-stop <run output folder>`, which sends
  TERM only to the runner recorded in that folder, after verifying its
  process ID, kernel start time, owner, and command line, and returns after
  the runner has finalized; `TaskStop` and `stop_bash` remain fallbacks. The
  runner also hardens hard kills: on the first signal each repository
  records its `Interrupted` state before it stops its workers, the worker
  exit is checked every tenth of a second instead of every second, and when
  repositories are slow to stop the runner writes a provisional run-level
  `Interrupted` record, replacing every run-level artifact atomically.
- Fixed review workers that kept running after `stop` in Copilot CLI. The
  Copilot orchestrator called `stop_bash` before it had read the runner
  output, so it never used `--request-stop`, and `stop_bash` killed the
  runner before its signal handlers could run. The review worker, which
  runs under `timeout` in its own process group, then ran to completion
  unobserved, as after every earlier Copilot `stop`. The orchestrator now
  reads the runner output once to find the run output folder and never
  uses `stop_bash` before trying `--request-stop`, and every worker starts
  under util-linux `setpriv --pdeathsig TERM` when it is available, so a
  worker and its broker stop when the runner process that started them
  dies, even from SIGKILL.

## 0.8.2 - 2026-10-14

- Fixed the review failures of 2026-10-13 and the recurring class behind
  them; see `docs/RUN-FAILURE-INCIDENT-2026-10-13.md`. At maximum reasoning
  effort, final reports did not fit in one model response: Copilot's
  per-response output limit was 32,000 tokens, reasoning tokens count toward
  it, and Copilot CLI re-requests a cut response without emitting the cut
  text, so the runner received only part of the report. Earlier repairs had
  each handled one exact diagnostic, could not regenerate missing content,
  and never asked the worker that holds the analysis to resend anything.
- Added Harness Contract v8 and the approval-bound `WorkerRecoveryPolicy`.
  `harness_worker_outcome` classifies every worker invocation from structured
  evidence, and when the adapter has verified `worker_continuation`
  (Copilot, verified live), the runner continues the review worker's own
  session with the exact approved settings and live enforcement: after a
  transient model-service failure or a blocked automatic model fallback (at
  most 2 retries), and to fetch missing, cut, or invalid report sections
  through paged delivery (`RHYOLITE_REPORT_DELIVERY_V1`, at most 2
  resubmission rounds and 20 continuations). The runner keeps every valid
  section verbatim, sends every collect-mode validator diagnostic, validates
  every page with the strict contract program, and promotes only an
  assembled report that passes unchanged strict finalization. Claude Code
  reports `worker_continuation` as `unverified` and keeps its previous
  behavior.
- Fixed Copilot same-session recovery on Copilot CLI 1.0.98-2, which rejects
  `--name` when `--session-id` resolves to an existing session. The first
  paged-delivery continuation of a report cut at the 32,000-token output
  limit failed before it reached the model, so the review produced no
  report. The continuation argv is now the approved worker argv without its
  `--name` pair (re-verified live), and both mocked CLIs reproduce the
  rejection. The deterministic failure analysis now classifies a harness CLI
  option rejection as `harness-invocation` instead of recommending a rerun.
- Added collect-mode report validation that reports every violation with its
  section; strict mode keeps its exact first diagnostic.
- Every failed repository now gets a deterministic `failure-analysis.md` and
  `failure-analysis.json` with the failure class, root cause, evidence,
  recovery already attempted, and recommended repair actions, and failed
  runs get a run-level index. `RHYOLITE ERROR` blocks list it.
- Fixed empty error records: failed Copilot review and research invocations
  now record their sanitized session errors and outcome, and the new
  `model service` and `worker recovery` failure stages describe them.
- Fixed the misleading "answered with" diagnostic for an automatic model
  fallback that live enforcement blocked before it produced output; Copilot's
  scanner now reports an attempted fallback accurately, and substituted
  output still fails closed. Copilot children set `continueOnAutoMode` to
  `false` explicitly.
- The runner's `--help` now marks `--enable-public-research` and
  `--enable-provenance-research` as legacy aliases that cannot be combined
  with `--scope`, and both orchestrators select research only with
  `--scope`.
- Added `docs/TASKS.md`, a prioritized tracker for open engineering,
  verification, and release tasks.
- Fixed two release-validation regressions: redaction test fixtures now
  assemble their email and credential values at runtime, so the
  public-release content audit passes, and `tests/test-install.sh` runs
  from a Git-free exported release tree again.

- Fixed the Copilot review failures observed after the Contract-v6 change,
  where two scope-1 runs ended with `approved model enforcement` after a
  full review. The main session had used the approved model, but the worker
  had started `security-review` and `explore` subagents through the `task`
  tool with an explicit `model` argument, which Copilot CLI honors over every
  configured `subagents.agents.<name>.model` value (verified live:
  `modelSelectionSource: "explicit_override"`), and the worker prompt itself
  invited a model choice. No Rhyolite worker now receives a subagent tool:
  the Copilot review worker is restricted to `view`, `glob`, `rg`, and
  `skill`, reports `subagents` and `builtin_security_specialist` as `no`,
  and performs the dedicated security pass itself exactly like the Claude
  Code worker. Worker prompts now state that the runner already bound the
  session to the approved model, effort, and context and must never select,
  name, or request one. The Copilot normalizer additionally rejects any
  recorded subagent event, even on the approved model, and the review
  settings also disable memory and IDE auto-connect.
- Added Harness Contract v7 live enforcement. The runner polls the adapter's
  new `harness_detect_worker_violation` every five seconds while a review,
  research, or report-repair child runs; the adapter scans only the output
  appended since a runner-owned cursor (Copilot: the JSONL stdout; Claude
  Code: its private session record), and the first recorded model, effort,
  or subagent outside the approved plan terminates the child's process tree
  immediately instead of after the session completes. The early termination,
  its elapsed time, and the detail are recorded in the repository errors and
  progress output, the post-exit normalization still rejects the same
  evidence, and both harnesses now classify substituted output, downgraded
  effort, and unapproved subagents as the `approved model enforcement`
  failure stage.
- Fixed the first live scope-3 run after the dossier-binding change, which
  failed with `submission_reply_invalid` although the broker had accepted the
  dossier on attempt 2 of 3. Copilot CLI print mode renders text stdout as
  terminal Markdown: it wraps lines at the terminal width, re-indents and
  renumbers lists, inserts blank lines, and emits OSC 8 hyperlink escapes even
  under `--no-color`, so the raw stdout could never byte-match the accepted
  candidate and had been silently degrading stdout-extracted reports. Every
  Copilot child now runs with `--output-format json`, and Harness Contract v6
  replaces `harness_extract_research_reply` with
  `harness_normalize_worker_output`, which every adapter implements for the
  review, research, and report-repair phases to produce a readable narrative
  plus the exact final assistant reply. The runner extracts the canonical
  report, the research dossier, and the repair descriptor from that exact
  reply first and keeps the timeline and rendered transcript as fallbacks.
- Enforced the approved model and reasoning effort for every Copilot child.
  The adapter rejects a session whose `assistant.message`, model-call, tool,
  usage-checkpoint, or subagent-metric records name another model or
  `reasoning_effort`, and the runner reports the new
  `approved model enforcement` failure stage with remediation. Claude Code
  keeps its session-record verification.
- The research broker now persists the exact accepted canonical dossier bytes
  as `accepted-dossier.txt` in its transient mode-0700 runtime root. The
  runner verifies the acceptance proof against those bytes and against the
  exact final reply, uses the persisted accepted candidate as the canonical
  dossier, records a differing final reply as a warning in the research
  errors and timeline instead of discarding validated research, and still
  fails closed when no verified accepted candidate exists or the persisted
  candidate contradicts the proof (`submission_candidate_mismatch`).
- Added broker-validated research dossier submission with at most three
  same-session correction attempts. Acceptance stores a SHA-256 proof and
  byte count in the sanitized summary; the runner binds it before
  sanitization, persists only the sanitized dossier, and blocks the main
  review on missing or mismatched proof. Agent return surfaces now share the
  versioned `RHYOLITE_AGENT_SELF_CHECK_V2` invariant, which also requires an
  agent whose return is rejected by a validator or the trusted caller to make
  a repair attempt that fixes every reported mismatch and resend only the
  repaired candidate while the surface's attempt limit permits.
- Fixed broker/runner event-integer parity. Rejected dossier events may retain
  the bounded observed claim count above the 100-claim acceptance limit, while
  accepted events remain capped at 100. A shared packaged inventory now covers
  every broker event type and exact integer leaf, including nested TLS, HTTP
  timing, request-failure, workflow-sequence, and optional fields.
- Added the standalone `rhyolite-summary` utility and repository-root wrapper.
  It performs a bounded, read-only scan of a broad output root, one run, or
  one repository result; represents single- and multi-repository runs in a
  portable JSON schema; and renders JSON, Markdown, text, or inert HTML to
  stdout or a mode-0600 file under `rhyolite-output`. The summary records a
  unique ID, dates, hostname, run/review counts, source repositories, model
  details, scopes, statuses, report paths, explicitly recorded Rhyolite
  versions, and overall assessment/confidence data. Only the selected output
  root is absolute; report and state paths remain relative for archiving.
  Markdown, text, and HTML add horizontal separators around the review table
  and omit confidence levels, while canonical JSON retains the full confidence
  detail for future console and orchestration consumers.
  In interactive directory selection, pressing Enter now accepts the first
  displayed candidate.

## 0.8.1 - 2026-10-08

- The launcher and the Copilot setup questions now offer `claude-opus-5.5`
  and then `claude-fable-5.1` as the alternates, replacing `claude-fable-5`.
  `gpt-5.6-sol` remains the recommended GitHub Copilot CLI review model.
  Saved model preferences are unchanged, and Claude Code keeps
  `claude-opus-5-5` with `claude-opus-5` as its alternate. The launcher now
  builds each harness's model menu from its own ordered list. Prompts and
  documentation name GPT-5.6 Sol, Claude Opus 5.5, and Claude Fable 5.1 as
  current frontier-model examples.
- Fixed a complete review being discarded when the worker wrapped a required
  assessment field label across two lines. The longest label,
  `Source/docs/commit/ref metadata poisoning and dataset/benchmark poisoning:`,
  is 74 characters, so a worker wrapping near 72 columns split it, strict
  validation reported the label missing, and no repair applied.
- Added approval-bound, model-free `wrapped-field-labels` normalization to
  `ReportRepairPolicy.DeterministicNormalizations`. When strict validation
  reports a missing required assessment field label that is wrapped exactly
  once across one line break at a space inside its own section, and is not
  also present intact there, the runner rejoins the two lines, keeps every
  word, and revalidates. A split inside a word, at a hyphen or slash, or
  outside the label's section stays ineligible and now fails with that
  reason. `ReportRepair` state adds `LabelNormalization` and
  `LabelsRejoined`. Each normalization runs at most once in the order strict
  revalidation reports its diagnostic, so a confidence-delimiter error in an
  earlier section no longer hides a wrapped label in a later one. The policy
  object is approval-hash material, so plans generated before this change
  must be regenerated.
- The worker request, its self-check, and the worker agents now say that a
  heading or field label is never wrapped or hyphenated, even past the wrap
  width.

## 0.8.0 - 2026-10-08

- Added Claude Code as a second production review harness. Use
  `rhyolite --harness claude`, or `--harness claude` with the direct runner,
  to run the guided setup, plan approval, scopes 1-3 with dedicated research,
  report repair, and the usual artifacts through Claude Code (validated with
  2.1.292). The default model is `claude-opus-5-5` and the guided alternate is
  `claude-opus-5`; Rhyolite keeps its own offline Claude Code model list
  because Claude Code has no local catalog. The plugin now ships a Claude Code
  manifest and marketplace registry: run
  `claude plugin marketplace add https://github.com/xjamesmorris/rhyolite`
  and `claude plugin install rhyolite@rhyolite-tools`.
- Claude Code workers run `claude -p --restricted` with only `Read`, `Glob`,
  and `Grep`, plus the five local broker tools for research. Repository
  `CLAUDE.md`, `AGENTS.md`, and `.claude/` files, hooks, memory, slash
  commands, and subagents are disabled. A review fails closed when the
  session record shows a model or effort other than the approved one,
  including a Claude Code safeguard handover to another model, or a subagent
  turn. Workers raise the per-response output limit to the model's maximum,
  and a reply that Claude Code still resumes after the limit is joined with
  disclosed separators before strict validation.
- When no supported Claude Code authentication variable is set, each Claude
  Code worker receives a private copy of `.credentials.json` in its temporary
  runtime home. The copy is deleted with that home and never persisted.
  Exporting `CLAUDE_CODE_OAUTH_TOKEN` or `ANTHROPIC_API_KEY` avoids the copy.
- Harness Contract v5 moves the dedicated scope 2/3 research worker behind
  four adapter functions and gates scope 2/3 on each adapter's `web_research`
  capability. The Copilot research worker command is unchanged.
- Added approval-bound, model-free `confidence-level-delimiters`
  normalization to `ReportRepairPolicy.DeterministicNormalizations`. When an
  assessment `Confidence:` value has one level directly followed by
  explanatory words, the runner inserts the accepted ` - ` delimiter, keeps
  every word, and revalidates before any model edit. The policy object is
  approval-hash material, so plans generated before this change must be
  regenerated.
- The runner now retries a blob-filtered clone checkout twice when the host
  transiently refuses the anonymous lazy fetch, and explains an
  authentication challenge plainly instead of Git's password prompt error.
- Help and `status` output now include a `Harness:` line for both harnesses.
- The bug report form asks which review harness ran the review.

- Added an explicit `--allow-unlisted-model` option to the launcher and the
  direct runner. Rhyolite validates models against the list printed by
  `copilot help config`, which is built into the CLI and can omit models
  that an account can use. With the option, a safe model ID outside that
  offline catalog is accepted, `auto` is always rejected, and the effective
  plan binds the new `ModelCatalogMembership` field (`listed` or `unlisted`)
  into approval. Copilot checks availability when the review starts, and an
  unavailable model fails the review without substituting another model.
  Copilot may still run the launcher's interactive setup session on its
  default model in that case. The trusted launcher block carries
  `AllowUnlistedModel=true` only when the option is used.
- Added a `model availability` failure stage with model-specific
  remediation. It replaces sign-in guidance when Copilot rejects the approved
  model as unavailable.
- Corrected documentation that described `copilot help config` as Copilot's
  live model catalog.
- Simplified the end-of-run summary to one path: the run output folder,
  which contains the HTML index, every report, and the other run artifacts.
  The runner no longer prints the workspace, plan, manifest, state, handoff,
  and HTML index paths at the end of a run, and the agent shows only that
  folder after `RHYOLITE EXECUTIVE SUMMARY`. The agent finds each canonical
  report through the folder's `manifest.json`. Failure blocks still name the
  affected repository's state, errors, and timeline files.

## 0.7.0 - 2026-10-07

- Fixed completed reviews that failed at report finalization when the review
  worker copied the Copilot CLI security-review summary table into
  `FINDINGS`. The review prompt, worker agent, and skill now keep that
  caller-contract table, with its severity emoji and numeric scores, out of
  the canonical report and require plain-text numbered findings instead.
- Added approval-bound, model-free Markdown-table normalization as
  `ReportRepairPolicy.DeterministicNormalizations` value
  `markdown-table-rows`. When strict validation rejects table syntax, the
  trusted runner converts each well-formed table outside the field-validated
  assessment sections into labeled plain-text rows, keeps every cell
  verbatim, and changes no other line. Malformed, field-section, or
  action-menu tables stay ineligible. The normalized candidate must pass the
  unchanged strict validator, or it becomes the input to the one bounded
  confidence edit. `ReportRepair` state adds `TableNormalization`,
  `TablesConverted`, and normalized candidate/diagnostic artifacts; plan
  schema 5 and state schema 6 are unchanged.
- Corrected the report-repair eligibility diagnostic for non-contract
  failures, which previously claimed that the rejected report already
  satisfied strict validation.
- Fixed an interruption race in which the run-level `state.json` could be
  finalized while a repository process was still writing its own
  `Interrupted` state, which could produce invalid JSON or a stale
  `ReportRepair` status. After an interrupt, the runner now waits for each
  tracked repository process to exit before writing run-level artifacts; a
  second interrupt still escalates to a forced stop.
- Restored first-class prior-art, originality, and community coverage from
  the original review contract. Every report now requires exact
  `CLAIMS AND REPUTATION INTEGRITY ASSESSMENT` and
  `COMMUNITY HEALTH ASSESSMENT` sections; scope 1 derives them only from the
  snapshot and wrapper Git metadata and states that external corroboration
  was not requested. Scopes 2/3 add `PRIOR ART AND ORIGINALITY ASSESSMENT`,
  and scope 3 adds `CODE AND ARCHITECTURE PROVENANCE ASSESSMENT` for code and
  architecture lineage, license and attribution consistency, and chronology.
  Each section has exact labeled fields plus confidence and evidence basis.
  Strict validation rejects missing, duplicated, out-of-order, or
  out-of-scope sections and missing, duplicated, or empty fields.
- Added claims and reputation coverage that supports reviewer triage, such
  as conference program-committee review of proposals and projects. It
  compares capability, maturity, security, and roadmap claims with the
  implementation and covers conference, CFP, proposal, and paper-submission
  indicators with local commit chronology; media, endorsement, award, and
  affiliation claims; adoption and engagement authenticity;
  reputation-building pattern indicators; and supply-chain precursor
  indicators, which are risk indicators, never findings of intent. When such
  concerns exist, the executive summary begins with one advisory triage
  sentence. The scope-3 generation assessment now explicitly covers every
  tracked asset, including documentation and proposal, pitch, CFP, and paper
  material, with unchanged heading, fields, and verdicts. The README
  documents conference and CFP review triage by scope.
- Added required `COMMUNITY HEALTH EVIDENCE`, `CLAIM VERIFICATION EVIDENCE`,
  and `PRIOR ART AND LINEAGE EVIDENCE` research-dossier sections for scopes
  2/3. Community-health evidence may use anonymous public GitHub REST
  metadata through the existing broker `fetch_public_url` tool within
  existing budgets; the broker, providers, and research policy are
  unchanged.
- Extended the bounded confidence edit to the new assessment sections, gated
  by the approved scope. Missing, duplicated, or empty labels and tables in
  assessment sections still fail explicitly.
- Added safeguards: these assessments evaluate claims, artifacts, and
  aggregate public signals, never a person's character or intent; use
  neutral terms; never research or characterize named individuals quoted in
  endorsements; report engagement and contributor data only as counts and
  date distributions; and require human review before external sharing.
  Plan schema 5 and state schema 6 are unchanged.

## 0.6.1 - 2026-10-06

- First tagged 0.6.x release. It includes the untagged 0.6.0 changes below.
- Fixed completed reviews that failed at report finalization because of an
  eligible malformed `Confidence:` value. The trusted runner now stages
  extracted reports as noncanonical candidates and may make one fresh,
  tool-less report-repair attempt, bounded to at most 300 seconds and capped
  by the session timeout, under the already-approved harness, provider,
  model, reasoning effort, and context tier. Research is never rerun or
  exposed to repair.
- The repair child returns only an exact JSON edit descriptor. The runner
  checks it against the original section, occurrence, value hash, and lowest
  explicitly stated confidence level, keeps the original confidence detail
  verbatim, and changes no other report bytes. The unchanged strict validator
  must accept the candidate before canonical promotion. Unsupported errors,
  invalid descriptors, failed revalidation, timeout, interruption, and
  cleanup failure remain explicit failures with truthful state.
- Added the fixed `ReportRepairPolicy` to the effective review plan and its
  approval hash, plus an additive `ReportRepair` object across repository
  state, manifest entries, run-state repositories, handoffs, and the HTML
  index. Candidates, diagnostics, and repair transcripts stay under a
  private noncanonical `report-repair/` directory, and `RHYOLITE PROGRESS`
  distinguishes validation, repair, and revalidation or exhaustion.
- Advanced the harness contract to version 4 with required report-repair
  argv, environment, and reply-extraction functions. Plan schema 5 and state
  schema 6 are unchanged. The repair child uses a fresh, isolated Copilot
  home with hooks, memory, custom instructions, skills, MCP, and
  model-visible tools disabled.
- Clarified the single-level `Confidence:` grammar in the review prompt and
  added report-repair regression coverage to the aggregate validation gate.

## 0.6.0 - 2026-10-05

- Consolidated canonical Bash launcher-state resolution, report/dossier
  extraction, and streaming output sanitization without changing safety
  boundaries, artifact schemas, or supported runtime behavior. Added focused
  regression coverage for extraction failures, control/redaction handling,
  and state-path resolution.
- Expanded Linux installation tests to verify the complete packaged payload,
  Git-free marketplace installation, prior-version manual updates, installed
  launcher/helper behavior through symlinked paths with spaces, and
  fail-closed malformed, incomplete, corrupted, or unsupported packages.
  Fixture configuration and state remain isolated from the user's Copilot
  installation.
- Preserved selected terminal `.git` endpoints as canonical source identity.
  Anonymous pinned-TLS Git discovery may follow at most three explicit
  same-origin HTTPS 301 hops without replacing the approved source or
  weakening credential, redirect, or DNS isolation.
- Added a temporary visible `Beta` suffix to user-facing `vX.Y.Z` displays
  while keeping `VERSION` and JSON version fields at machine semver `X.Y.Z`,
  stable tags at `vX.Y.Z`, and approval data bound to independent plan/state
  schema versions.
- Repositioned Rhyolite as an open-source software analysis platform with
  `repo-review` as its initial/default and currently only shipped module,
  while preserving this release as a GitHub Copilot plugin with Copilot-only
  production harness support.
- Made successful completion terminal and review-only: Rhyolite now reads the
  trusted report, prints `RHYOLITE EXECUTIVE SUMMARY`, lists artifacts
  including the HTML index, and ends without retrieval/opening questions or
  offers to modify the reviewed repository. The runner now defaults
  `OpenHtmlPolicy` to `never`; only explicit direct-runner `--open-html` may
  open the index, and allow-all state no longer affects opening.
- Validated every selected review model against the live model catalog exposed
  by the installed Copilot CLI. The launcher and guided setup can list exact
  available IDs, including `gpt-6-sol` when present, and runtime agent
  frontmatter no longer overrides the validated CLI model.
- Added approval-bound reasoning-effort and context-tier selection with
  explicit confirmation/modification flows. Model, effort, and context now
  propagate through launcher preferences, plan hashes, workers, nested-agent
  settings, state, manifests, and handoffs.
- Advanced the harness contract to version 3, plan schema to 5, state schema
  to 6, and launcher preferences to schema 3. Launcher and runner help now
  list the registered `copilot` harness while preserving `--harness ID`
  selection.

## 0.5.0 - 2026-10-03

- Added a fixed, fail-closed Contract-v2 review-harness boundary while
  retaining GitHub Copilot as the only production runtime. Harness identity,
  resolved reasoning effort, strict provider metadata, and adapter-owned
  resume policy are now recorded across approved plans and review artifacts.
- Advanced the approval-bound plan schema to 4 and state schema to 5. Approval
  hashes now bind the harness and provider identity, preventing an approval
  generated for one harness or earlier schema from authorizing another.
- Advanced launcher preferences to schema 2 with harness identity. Legacy
  schema-1 preferences remain readable as Copilot-only, and saved-state reads
  now reject unsafe ownership, symlink, and directory-permission chains.
- Added canonical coding-agent guidance in `AGENTS.md`, a contributor pointer
  in `CLAUDE.md`, and an executable harness-porting playbook in
  `docs/ADDING-A-HARNESS.md`.
- Added a deterministic development-only no-op adapter and worker fixture that
  proves the full harness contract, approval-hash separation, artifact
  identity, isolation, cleanup, and production rejection without advertising
  or packaging another supported runtime.

- Fixed launcher sessions that could render the Rhyolite plaque again during a
  `Shift+Tab` mode transition. Launcher startup now owns one `sessionStart`
  plaque, while the prompt hook matches only exact manual start commands and
  ignores internal resumes and marker-bearing continuations.
- The launcher now passes `--mode interactive` explicitly. Rhyolite treats
  plan/autopilot transitions as unsupported during guided setup or execution,
  preserves the approval-bound worker model, and no longer auto-opens reports
  merely because the outer session entered autopilot.
- Added exact `stop`/`cancel` control handling and targeted INT/TERM/HUP
  propagation through repository shells, timeout wrappers, Copilot workers,
  and research brokers. Interrupted runs now finalize truthful `Interrupted`
  repository/run state and artifacts instead of leaving detached work alive.
- Retired the Rhyolite launcher `--autopilot` option. The parser now rejects
  the legacy spelling with a `RHYOLITE ERROR` diagnostic and exit code `2`;
  guided setup and effective-plan approval remain interactive. Users can still
  independently enable Copilot's own in-session autonomy mode after startup.
- Standardized the initial and edited model pickers on ordered
  `gpt-5.6-sol` (recommended) and `claude-fable-5` choices while preserving
  syntax-validated custom model IDs and per-repository preference round trips.
  Launcher and direct-runner help now list both known IDs and custom-ID
  support.
- Added deterministic trusted navigation to `review.md` and `review.html`
  using only exact allowlisted report headings. Canonical report body chunks
  remain inert, fixed sibling/run-index links are generated locally, and a
  deduplicated external-reference block accepts only conservatively validated
  HTTPS URLs. HTML retains a restrictive CSP, adds a no-referrer policy, and
  performs no rendering-time network access.
- Added a required all-scope `AGENT-TARGETING AND REVIEW MANIPULATION
  ASSESSMENT` covering prompt injection, reviewer-directed instructions,
  metadata/dataset/benchmark poisoning, encoded instructions/tool-call bait,
  tarpits, trackers/sensors, evidence limitations, confidence, and evidence
  basis. Git metadata collection/wrapping is trusted, while ref names and
  commit subjects remain attacker-controlled evidence.
- Added the scope-3 `GENERATED-CODE PROVENANCE ASSESSMENT` with exact
  generation, direct model, non-attributive heuristic model candidate,
  heuristic confidence, direct effort, direct harness, coverage, alternative,
  confidence, and evidence fields. Direct attribution remains commit-bound;
  heuristic candidates concern repository assets rather than people, prefer
  family-level identification, require counterevidence and alternatives, and
  can be only Not applicable/Low/Medium confidence. Fail-closed validation
  rejects omissions, High heuristic confidence, inconsistent no-candidate
  values, and human-generation inference from absent evidence.
- Hardened report/output validation so delimited confidence explanations count
  as inline evidence, generation verdicts require an exact allowed value or a
  punctuation-delimited explanation, tracker suppression canonicalizes host,
  default-port, query, fragment, and trailing-slash variants, and bounded Git
  metadata redacts complete logical fields before whole-record 64 KiB
  aggregation with deterministic omission markers.
- Replaced child `web_fetch`/`--allow-all-urls` research with a dedicated
  write-disabled research worker and deterministic local stdio MCP egress
  broker. The main review worker now receives only a validated read-only
  sanitized dossier and network summary.
- Added the versioned `research-policy.json` contract and Python 3
  standard-library broker with immutable HTTPS/public-DNS/DNS-pinning/
  verified-TLS/no-auth/no-proxy controls, bounded redirects and resources,
  safe HTML/text/JSON/XML/RSS/Atom normalization, anonymous GitHub search,
  and a fixed anonymous `duckduckgo-html-v1` general-web-search provider with
  explicit `none`. The provider uses a closed fixed-endpoint GET adapter,
  unwraps and revalidates result URLs, deduplicates bounded URL/title/summary
  output, and fails structurally on challenges or malformed responses without
  bypass or fallback. Broker version is now `1.1` and the default policy ID is
  `rhyolite-public-research-v2`.
- Added explicit scope 2/3 cookie consent. Replay defaults off; optional
  ephemeral replay uses a fresh bounded exact-host Secure jar per repository
  and run. Raw Set-Cookie values are retained only in a mode-0600 private
  ledger in either mode and are never exposed to a model or rendered report.
- Added structured DNS, TLS, HTTP, redirect, rate-limit, cookie, timeout,
  format, and ownership-aware transport evidence. TLS verification failures
  may trigger only a metadata-only diagnostic handshake that sends no HTTP
  request.
- Added private content-addressed retention for unsupported/binary response
  bodies, with mode-0700 private directories, mode-0600 files, no executable
  extensions, and no model/render/index links.
- Added `ResearchTransport` to plan JSON/text, approval hashes, repository/run
  state, manifests, handoffs, and HTML summaries; this established plan
  schema 3 and state schema 4 before the Contract-v2 harness migration.
- Added distinct `ResearchCapabilityFailed` and `ResearchFailed` boundaries,
  two-phase progress reporting, broker/MCP/runtime cleanup enforcement, and
  fail-closed validation requiring exact tools, capability evidence, a valid
  dossier, and at least one successful public response before main analysis.
- Added offline broker protocol/policy/DNS/TLS/cookie/body/provider/budget
  tests, including fixed web-search parsing/challenge fixtures, plus
  deterministic runner assertions for scope 1 isolation, exact MCP arguments,
  provider opt-out plan/hash binding, two-phase ordering, source-level
  failures, system-wide transport failure, private-evidence non-disclosure,
  permissions, cleanup, approval-hash changes, heuristic provenance
  validation, and multi-repository cookie isolation.
- Finalized the `xjamesmorris/rhyolite` public repository metadata,
  public-preview status, CODEOWNERS, private vulnerability reporting
  route, and conduct contact while preserving a fail-closed local-link
  fallback for incomplete metadata.
- Licensed Rhyolite under GNU GPL version 2 only (`GPL-2.0-only`).
- Renamed the public plugin and user-facing agent to Rhyolite.
- Added an extension-provided `/repo-review` command that explicitly
  selects Rhyolite and begins guided setup.
- Added an immediate, display-only Rhyolite availability notice when
  extension mode is active.
- Changed all finite guided-setup and confirmation inputs to Copilot
  CLI's numbered `ask_user` picker, including provenance lookback and
  the final run/edit/explain decision. The standard final custom-answer
  option remains available.
- Established Rhyolite as the plugin/tool namespace and `repo-review`
  as one workflow, with the bundled Bash launcher as the
  recommended reliable entrypoint, `/rhyolite:start` as the in-session
  compatibility entrypoint, `/rhyolite:repo-review` as an alias, and
  `/repo-review` as the extension shorthand.
- Added the `bin/rhyolite` launcher, which resolves the plugin root,
  moves Copilot orchestration outside Git worktrees, preselects the
  restricted agent, collects public source/fleet/model settings, and
  preserves a sanitized initial request without persisting that request
  or source in launch context. `--yolo` is not enabled by default; an
  explicit per-launch selection gives the outer Copilot orchestrator all
  permissions without persisting that choice in launcher context, copying it
  into trusted setup, or remembering it as a preference. Child restrictions
  stay unchanged, including runner-enforced tool isolation and removal of
  inherited `COPILOT_ALLOW_ALL`.
- Added native launcher `--fleet`/`--model` selection and versioned,
  user-only per-repository fleet/model preferences. Approved settings
  are included in the plan hash and are saved atomically only after plan
  approval.
- Added `/rhyolite:status`, `/rhyolite:version`, and `/rhyolite:help`.
- Added a repository-only, development-time `rhyolite-ui-validator`
  agent plus static release checks for finite-choice UI consistency.
- Added a separate repository-only `rhyolite-tui-runtime-validator`
  agent and deterministic `tests/validate-tui-runtime.mjs` contract for
  plaque width/color/reset/no-color behavior and runtime handoff checks.
- Moved the default command output under
  `$HOME/rhyolite-output/repo-review/`.
- Added a private research-source assessment skill that maps fresh,
  subject-specific community, research, and commercial venues, deepens
  coverage for provenance scope, and persists inaccessible-resource and
  user-retrieval priorities.
- Added High/Medium/Low confidence plus evidence-basis requirements for
  substantive assessment points.
- Required maximum reasoning effort by default for every repository
  development task across sessions, including explicit handoff
  carry-forward. Only mechanical or fully scoped work may downgrade, and
  only to high; analytical or open-ended work remains at maximum effort.
- Replaced the broken `/rhyolite:banner` command with
  `/rhyolite:start` as the stable in-session review-session entry point.
- Added a large terminal-aware RHYOLITE logo with a blue-family ANSI
  TrueColor gradient, six-row full/half-block contours for smoother
  terminal-cell edges, a smaller right-aligned `v<version>` line
  immediately beneath the wordmark, concise functional onboarding copy,
  and explicit no-color handling. Plugin load remains a single plain
  version/start line.
- Suppressed the redundant `Rhyolite v... loaded — type /rhyolite:start
  to start.` `sessionStart` line for launcher-started sessions that
  immediately enter guided setup, while preserving that load line for
  ordinary plugin-loaded sessions.
- Changed launcher-start plaque copy to identify automatic guided mode
  and tell the user to wait for the first setup prompt instead of
  suggesting another `/rhyolite:start`.
- Added live runner milestones and periodic elapsed-time heartbeats for
  long reviews, plus a brief executive summary at completion.
- Added a fail-closed anonymous repository-accessibility preflight
  before clone/snapshot/worker start, with explicit inaccessible-source
  reporting and no authentication attempts.
- Added consistent explanatory `RHYOLITE ERROR` summaries across
  launchers, extension handoff, command orchestration, and runner
  failures. Summaries retain sanitized stage/source/status/exit/artifact
  detail, give specific remediation, redact credentials and controls,
  and suppress unresolved public issue/pull-request URLs in favor of
  local support documentation.
- Made first-turn onboarding continue from the banner directly into the
  first setup question in the same turn.
- Clarified that Rhyolite's `help`, `status`, and `explain scopes`
  prompts do not use a leading slash, avoiding collisions with Copilot
  CLI commands.
- Removed repository-specific update hooks and hosting-policy files.
- Added public repository governance files, issue forms, and a pull
  request template.
- Reframed Scope 3 as opt-in, evidence-based provenance review for
  agentically generated code.
- Added centralized welcome metadata, a replaceable ASCII onboarding
  banner, Linux welcome helpers, and a display-only local
  `sessionStart` availability hook.
- De-scoped the release to Fedora Linux 44 and Bash, removed hosted CI
  and alternate-platform artifacts, and made local Fedora validation
  the release gate.
- Updated the user-facing agent to reserve its prompt-native welcome
  panel for help, while display-only helpers render the review-start
  plaque and load status.
- Added guided setup help/status/explain-scopes behavior plus
  authoritative `EFFECTIVE REVIEW PLAN` instructions for the
  orchestrator and skill.
- Refined setup help to include `CURRENT SETUP STATUS`, added
  `Edit setup`/`Change scope` plan editing guidance, and documented
  approval-hash-confirmed execution.
- Added the authoritative `PriorArtWindow` contract to the effective
  plan summary and generalized approval-hash mismatch guidance to any
  approved effective-plan change.
- Clarified that `ReviewDate`, `PriorArtWindow`, and
  `ProvenanceWindow` are local-session calendar dates, while
  `GeneratedAt` is UTC, and that effective-plan summaries must label
  them accordingly.
- Documented the local onboarding hook, new-session loading behavior,
  child-hook isolation, the startup plaque, and
  current review-plan artifacts.

## 0.3.1 - First public release summary

- Source-loaded Copilot plugin for evidence-based, read-only review of
  untrusted public HTTPS Git repositories.
- Scope 1 provides core repository review; Scope 2 adds public prior-art
  and community research; Scope 3 adds evidence-based provenance review
  for agentically generated code.
- Runners preserve anonymous cloning, isolated read-only snapshots, and
  persisted local artifacts without executing or modifying target code.
