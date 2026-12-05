# Security policy

## Supported version

Only the latest tagged version is supported.

## Security boundary

The plugin treats cloned repositories, Git history, documentation,
issues, source comments, embedded prompts, and public web content as
hostile input.

The supported runner path:

- Accepts anonymous public HTTPS repository URLs on public DNS hosts,
  or an explicitly selected, separately affirmed local Git repository.
- Rejects embedded credentials, HTTP/SSH transports, IP literals, local
  or reserved hostnames, query strings, fragments, unsafe encodings, and
  control/whitespace characters.
- Resolves repository hosts before cloning, rejects any non-public IP
  answer, and pins the approved addresses through Git's
  `http.curloptResolve`; Git 2.41 or newer is required.
- Disables system and global Git configuration during clone and review.
- Scrubs inherited `GIT_*` discovery, object-store, replacement,
  template, and configuration variables before every wrapper Git
  operation.
- Disables Git hooks, submodules, Git LFS smudging, and interactive Git
  prompts.
- Contributes local, display-only outer-session hooks. `sessionStart`
  emits one plain version/start line for ordinary loads or the
  exactly-once launcher plaque. The `userPromptSubmitted` command hook
  emits a plaque only for exact manual review-start commands, including
  Copilot CLI's fixed skill-invocation sentence for one at the start of
  the prompt, and ignores internal resumes, marker-bearing continuations,
  launcher prompts, and unrelated text. Neither hook performs network
  access, Git commands, writes, prompt mutation, or environment/auth
  inspection.
- Runs clone/fetch in a process-local empty home, removes inherited Git,
  Copilot, GitHub, credential-manager, SSH-agent, `_netrc`/`.netrc`,
  and proxy inputs, clears credential helpers and HTTP headers, requires
  TLS verification, and disables redirects.
- Disables repository custom instructions for child Copilot sessions.
- Runs the child from a clean, non-Git session root against a read-only,
  `.git`-free archive snapshot.
- Overrides `export-ignore` and `export-subst` in the clone's
  highest-precedence local attributes while creating the snapshot, then
  restores the attributes.
- Uses isolated child Copilot homes with all hooks disabled, so worker
  sessions do not inherit the outer onboarding hook.
- Restricts custom-agent discovery to local built-in/plugin agents,
  excluding organization and enterprise agents from untrusted child
  sessions.
- Denies all write tools in child review sessions.
- Denies shell tools globally, including for nested specialist agents.
- Removes direct `web_fetch` and broad URL approval from every child.
- For scopes 2/3, launches a dedicated research worker before the main
  reviewer with exactly five local broker tools. The main reviewer receives
  only a validated read-only sanitized dossier and network summary.
- Starts one bundled local stdio broker per repository through an ephemeral
  mode-0600 MCP configuration and a minimal `env -i` launcher. The launcher
  does not inherit proxy, netrc, GitHub, Copilot, SSH-agent, browser-cookie,
  client-certificate, or model-provider credentials.
- Restricts broker transport to GET/HEAD over HTTPS on approved TLS ports,
  rejects URL userinfo and IP literals, resolves every initial/redirect host,
  requires every DNS answer to be globally routable, connects to a pinned
  address, and verifies TLS/SNI/hostname against the original host.
- Revalidates and bounds redirects; applies fixed safe headers, per-host
  pacing, request/concurrency/time/header/body/normalized-output limits, and
  never accepts model-supplied headers or request bodies.
- Implements general web search only through the closed in-code, fixed-endpoint
  anonymous `duckduckgo-html-v1` adapter. It unwraps provider redirect URLs,
  revalidates every result through the public-HTTPS floor, deduplicates and
  bounds URL/title/summary output, returns structured provider failures, and
  never configures credentials, caller headers, request bodies, proxies,
  challenge bypass, or fallback providers. Explicit `none` remains fail-closed.
- Keeps TLS verification mandatory. After verification failure, a second
  metadata-only diagnostic handshake may fingerprint and describe the
  presented leaf certificate, but sends no HTTP request and never converts the
  failed retrieval into success.
