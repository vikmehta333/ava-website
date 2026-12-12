#!/bin/bash
# Commit + push today's harvest output. Called by the local scheduled task
# "ava-usecase-harvest" AFTER it has written data/usecases/queue/<today>.json
# and data/usecases/digest/<today>.md. Deterministic so the agent never has to
# get git right. Shares .pipeline.lock with reindex.sh so the two never race.
set -uo pipefail
export PATH="/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"
REPO="$HOME/ava-website"
LOG="$REPO/harvest.log"
LOCK="$REPO/.pipeline.lock"
cd "$REPO" || exit 1

{
  echo "=== $(date) harvest_commit ==="

  # mutex shared with reindex.sh
  got=0
  for _ in $(seq 1 60); do
    if mkdir "$LOCK" 2>/dev/null; then got=1; trap 'rmdir "$LOCK" 2>/dev/null || true' EXIT; break; fi
    sleep 5
  done
  if [ "$got" -ne 1 ]; then echo "$(date): lock busy after 5 min — skipping commit"; exit 0; fi

  git add -f data/usecases/queue data/usecases/digest 2>/dev/null
  if git diff --cached --quiet; then
    echo "$(date): nothing staged — no new harvest files to commit"; exit 0
  fi
  TODAY=$(TZ=America/Chicago date +%F)
  git -c user.name="Vik Mehta" -c user.email="vik@velocitylogicgroup.com" \
      commit -q -m "Use-case harvest $TODAY (local)

Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"

  # replay our commit on top of the latest remote, then push
  git fetch origin -q
  if ! git rebase origin/main; then
    echo "$(date): rebase failed — aborting, commit stays local for manual attention"
    git rebase --abort 2>/dev/null || true
    exit 1
  fi
  if git push origin main; then
    echo "$(date): pushed — origin now at $(git log origin/main --oneline -1)"
  else
    echo "$(date): PUSH FAILED — commit is local only"; exit 1
  fi
} >> "$LOG" 2>&1
