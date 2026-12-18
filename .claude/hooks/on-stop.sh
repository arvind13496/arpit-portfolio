#!/usr/bin/env bash
# Stop hook: runs the project check before Claude ends a turn.
# Exit 0 = passed or skipped. Exit 2 = failed: Claude reads stderr and keeps
# working. Any other exit code counts as a broken hook, so failures must be 2.
# After 3 failed tries in one session it lets Claude stop and says why, so a
# check Claude can't fix doesn't loop forever.
set -u
cd "${CLAUDE_PROJECT_DIR:-$(dirname "$0")/../..}" || exit 2

input=$(cat)
sid=$(printf '%s' "$input" | sed -n 's/.*"session_id"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')
sid=${sid:-nosession}
base="${TMPDIR:-/tmp}/arpit-portfolio-stop-$sid"
tries_file="$base.tries"
log="$base.log"
passed_file="$base.passed"

# Nothing changed since the last pass in this session: don't run again.
state=$( { git rev-parse HEAD; git status --porcelain; git diff HEAD; } 2>/dev/null | git hash-object --stdin 2>/dev/null )
if [ -n "$state" ] && [ -f "$passed_file" ] && [ "$(cat "$passed_file")" = "$state" ]; then
  exit 0
fi

if ! command -v npm >/dev/null 2>&1; then
  printf '{"systemMessage": "Project check skipped: npm is not installed."}\n'
  exit 0
fi

run_checks() {
  [ -d node_modules ] || npm ci --silent || return 1
  bash scripts/check.sh || return 1
  (cd drop-01 && { [ -d node_modules ] || npm ci --silent; } && npm run --silent build && bash scripts/check.sh)
}

if run_checks >"$log" 2>&1; then
  rm -f "$tries_file"
  [ -n "$state" ] && printf '%s' "$state" >"$passed_file"
  echo "Checks passed"
  exit 0
fi

echo x >>"$tries_file"
tries=$(wc -l <"$tries_file" | tr -d ' ')
if [ "$tries" -gt 3 ]; then
  rm -f "$tries_file"
  printf '{"systemMessage": "The project check still fails after 3 tries. Claude stopped so you can look. Log: %s"}\n' "$log"
  exit 0
fi

{
  echo "The project check failed (try $tries of 3). Last lines of the log:"
  tail -n 80 "$log" | tail -c 8000
  echo
  echo "Fix the code, not the check. If the check itself is wrong or you can't reach something it needs, don't work around it: say what's blocking you."
} >&2
echo "Checks failed"
exit 2