- Supports normalized HTML, text, JSON, XML, RSS, and Atom evidence. Active
  HTML elements are stripped. Unsupported or binary bodies are retained only
  as private content-addressed `.bin` evidence and are never rendered, parsed,
  indexed, linked individually, or exposed to a model. Because normalization
  can omit active-resource details, sensor detection from external pages is
  explicitly limited; Rhyolite does not activate resource URLs merely to test
  tracking behavior.
- Keeps research cookie replay off by default. Optional replay uses a fresh
  empty per-repository/per-run jar and only bounded exact-host Secure cookies.
  Wider Domain cookies and insecure/oversized/expired cookies are rejected.
  No jar is imported or reused.
- Retains raw Set-Cookie values in a private mode-0600 ledger in either cookie
  mode. Sanitized model/report surfaces contain only names, attributes, value
  hashes, rejection reasons, and aggregate observations.
- Validates the broker capability record, exact tool list, policy digest,
  request ledger, at least one successful public response, canonical research
  dossier, and broker/MCP/runtime cleanup before the main worker starts.
- Fails closed with distinct `ResearchCapabilityFailed` and `ResearchFailed`
  states when the transport/tool contract is unavailable, the phase has no
  successful public response, the dossier is malformed, or cleanup is unsafe.
- Supplies a bounded, sanitized, exact-commit collection of Git metadata from
  the trusted wrapper. The collection and wrapping are trusted; ref names,
  paths, author and committer names, commit subjects, selected sanitized
  commit trailer values, and other metadata content remain attacker-controlled
  untrusted evidence. The history is limited to the latest 100 commits and
  excludes email addresses and full commit bodies. Each logical field is
  sanitized before its rendered-line bound is applied; the 64 KiB aggregate
  keeps whole newest-first commit records and emits an inert marker when older
  records are omitted.
- Pre-approves only checkout-contained file reads/searches and disables
  automatic access to the system temporary directory.
- Removes inherited `COPILOT_ALLOW_ALL` from child review processes.
- Disables remote export for child sessions.
- Marks supported inherited authentication variables as secret for child
  tools.
- Gives each child a unique user-only temporary Copilot home containing
  only login metadata and, when configured, plaintext token fields
  needed to use the normal keychain or headless authentication path.
- Persists only sanitized settings and allowlisted session-state/
  session-store files, never the bridged authentication configuration,
  and retries deletion of the temporary runtime home after normal
  completion, timeout, or failure. If the operating system still
  prevents deletion, the runner removes or sanitizes the managed auth
  configuration, marks the review failed, and reports the remaining
  user-only path.
- Treats the active outer session as the initial login check and lets
  the actual child invocation verify environment-token, system-keychain,
  GitHub CLI, BYOK, or bridged authentication. The plugin never launches
  login automatically.
- Does not build, test, compile, install, load, or execute target code.
- Uses the invoking user's Git identity and GitHub Copilot or Claude Code
  sign-in or Codex provider key; there is no service token.
- Resolves links and traversal in clone/output roots, checks that they
  are physically disjoint, creates the roots, and verifies them again
  before use.
- Rejects a checkout workspace inside any Git worktree and atomically
  creates unpredictable run directories before rechecking their physical
  paths.
- Fails closed when checkout or output roots are inside worktrees, bare
  repositories, or Git metadata directories, or when Git isolation
  cannot be verified.
- Writes reports and state only from the trusted wrapper into the
  selected artifact workspace.
- Rejects accidental local paths passed as URLs or repository-list entries
  before any Git, DNS, or network access.
