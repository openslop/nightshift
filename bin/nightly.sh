#!/usr/bin/env bash
# Runs every job in JOBS, one after another, once per night.
set -u
. "$(dirname "$0")/lib.sh"

DATE=$(date +%Y%m%d)
RUN_DIR="$STATE_DIR/runs/$DATE"
DONE="$STATE_DIR/done-$DATE"
mkdir -p "$RUN_DIR"
BLOG="$RUN_DIR/_batch.log"

if [ "$(date +%-H)" -ge "$WINDOW_END_HOUR" ]; then
  log "$BLOG" "it is past $WINDOW_END_HOUR:00. skipping tonight's batch"; exit 0
fi
if [ -f "$DONE" ]; then log "$BLOG" "already ran today"; exit 0; fi

exec 9>"$STATE_DIR/nightly.lock"
flock -n 9 || { log "$BLOG" "another batch is running"; exit 0; }
[ -f "$DONE" ] && { log "$BLOG" "already ran today"; exit 0; }

log "$BLOG" "waiting for the tree lock"
exec 8>"$STATE_DIR/tree.lock"
flock 8
log "$BLOG" "batch start"

cd "$REPO_DIR" || { log "$BLOG" "no repo at $REPO_DIR"; exit 1; }

prompt() {
  cat <<PROMPT
You are Nightshift, a job that runs alone at night. No human is here. Never ask a question. Never stop to confirm. Do the whole job.

Settings:
- REPO_DIR=$REPO_DIR
- REPO_SLUG=$REPO_SLUG
- BASE_BRANCH=$BASE_BRANCH
- BRANCH_PREFIX=$BRANCH_PREFIX
- OWNER=$OWNER
- CHECKS=$CHECKS
- STATE_DIR=$STATE_DIR
- GUARD=$NIGHTSHIFT_DIR/bin/guard.sh

Read $NIGHTSHIFT_DIR/jobs/_common.md first. Then read $NIGHTSHIFT_DIR/jobs/$1.md. Follow both exactly.
End with a short report: the PR link, or "no change" and why.
PROMPT
}

START=$(git branch --show-current)
START=${START:-$(git rev-parse HEAD)}
STASH=
if [ -n "$(git status --porcelain)" ]; then
  git stash push -q --include-untracked -m "nightshift $DATE: your uncommitted work" || { log "$BLOG" "ERROR: could not stash your uncommitted work. skipping tonight's batch"; exit 1; }
  STASH=$(git rev-parse refs/stash)
fi

# Puts the checkout back on the branch it started on. Work a job left uncommitted, usually because it timed out, is committed to that job's branch.
tidy() {
  local branch
  branch=$(git branch --show-current)
  if [ -n "$(git status --porcelain)" ]; then
    case $branch in "$START"|"$BASE_BRANCH"|"")
      branch="$BRANCH_PREFIX/$1-$(date +%Y%m%d-%H%M)-unfinished"
      git checkout -q -b "$branch" ;;
    esac
    git add -A && git commit -q --no-verify -m "wip: unfinished $1 job"
  fi
  if [ "$branch" != "$START" ] && [ -n "$(git log -1 --format=%h HEAD --not --remotes)" ]; then
    log "$BLOG" "LEFT  $1: work on $branch was never pushed"
  fi
  git checkout -q "$START" || log "$BLOG" "ERROR: could not go back to $START after $1"
}

restore() {
  tidy "${job:-batch}"
  [ -n "$STASH" ] || return
  if git stash apply -q --index "$STASH"; then
    git stash drop -q "$(git stash list --format='%gd %H' | awk -v s="$STASH" '$2 == s { print $1 }')"
  else
    log "$BLOG" "ERROR: could not put your uncommitted work back. It is safe in git stash $STASH"
  fi
}
trap restore EXIT
trap 'exit 143' TERM INT HUP

for job in $JOBS; do
  [ -f "$NIGHTSHIFT_DIR/jobs/$job.md" ] || { log "$BLOG" "no job named $job"; continue; }
  log "$BLOG" "START $job (branch=$(git branch --show-current))"
  limit=JOB_TIMEOUT_$(tr 'a-z-' 'A-Z_' <<<"$job")
  run_agent "${!limit:-$JOB_TIMEOUT}" "$AGENT" "$(prompt "$job")" "$AGENT_FALLBACK" >"$RUN_DIR/$job.log" 2>&1
  log "$BLOG" "END   $job exit=$?"
  tidy "$job"
done

touch "$DONE"
log "$BLOG" "batch done"
