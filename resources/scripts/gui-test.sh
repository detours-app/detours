#!/bin/bash

# Run only login-session unit tests under the shared independent consent sentry.

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd -- "$SCRIPT_DIR/../.." && pwd)"
DEADLINE_SECONDS="${DETOURS_GUI_TEST_DEADLINE:-1800}"

fail() {
    printf 'gui-test: %s\n' "$*" >&2
    exit 1
}

[[ $# -gt 0 ]] || fail 'select the login-session classes with --filter'
[[ "$DEADLINE_SECONDS" =~ ^[1-9][0-9]*$ ]] || fail 'the deadline must be a positive number of seconds'
command -v launchctl >/dev/null 2>&1 || fail 'launchctl is unavailable'

GUI_TEST_JOB_LABEL="com.detours.gui-unit.$(uuidgen)"
GUI_TEST_WORK_DIR="$PROJECT_DIR/.build/qualification/gui-unit-${GUI_TEST_JOB_LABEL##*.}"
GUI_TEST_LOG="$GUI_TEST_WORK_DIR/test.log"
GUI_TEST_STATUS="$GUI_TEST_WORK_DIR/status"
GUI_TEST_RUNNER="$GUI_TEST_WORK_DIR/run.sh"
GUI_TEST_PLIST="$GUI_TEST_WORK_DIR/job.plist"
GUI_TEST_EMITTED_LINES=0
mkdir -p "$PROJECT_DIR/.build/qualification"
mkdir -m 700 "$GUI_TEST_WORK_DIR"

# shellcheck disable=SC2329 # Called by the sourced prompt lifecycle.
run_dir() { printf '%s\n' "$GUI_TEST_WORK_DIR"; }

# shellcheck disable=SC1091
source "$SCRIPT_DIR/gui-job.sh"
# shellcheck disable=SC1091
source "$SCRIPT_DIR/qualification-prompts.sh"

# shellcheck disable=SC2329 # Invoked by the EXIT trap.
cleanup() {
    launchctl bootout "gui/$(id -u)/$GUI_TEST_JOB_LABEL" 2>/dev/null || true
    stop_prompt_guard
}
trap cleanup EXIT
trap 'exit 130' INT TERM HUP

{
    printf '#!/bin/bash\n'
    printf 'cd %q || exit 1\n' "$PROJECT_DIR"
    printf 'export PATH=/usr/bin:/bin:/usr/sbin:/sbin\n'
    printf 'exec /usr/bin/swift test'
    for GUI_TEST_ARGUMENT in "$@"; do
        printf ' %q' "$GUI_TEST_ARGUMENT"
    done
    printf '\n'
} > "$GUI_TEST_RUNNER"
chmod +x "$GUI_TEST_RUNNER"

write_gui_job_plist "$GUI_TEST_PLIST" "$GUI_TEST_JOB_LABEL" \
    "$GUI_TEST_WORK_DIR/launch.out" "$GUI_TEST_WORK_DIR/launch.err" \
    "$SCRIPT_DIR/qualification-gui-command.sh" "$GUI_TEST_LOG" "$GUI_TEST_STATUS" "$GUI_TEST_RUNNER" || \
    fail 'the GUI job configuration failed'

start_prompt_guard
assert_prompt_guard_healthy
launchctl bootstrap "gui/$(id -u)" "$GUI_TEST_PLIST" || fail 'the GUI job could not be started'

emit_new_output() {
    local GUI_TOTAL
    [[ -f "$GUI_TEST_LOG" ]] || return 0
    GUI_TOTAL="$(wc -l < "$GUI_TEST_LOG" | tr -d '[:space:]')"
    if (( GUI_TOTAL > GUI_TEST_EMITTED_LINES )); then
        sed -n "$((GUI_TEST_EMITTED_LINES + 1)),${GUI_TOTAL}p" "$GUI_TEST_LOG"
        GUI_TEST_EMITTED_LINES="$GUI_TOTAL"
    fi
}

GUI_TEST_STARTED_AT="$(date +%s)"
while true; do
    assert_prompt_guard_healthy
    emit_new_output
    [[ ! -f "$GUI_TEST_STATUS" ]] || break
    if (( $(date +%s) - GUI_TEST_STARTED_AT >= DEADLINE_SECONDS )); then
        fail "the run exceeded its ${DEADLINE_SECONDS}s deadline"
    fi
    sleep 0.1
done

launchctl bootout "gui/$(id -u)/$GUI_TEST_JOB_LABEL" 2>/dev/null || true
finish_prompt_guard
[[ ! -f "$GUI_TEST_LOG" ]] || sed -n "$((GUI_TEST_EMITTED_LINES + 1)),\$p" "$GUI_TEST_LOG"
GUI_TEST_EXIT_STATUS="$(cat "$GUI_TEST_STATUS")"
[[ "$GUI_TEST_EXIT_STATUS" =~ ^[0-9]+$ && "$GUI_TEST_EXIT_STATUS" -le 255 ]] || \
    fail 'the GUI job recorded an invalid exit status'
printf 'gui-test: evidence %s\n' "$GUI_TEST_WORK_DIR"
exit "$GUI_TEST_EXIT_STATUS"