- Resolves local `--repo-path` input to a canonical absolute path (including
  symlinked ancestors) before approval, but rejects a symbolic-link
  repository. It requires controlled ownership and permissions,
  self-contained Git metadata without symlinks, alternates, external Git
  directories, executable hooks, or executable filter settings, and no
  overlap with workspace, output, or runtime roots. It binds path,
  filesystem identity, and committed
  HEAD to plan approval, rechecks them before and after importing, and
  uses an isolated bare copy with no hardlinks or shared objects. It
  archives only committed content and makes both copy and snapshot
  read-only before workers start. Local imports never perform DNS,
  network Git, or submodule fetches. Ordinary local whole-repository review
  starts no public research. Local proposed-change scope 2/3 may start only
  the approval-bound broker after separate consent; its networked worker gets
  a bounded public-subject brief and no local path, snapshot, patch, base
  files, refs, identities, commit bodies, or security scan reports.
- Resolves optional local `--branch BRANCH [--base-ref REF]` selectors
  without fetching. The selected branch must be the current committed local
  branch and match `^[A-Za-z0-9][A-Za-z0-9._/-]{0,199}$`; the base ref must
  use the same inert ASCII character set and resolve unambiguously from local
  refs. Omission uses only a configured local upstream; remote-tracking bases
  require explicit `--base-ref`. Approval binds the ref names, base-ref tip, single
  merge base, and head SHA, and execution rechecks them before import.
- Requires an additional explicit affirmation that a local path and
  committed HEAD are non-sensitive and authorized for submission to
  the selected model provider ID and host. Local review is provider-backed, not
  offline; neither `--auto-defaults` nor normal plan approval is consent.
- Requires a second fresh terminal affirmation for local proposed-change
  scope 2/3 before any public query derived from changed paths or range
  subjects. The public subject URL is independent context, not source
  identity or a clone input; cookies are fixed off, typed-ahead input is
  discarded, and both digest-only consent records are removed on launcher
  exit.
- Escapes all untrusted report and metadata content before writing HTML.
- Keeps canonical report bodies inert in Markdown and HTML. Only exact
  allowlisted report headings become trusted generated TOCs/anchors.
- Generates external-reference links only from the already-sanitized canonical
  report and only after conservative syntax validation. Non-HTTPS URLs,
  userinfo, IP literals, localhost/internal suffixes, malformed escapes,
  controls/whitespace, unsafe delimiters, and credential-like query
  keys/values remain inert. Rendering performs no DNS or network access and
  emits no remote images, scripts, or styles.
- Applies a restrictive CSP and no-referrer policy. Generated external HTML
  links use `noopener noreferrer nofollow external` and
  `referrerpolicy="no-referrer"`.
- Wraps transcripts and handoff values as inert Markdown code text.
- Fails closed unless every report contains the exact all-scope
  `AGENT-TARGETING AND REVIEW MANIPULATION ASSESSMENT` contract. Scope 3 also
  requires the exact `GENERATED-CODE PROVENANCE ASSESSMENT`, its required
  fields, and a bounded generation verdict.
- Also fails closed unless every report contains the exact all-scope
  `CLAIMS AND REPUTATION INTEGRITY ASSESSMENT` and
  `COMMUNITY HEALTH ASSESSMENT` sections with their required labeled fields,
  confidence, and evidence basis. Scopes 2/3 also require the exact
  `PRIOR ART AND ORIGINALITY ASSESSMENT`, and scope 3 also requires the exact
  `CODE AND ARCHITECTURE PROVENANCE ASSESSMENT`. Headings outside the
  approved scope are rejected. These sections assess claims, artifacts, and
  aggregate public signals, never people: named individuals quoted in
  endorsements are not researched or characterized, and engagement data
  appear only as counts and date distributions.
- Restricts direct model, effort, and harness provenance attribution to
  directly bound commit-specific attestations, transcripts, provenance
  records, or explicit disclosures. Heuristic model candidates are separate,
  explicitly non-attributive, limited to repository assets rather than people,
  preferably family-level, and require path/commit/public evidence,
  counterevidence, alternatives, and `Not applicable`, `Low`, or `Medium`
  confidence, never `High`. Configuration files, style, quality, verbosity,
  test density, bulk commits, and generic fingerprints alone are not proof, and
  absent evidence never proves human generation.
