#!/bin/bash
# Nightly AI Use-Case harvest, run LOCALLY on Vik's Mac (replaces the cloud routine,
# whose GitHub push was being refused with 403 push_denied as of 2026-12-09).
# WHY LOCAL: this Mac has BOTH working WebSearch (discovery) AND working git push —
# the cloud sandbox had neither reliably. Runs via LaunchAgent com.vlg.ava-usecase-harvest.
# It drafts + QAs use cases and pushes a queue file; the 3 AM Cloud Function publishes them.
set -uo pipefail
export PATH="/Users/avanimehta/.local/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"
REPO="$HOME/ava-website"
LOG="$REPO/harvest.log"
PROMPT="$REPO/harvest_prompt.md"
LOCK="$REPO/.pipeline.lock"
cd "$REPO" || exit 1

{
  echo "=== $(date) harvest run ==="

  # ---- mutex: never run git rebase/push at the same time as the reindex job ----
  got=0
  for _ in $(seq 1 60); do
    if mkdir "$LOCK" 2>/dev/null; then got=1; trap 'rmdir "$LOCK" 2>/dev/null || true' EXIT; break; fi
    sleep 5
  done
  if [ "$got" -ne 1 ]; then echo "$(date): another pipeline job holds the lock after 5 min — skipping this run"; exit 0; fi

  # ---- start from the latest remote ----
  git fetch origin -q
  if ! git rebase origin/main; then
    echo "rebase failed (conflict/divergence) — aborting, leaving for manual attention"
    git rebase --abort 2>/dev/null || true
    exit 0
  fi

  TODAY=$(TZ=America/Chicago date +%F)
  if [ -f "data/usecases/queue/$TODAY.json" ]; then
    echo "$(date): queue file for $TODAY already exists — already harvested today, nothing to do"
    exit 0
  fi

  # ---- run the harvest agent headless (bounded to 15 min; macOS has no `timeout`) ----
  echo "--- claude harvest agent start ---"
  claude -p "$(cat "$PROMPT")" \
      --model sonnet \
      --allowedTools "Bash Read Write Edit Glob Grep WebSearch WebFetch" \
      --permission-mode acceptEdits 2>&1 &
  CPID=$!
  ( sleep 900; if kill -0 "$CPID" 2>/dev/null; then echo "[watchdog] harvest exceeded 900s — terminating"; kill -TERM "$CPID" 2>/dev/null; sleep 10; kill -KILL "$CPID" 2>/dev/null; fi ) &
  WPID=$!
  wait "$CPID"; rc=$?
  kill "$WPID" 2>/dev/null; wait "$WPID" 2>/dev/null
  echo "--- claude harvest agent end (exit $rc) ---"

  # ---- belt-and-suspenders: ensure today's files are committed + pushed ----
  # (the agent normally does this itself; this catches the case where it wrote files
  #  but did not commit/push, so a good night is never silently lost like the cloud one was.)
  git add -f data/usecases/queue data/usecases/digest 2>/dev/null
  if ! git diff --cached --quiet; then
    N=$(git diff --cached --name-only | grep -c "data/usecases/queue/.*\.json")
    git -c user.name="Vik Mehta" -c user.email="vik@velocitylogicgroup.com" \
        commit -q -m "Use-case harvest $TODAY (local runner)

Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
    echo "$(date): wrapper committed uncommitted harvest output"
  fi
  git push origin main 2>&1 | tail -2

  # ---- report the three landing checks ----
  if [ -f "data/usecases/queue/$TODAY.json" ]; then
    git ls-files --error-unmatch "data/usecases/queue/$TODAY.json" >/dev/null 2>&1 \
      && echo "$(date): queue/$TODAY.json is tracked ✔" \
      || echo "$(date): WARNING queue/$TODAY.json NOT tracked"
  else
    echo "$(date): no queue file for $TODAY (empty night — nothing cleared the bar, or agent error; see log above)"
  fi
  git status --short | head -3
  echo "## origin now at: $(git log origin/main --oneline -1)"
} >> "$LOG" 2>&1
