#!/bin/bash
# Daily reconcile of data/usecases/library.json (the dedup index) to the live site.
# WHY: the nightly harvest agent has GitHub write but no site access; the 3 AM
# publisher (Cloud Function) has site access but no GitHub write — so nothing
# automated ever updates library.json and it drifts until this runs. This Mac is
# the one actor with BOTH, so it does the reconcile. Runs via LaunchAgent
# com.vlg.ava-usecase-reindex (daily ~6 AM CT), before the health-check email.
set -uo pipefail
export PATH="/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"
REPO="$HOME/ava-website"
LOG="$REPO/reindex.log"
LOCK="$REPO/.pipeline.lock"
cd "$REPO" || exit 1

{
  echo "=== $(date) reindex run ==="

  # mutex: never run git rebase/push at the same time as the harvest job
  # (on a morning wake both LaunchAgents fire at once). Wait up to 5 min for the lock.
  got=0
  for _ in $(seq 1 60); do
    if mkdir "$LOCK" 2>/dev/null; then got=1; trap 'rmdir "$LOCK" 2>/dev/null || true' EXIT; break; fi
    sleep 5
  done
  if [ "$got" -ne 1 ]; then echo "$(date): another pipeline job holds the lock after 5 min — skipping"; exit 0; fi

  # Start from the latest remote; rebase any stranded local commits (e.g. the
  # weekly backup) on top so this also keeps the repo from diverging.
  git fetch origin -q
  if ! git rebase origin/main; then
    echo "rebase failed (conflict/divergence) — aborting, leaving for manual attention"
    git rebase --abort 2>/dev/null || true
    exit 0
  fi

  # Check drift in report mode first; only write+commit when it's real
  # (refresh --go rewrites a timestamp every run, which would otherwise commit daily).
  DRIFT=$(/usr/bin/python3 scripts/refresh_library.py | awk -F': ' '/missing from index/{print $2}')
  if [ "${DRIFT:-0}" -gt 0 ]; then
    /usr/bin/python3 scripts/refresh_library.py --go
    git add data/usecases/library.json data/usecases/queue/
    git -c user.name="Vik Mehta" -c user.email="vik@velocitylogicgroup.com" \
        commit -q -m "Daily reindex: +${DRIFT} use case(s) into library.json

Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
    git push origin main && echo "$(date): reindexed +${DRIFT}, pushed"
  else
    # No drift, but still push if a rebased local commit (e.g. backup) is waiting.
    git push origin main 2>/dev/null && echo "$(date): no drift; pushed pending local commit(s)" \
      || echo "$(date): in sync, nothing to do"
  fi
} >> "$LOG" 2>&1