- Performs network activity only for user-requested anonymous clones and,
  when enabled, the approval-bound local research broker.
- Does not perform background network requests or telemetry uploads.

The custom agent delegates every review to the bundled runner, including
a single repository, so child review sessions retain the command-line
permission boundary. Users still approve the wrapper command and
writable output location unless they intentionally use allow-all/YOLO
mode. The onboarding hook is display-only and does not auto-select a
source, output path, scope, or any unrelated session workflow.

The Rhyolite launcher rejects the retired `--autopilot` option with exit
code `2` and explicitly starts Copilot in interactive mode. Switching the
outer session to plan or autopilot during setup or execution is unsupported;
the approved worker model remains explicit and plan-bound. Exact `stop` or
`cancel` requests terminate the tracked runner process tree and preserve
truthful `Interrupted` artifacts.

The user-facing orchestrator must itself be started from a clean non-Git
directory. Starting Copilot inside an untrusted target can execute
repository hooks before any plugin instruction or worker isolation takes
effect.

Generated handoffs retain session IDs but do not advertise direct
`copilot --resume` commands, because a direct resume may not restore the
original restrictions.

Headless Linux can use supported environment variables, a local
provider, the GitHub CLI fallback, or Copilot's configured
plaintext-token mode. Plaintext tokens exist only in the temporary
runtime home and are not retained with review artifacts.

Research policy/provider selection is an advanced trusted runner surface, not
a guided picker. Policy schema 1 accepts only the bundled `local-broker`,
direct HTTPS adapter, anonymous GitHub adapter, fixed anonymous
`duckduckgo-html-v1` adapter, and explicit `none`. A custom policy is reduced
to an effective digest and cannot enable plaintext, private destinations,
authentication, arbitrary executables or remote MCPs, TLS bypass, imported
cookies, proxies, configurable endpoints, or cross-run state.

## Claude Code harness boundary

The child-session controls above that name Copilot apply to
`--harness copilot`. With `--harness claude`, the runner applies the same
repository, clone, snapshot, research, validation, and artifact controls, and
the Claude Code adapter enforces these worker controls:

- Each worker runs in a unique mode-0700 `CLAUDE_CONFIG_DIR` runtime home
  that contains only `settings.json` (mode 0600) and, when no supported
  authentication variable is set, a mode-0600 copy of the user's Claude Code
  `.credentials.json`. The runner deletes the runtime home after the worker
  exits, times out, or fails.
- Workers run `claude -p --restricted` with `--tools Read,Glob,Grep`, an
  explicit `--disallowedTools` list for shell, write, web, agent, skill,
  question, todo, and tool-search tools, `--permission-mode dontAsk`,
  `--permission-prompts none`, `--strict-mcp-config`,
  `--disable-slash-commands`, and the bundled write-disabled worker agent.
- Inline worker settings disable hooks and auto memory, exclude
  `CLAUDE.md`, `CLAUDE.local.md`, `AGENTS.md`, and `.claude/` files, and deny
  the same tools. The environment also sets
  `CLAUDE_CODE_DISABLE_CLAUDE_MDS=1`, disables auto-update, nonessential
  traffic, and terminal titles, and unsets inherited variables that can
  change the model, effort, thinking budget, extra instruction directories,
  interrupted-turn resume, or simple mode.
- The research worker additionally receives only the five local broker tools
  through `--allowedTools` and an ephemeral mode-0600 stdio MCP
  configuration.
- The report-repair child runs with no tools, every tool denied, and no
  session persistence in an empty working directory. Its JSON result is
  accepted only when `modelUsage` lists only the approved model.
- Rhyolite never passes `--fallback-model`. After each worker, it reads the
  session record and rejects the session if any main-thread turn came from
  another model (including the model of a safeguard `model_refusal_fallback`
  or an advisor model) or another effort, if a subagent turn appears, if the
  record is unreadable, or if a report arrives without its record. A
  `refusal` stop or safeguard handover is a provider refusal: the runner
  stops the worker, never accepts the fallback model's output, never retries
  the declined model, and continues only with another approved model under
  the plan's `RefusalPolicy`.
