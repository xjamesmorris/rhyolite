# Lane coaching evidence

This document records why Rhyolite's lane coaching works the way it does,
how Rhyolite measures whether coaching helps, and the significant learnings
from development and live runs, per model and configuration. It is a
maintainer record, not a guarantee: every learning states its sample size
and caveats.

## Sources and how Rhyolite adapted them

- **BinChomp "cheerleader" consult.** Valentina Palmiotti, "Building an
  Autonomous N-day Exploit Generation Pipeline" (BinChomp), BSides Canberra
  2026, main track
  (<https://cfp.bsidescbr.com.au/bsides-canberra-2026/talk/TFBH8S/>,
  recording <https://www.youtube.com/watch?v=03Xh_6_6U4M>), and her
  interview on the Three Buddy Problem podcast at Offensive AI Con,
  7 October 2026
  (<https://securityconversations.fireside.fm/valentina-palmiotti-chompie-vulnpocalypse-matching-mythos>).
  In BinChomp, every failed verification stage requires a consult with a
  coaching agent before the working agent retries. The agent briefs what it
  did, what went wrong, where it is stuck, and what it thinks the problem
  is; the coach asks precise questions, challenges assumptions, suggests
  simple technical moves, and adds encouragement scaled to the agent's
  pessimism. Her qualitative A/B runs found that agents with the consult
  persisted longer, looped less, and failed less, and that feedback plus
  structure helped the model use its capabilities more consistently.
- **Rhyolite's adaptation.** Rhyolite's gate is not a deterministic exploit
  verifier but the lane review and the consolidation review, so coaching
  pairs tenacity with honesty: persistence and learning are expected, and a
  well-evidenced "not reachable here" is a valued result. The briefing is
  the lane's own LIMITATIONS section, which later iterations are asked to
  use for where they got stuck. Coaching happens between iterations, through
  the trusted runner, so workers keep their read-only tools.
- **Prompting evidence.** Early, small studies reported gains from emotional
  stimuli in prompts (EmotionPrompt, Li et al., 2023, arXiv:2307.11760).
  Later and larger comparisons of positive and negative emotional framings
  on current models, such as the 28,000-trial "Sticks and Stones" comparison
  published by Tiptree Systems, found no reliable gain from praise or
  threats and small losses from distraction. Work on sycophancy (Sharma et
  al., 2023, arXiv:2310.13548) shows that models yield to social pressure,
  especially when verifying a claim is costly. Rhyolite therefore keeps
  encouragement brief and honest and puts the coaching value in structured
  technical mentoring: precise questions, premise checks, bounded moves,
  and checkable deliverables. It never uses pressure, quotas, threats,
  rewards, or insults, and validates every note against them.
- **Mentoring practice.** Psychological safety (Edmondson, 1999), process
  rather than outcome praise, Socratic questioning, and a short coaching
  cycle (goal, reality, options, first move) shape the guide in
  `plugins/rhyolite/skills/security-lane-cheerleader/SKILL.md`.

## What Rhyolite records

- Each lane's `security-scans/scan-<x>/coaching-log.jsonl` records every
  boundary before a later iteration: the signals that fired, whether a
  coach ran and what happened, the techniques and pessimism of an accepted
  note, and the lane and cheerleader models. It holds only fixed tokens,
  counts, and approved model IDs.
- Runs with `--cheerleader-model none` still record the signals, so
  triggered-but-uncoached boundaries form the comparison group.
- After a validated consolidation ledger and a complete final security pass,
  `security-scans/coaching-outcomes.json`
  adds what each boundary's next iteration produced, judged by the ledger.
- When the approved plan remembers preferences, the runner adds those
  outcomes, as counts only, to the user-only store
  `<launcher state>/coaching/learnings.json`, which
  `rhyolite-summary --coaching-learnings` reports.

## Method for learnings

- **Unit:** one boundary whose signals fired and whose next iteration
  completed.
- **Outcome:** the next iteration is productive when the consolidation
  ledger classifies at least one of its findings as confirmed, merged, or
  refined. Rejected findings are counted separately, so a technique that
  raises output but also raises rejections is visible as possible
  overclaiming.
- **Groups:** harness, the coached lane's model, reasoning effort, context
  tier, and iteration mode, with the cheerleader model recorded alongside.
- **Significance:** coaching as a whole is compared with triggered
  boundaries that got no note, and each technique with the other coached
  boundaries. A comparison is labelled helpful or unhelpful for a group
  only with at least 10 boundaries on each side and a two-sided Fisher
  exact test whose Holm-Bonferroni adjusted p-value, across the coaching
  test and the technique tests of that group, is below 0.05; otherwise the
  label is "insufficient data" or "no clear difference". The correction
  matters: with sixteen techniques, uncorrected tests would label some
  technique in many groups by chance alone. Every label shows its counts
  and both p-values.
- **Caveats:** boundaries are not randomized; coached and uncoached
  boundaries come from different runs and repositories; the boundaries of
  one run share a repository, so they are not independent and p-values
  overstate the evidence; a lane's later iterations naturally find less;
  and productivity depends on what remains to be found. Treat a label as a
  hypothesis for a controlled comparison, not as proof.

## Reading the learnings report

Run `./rhyolite-summary --coaching-learnings --format text`. Each group is
one harness, coached model, reasoning effort, context tier, and iteration
mode. "Coaching" compares coached boundaries with triggered boundaries that
got no note; each technique line compares the coached boundaries that used
it with the other coached boundaries. Read the rejected share next to each
rate: a technique that raises output while raising rejections is pushing
the lane toward weaker findings, not helping it. The store holds counts
only; to start over, move it aside.

## Development and live observations

Record significant observations here, newest first, with the run ID, the
harness, the lane and cheerleader models and efforts, the context tier, the
iteration mode, the sample size, and caveats. Do not record repository
names, paths, findings, or note text.

- 2026-11-27, run `20261127-195157-3e1deb442a4fc79d`: Copilot CLI
  1.0.118-2, `long_context`, per-lane, three lanes of three iterations on
  `gpt-5.3-codex`, `grok-4.7`, and `mai-code-2`, each at `xhigh`, with the
  default cheerleader, `gpt-5.3-codex` at `xhigh`. No coaching signal fired
  at any of the six boundaries: every iteration reported at least one
  finding, and every lane review judged its lane productive, so no coach
  ran. Five boundaries had a completed next iteration, and four of those
  were productive. The unproductive one followed an iteration whose only
  finding refined an earlier finding, and the ledger rejected its next
  iteration's only finding. That single case motivated the
  `only-refinements` signal; it is an anecdote, not evidence. Every later
  iteration said under LIMITATIONS where it got stuck, as its request asks.
