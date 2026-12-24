# Rhyolite incident report: Copilot continuation refused on 2026-11-27

**Date:** 2026-11-27 (local time)
**Status:** Root cause confirmed live; fix implemented in the Copilot
adapter and verified live on 2026-12-24 with a same-session scan report
request
**Severity:** Medium (review reliability; one scan iteration's report was
lost, and every Copilot same-session recovery path was unavailable)
**Security impact:** None observed. The refused continuation never reached a
model, no output from a model outside the approved plan was accepted, and
the read-only boundary held.
**Confidence:** High, from the run's records, the Copilot CLI 1.0.118-2
source of the error, and a live probe with the adapter-built argv

## Executive summary

A scope 1 review of `https://github.com/xjamesmorris/fedithread` at commit
`b5de93057603ae0cd2d798e8909490a0de81403a` (run
`20261127-195157-3e1deb442a4fc79d`, Copilot CLI 1.0.118-2) ran three security
scans with three per-lane iterations each. It completed in 80 minutes, but
the third iteration of scan C failed:

- Its report headed its one finding `Finding C3-1:` instead of `Finding 1:`,
  copying the relabelled headings of the earlier reports that its request
  carried, so the scan report validator rejected it.
- The runner then asked the same session once for only its report. Copilot
  CLI refused that continuation before any model call:
  `No such agent: rhyolite:repo-review-worker`.

The lost report described a real defect, unquoted `date:` and `source:`
values in the Markdown export's front matter, that the final report does not
contain.

## Evidence

- `security-scans/scan-c/iteration-3/errors.txt` holds the validator
  diagnostic, the CLI's `No such agent` line, and the scan failure; the
  continuation's outcome shows no model call and the same peak prompt as the
  first reply.
- The CLI raises `No such agent` when it cannot select the agent named by
  `--agent`. When `--model` is also given for an existing local session, it
  takes its initial agent selection path, which does not find the plugin's
  agent in a resumed session.
- The Copilot CLI changelog adds "Resuming a session now restores its
  selected custom agent in /resume and prompt mode" in 1.0.109. The last
  successful Copilot continuations in the local run history used 1.0.105
  (run `20261029-125726-31748e5f80acdbad`, nine continuations).
- A live probe (`mai-code-2` at `xhigh`, an empty working directory, a
  private temporary home, the adapter's own argv) ran one fresh worker
  session and three continuations:
  - the adapter's continuation argv failed with `No such agent`;
  - without `--agent` the session resumed but warned that the custom agent
    could not be selected and ran the request under no agent: its session
    record shows a resume with no `subagent.selected` before the prompt;
  - without `--model` the session resumed on its recorded model and effort
    and selected `rhyolite:repo-review-worker` again.

## Root cause

Copilot CLI changed how it resumes a session with a custom agent between
1.0.105 and 1.0.118-2. Rhyolite's continuation argv still passed the
approved `--model` with `--agent`, which 1.0.118-2 refuses for an existing
session. The mocked Copilot CLI accepted it, so validation could not see the
change.

A second, independent weakness made the loss possible: the iteration
request shows earlier reports with relabelled headings such as
`Finding C1-1:`, and one model copied that form.

## Fixes

- The Copilot continuation argv omits `--model` as well as `--name`. It
  requires exactly one `--agent` and one `--model` in the source argv and
  keeps `--agent`, so the CLI fails rather than resuming without the worker
  agent. Approved-model enforcement still checks every model call.
- `harness_verify_isolation` in the Copilot adapter now reads the session
  record after every worker invocation and fails when a resumed turn did not
  select the worker agent again before its prompt. A continuation returns
  that check to the review worker's runtime home even after a report-repair
  worker prepared its own, as the Claude Code and Codex adapters already do;
  a code review of this fix found that the check would otherwise have read
  the removed report-repair home and passed.
- Both mocked Copilot CLIs refuse `--agent` with `--model` for an existing
  session, keep a resumed session's recorded model, and write the session
  record that the check reads, so every mocked Copilot run exercises it; a
  recovery scenario resumes without the worker agent and must fail.
- Failure analysis classifies `No such agent` and `Failed to select agent`
  as a harness invocation problem.

## Follow-up

- Done on 2026-12-24: in run `20261224-103639-bc164bd9d8980d4c`, Copilot CLI
  1.0.130-6 resumed a scan's own session for a report request. The session
  record shows the resume on the same model with the worker agent selected
  again, and the runner accepted the reply as a valid scan report.
- The iteration heading weakness is handled with the scan lane changes that
  follow this incident.