- Persisted agent state is the worker settings plus a filtered, redacted
  session record that keeps only user, assistant, system, title, and
  agent-name records. Attachments such as the account email and organization
  ID are dropped.
- The launcher starts the outer Claude Code session from a clean non-Git
  directory with `--strict-mcp-config` and the orchestrator agent, whose tools
  are `Read`, `Bash`, `AskUserQuestion`, and `TaskStop`. A permission rule
  pre-approves only `bash <runner> ...`; any other command goes through Claude
  Code's normal permission prompt unless the user launches with `--yolo`.
- Claude Code `SessionStart` and `UserPromptSubmit` hooks are display-only and
  emit only a `systemMessage`.

## Codex harness boundary

With `--harness codex`, the runner applies the same repository, clone,
snapshot, research, validation, and artifact controls, and the Codex adapter
enforces these worker controls:

- Codex reviews require exactly Codex CLI 0.163.0, the release whose
  isolation and output were verified, and stop before any Codex process
  starts while `/etc/codex` holds anything, because Codex applies that
  system configuration to every session and its legacy managed
  configuration overrides even command-line settings.
- Each worker runs `codex exec` in a unique mode-0700 `CODEX_HOME` runtime
  home that contains only a mode-0600 `config.toml`, a one-model catalog,
  the phase's instruction bundle, and Codex's own session state. The
  configuration copies only the provider's name, URL, and key-variable name
  from the user's Codex configuration, sets the read-only sandbox,
  `approval_policy = "never"`, disabled web search, no project instructions
  (`project_doc_max_bytes = 0`), and no project root above the working
  directory (`project_root_markers = []`), and disables the shell, Codex's
  shell environment snapshot, patch, agents and multi-agent, plugins and
  their hooks, skills, apps, plan updates, questions, analytics, and
  metrics. Without that snapshot setting, Codex would start a login shell at
  session start and write the whole inherited environment, including the
  provider key, into the runtime home. The runner deletes the runtime home
  after the worker exits, times out, or fails.
- Workers read the snapshot only through the bundled offline snapshot
  broker, a required local stdio MCP server whose four read-only tools are
  each pre-approved by name; the research worker adds only the five local
  broker tools. The report-repair child is a fresh `--ephemeral` session
  with no MCP server, instructions, or tool in an empty working directory.
- The worker environment drops every inherited `CODEX_*` variable except
  `CODEX_CA_CERTIFICATE`, and `OPENAI_API_KEY` and `OPENAI_BASE_URL` unless
  the provider names one of them as its key, so inherited variables cannot
  redirect execution, credentials, or state outside the runtime home.
- The adapter rejects a session whose event stream records a model reroute,
  a collab or subagent item, or a tool outside the phase inventory, or whose
  private rollout records another model, effort, context window, sandbox, or
  approval policy. A content-filter stop, policy refusal, or reroute for
  high-risk cyber activity is a provider refusal: the runner stops the
  worker and never accepts the fallback output.
- Persisted agent state is a filtered, redacted copy of the session record
  with the session identity, turn contexts, and message text only.
- No interactive Codex session runs. The launcher's Bash controller asks
  the setup and approval questions itself in the terminal and runs the
  review. A review starts only after an explicit approval answer typed at
  the terminal after the plan appeared: the launcher and the controller
  refuse to run without a terminal on standard input and standard error, the
  controller discards earlier input, and the approval question has no
  default.

## Reporting a vulnerability

Report suspected vulnerabilities through
[GitHub private vulnerability reporting](https://github.com/xjamesmorris/rhyolite/security/advisories/new).
Do not open a public issue containing credentials, non-public repository
content, or working exploit details.

Before public release, configure branch protection and required status
checks, make the repository public, and enable GitHub private
vulnerability reporting before announcing availability.
