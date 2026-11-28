# Shared by every script. Source me.
# shellcheck shell=bash
NIGHTSHIFT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
CONF="$NIGHTSHIFT_DIR/nightshift.conf"
[ -f "$CONF" ] || { echo "missing $CONF. Copy nightshift.conf.example and fill it in." >&2; exit 1; }
# shellcheck source=/dev/null
. "$CONF"
export PATH="$HOME/.local/bin:/usr/local/bin:/opt/homebrew/bin:$PATH"
mkdir -p "$STATE_DIR"
log() { local f=$1; shift; echo "[$(date '+%F %T')] $*" >>"$f"; }

: "${REVIEW_AGENT:=$AGENT}"
: "${AGENT_STDIN:=0}"
# The fallback runs once in place of the agent when the agent has run out of usage.
: "${AGENT_FALLBACK:=}"
: "${REVIEW_AGENT_FALLBACK:=$AGENT_FALLBACK}"
# The words an agent says when it has run out of usage.
: "${FALLBACK_ON:=reached your .*limit|usage limit|quota exceeded|rate limit}"

# Print mode stops background subagents 10m after the last turn and exits without a PR; the job timeout bounds the run instead.
export CLAUDE_CODE_PRINT_BG_WAIT_CEILING_MS=0

# run_once <timeout> <agent command> <prompt>
# /tmp is RAM on many systems, and agents leave whole repo copies in it, so each run gets scratch space on disk.
run_once() {
  local t=$1 cmd=$2 prompt=$3 scratch rc
  mkdir -p "$STATE_DIR/tmp"
  find "$STATE_DIR/tmp" -mindepth 1 -maxdepth 1 -mmin +1440 -exec rm -rf {} +
  scratch=$(mktemp -d "$STATE_DIR/tmp/run.XXXXXX")
  # shellcheck disable=SC2086
  if [ "$AGENT_STDIN" = 1 ]; then printf '%s' "$prompt" | TMPDIR=$scratch CLAUDE_CODE_TMPDIR=$scratch timeout "$t" $cmd
  else TMPDIR=$scratch CLAUDE_CODE_TMPDIR=$scratch timeout "$t" $cmd "$prompt" </dev/null; fi
  rc=$?
  rm -rf "$scratch"
  return "$rc"
}

# run_agent <timeout> <agent command> <prompt> [fallback command]
# Runs the agent. If it stops because it is out of usage, the fallback runs once in its place.
run_agent() {
  local t=$1 cmd=$2 prompt=$3 fallback=${4:-} out rc limited=0
  [ -n "$fallback" ] || { run_once "$t" "$cmd" "$prompt"; return; }

  # tee, not a plain capture: the console reads this log while the job is still running.
  out=$(mktemp)
  run_once "$t" "$cmd" "$prompt" 2>&1 | tee "$out"
  rc=${PIPESTATUS[0]}
  # Only the last lines count. A job that read a PR about rate limits says those words too.
  # A timeout (124) is not a usage limit, so it does not get a second run.
  if [ "$rc" -ne 0 ] && [ "$rc" -ne 124 ] && tail -n 20 "$out" | grep -qiE "$FALLBACK_ON"; then limited=1; fi
  rm -f "$out"

  [ "$limited" = 1 ] || return "$rc"
  echo "[nightshift] the agent is out of usage (exit $rc). Running the fallback: $fallback"
  run_once "$t" "$fallback" "$prompt"
}
