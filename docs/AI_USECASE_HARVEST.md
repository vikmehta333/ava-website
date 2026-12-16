# AI Use-Case Harvest — Pipeline

**Goal:** keep `/ai-use-cases/` growing with *real, working* AI use cases + prompts sourced from the wild, rewritten as Ava's own, and verified before they ship. Mirrors how agentusecases.ai stays fresh — but filtered to Ava's ICP and in Ava's voice.

## Sources (discover)
- **agentusecases.ai** — a daily feed; filter hard (most entries are consumer finance/tax/trading, not SMB marketing).
- **Reddit** — r/automation, r/AI_Agents, r/Entrepreneur, r/smallbusiness, r/marketing, r/Zapier, r/n8n, r/make, r/msp, and trade subs (r/HVAC, r/plumbing, r/Dentistry…). Search practitioner reports, not vendor blogs.
- **X / threads** from automation builders (Make/n8n/Zapier/AI-agency accounts).
- **Template galleries** — Make, Zapier, n8n public templates (real, buildable workflows).
- **Service-SaaS resource libraries** — Housecall Pro, Signpost, etc. publish genuinely-tested local-business prompts.

## Rank (keep the best)
Keep an item only if it is:
1. **On-ICP** — useful to a local/SMB in marketing, front desk, sales, ops, content, or local SEO.
2. **Buildable** — we could actually implement it (clear trigger → AI step → action).
3. **Specific** — a concrete task, not "use AI to grow." Prefer high-engagement/high-upvote items.
Drop: consumer-only (personal taxes, trading, subscriptions), anything we can't deliver, anything vague.

## Make it ours (the important rule)
Sources are for **discovery, not copy-paste.** For each kept item we write:
- an **original title** (benefit-first, Ava voice),
- our **own "How it works"** (the trigger → AI step → action, in plain English),
- the **real stack** we'd use,
- a **rewritten starter prompt** in our voice.
Never republish another author's write-up verbatim. (Prompts are short/functional and generally not copyrightable, but we rewrite for quality + voice anyway.) Where a source is genuinely notable, an optional "inspired by" credit is fine.

## Verify (before publish)
- **Run each starter prompt** against a model and read the output; only ship prompts that produce a good, safe result.
- Sanity-check the stack (do those tools actually integrate?).
- No fabricated metrics or claims. No customer PII in example prompts.

## Publish
- Add cards to `/ai-use-cases/` via the generator (`scratchpad/build_usecases*.py` — the card model is `(category, title, one-liner, how, stack, prompt)` plus an optional Instagram link).
- Tag the category; keep the search `data-text` in sync.
- Each card stays **teach-to-sell**: How it works + Stack + Starter prompt + "Want us to build it for you? →".
- Optional later: a **"New this week"** counter + per-use-case indexable pages for deeper SEO.
- Pair with Instagram: each harvested use case can become an IG post; the card links to it ("See it on Instagram").

## Cadence
- **Weekly batch** of N new use cases (default 5), **drafted automatically, published after a quick human approval** — not fully autonomous publishing to the live site (quality/brand control).
- Can run as a scheduled cloud agent (see the `schedule` skill / scheduled-tasks) or the `ava-digital-agents` pipeline once verified end-to-end.

## Status
- First manual harvest run 2026-10-12 (proof): agentusecases.ai + web search surfaced real on-ICP patterns (Instagram-content automation, booking→calendar, review-reply, 3-step quote follow-up). The 18 launch cards were Ava-drafted (plausible, unverified) — the harvest replaces/augments them with sourced + verified ones over time.

## Runner — updated 2026-12-16 (back to CLOUD; local disabled)
The nightly harvest runs as a **cloud scheduled task** — "Nightly AI Use-Case Harvest",
`trig_014qNBteLpjGseZJeYbyddcs`, cron `0 7 * * *` UTC (= 1 AM CST). This is PRIMARY and
runs even when Vik's Mac is off.

### History of the push outage (resolved)
From 2026-12-09 the cloud runs kept succeeding but the final `git push` was refused with
**403 push_denied** — four nights of queued drafts died in the discarded sandbox (C1/C6
alerts on 12-12). Root cause (found 12-15 via `check_repo_access` + `gh api collaborators`):
the cloud routine pushes over its **caller_account** OAuth route as GitHub user **`vik967`**,
which was NOT a write-collaborator on the (public) `vikmehta333/ava-website` — it could
clone but not push. The repo's only write principal was the owner, `vikmehta333`, which is
why the *local* Mac push always worked (the Mac's active `gh` account is `vikmehta333`).

Fixed 2026-12-15 by:
1. Granting **`vik967` write access** to the repo (`gh api -X PUT .../collaborators/vik967
   -f permission=push`, then accepted the invite as `vik967`).
2. Vik reconnecting claude.ai's GitHub connection as the owner `vikmehta333`.
Either alone would fix it; both are in place. Verified: a manual run pushed cleanly
(`ed127eb..9b50b06`, then the 12-16 cron run pushed `5a2b724`). Note: an OAuth-connector
reconnect alone does NOT change the routine's push identity — the collaborator grant is
the load-bearing fix.

### Local harvest — DISABLED (standby backup)
A local Mac fallback (`ava-usecase-harvest` scheduled task + `harvest_prompt.md` +
`harvest_commit.sh` + `.pipeline.lock` mutex) was built 12-12 as a stopgap during the
outage. It is now **disabled** (not deleted) because the publisher reads only ONE file per
night (`queue/<date>.json`, exact filename — see `cloud-functions/ava-usecase-publisher/main.py`),
so two harvesters can't both publish without colliding on that filename. Cloud is the sole
harvester. If the cloud push ever breaks again (the 7 AM health-check will flag it), re-enable
the local task with `enabled: true` as the stopgap while the cloud side is repaired.
NOTE on the local runner: a raw launchd + `claude -p` job does NOT work — the standalone
CLI's stored OAuth token is invalid (401); only the desktop app's auth is live, which is
why the fallback is a desktop scheduled task. The files above stay in the repo for that
re-enable path.
- OPTIONAL more-robust local upgrade: run `claude setup-token` once to mint a headless CLI
  token; then a launchd job could run the harvest on Mac-wake without the app open.
