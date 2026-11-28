#!/bin/bash

# Spectre-side launcher for credential-bearing Foundry qualification commands.
# The exact credential is removed from the combined SSH output before that output is emitted.

set -euo pipefail
set +x

GET_SECRET="$HOME/dev/scripts/bin/get_secret"
DOPPLER_TOUCHID="$HOME/dev/scripts/bin/doppler-touchid"
DOPPLER_WARM_MARKER="${TMPDIR:-/tmp}/detours-qualification-doppler-warm-$(id -u)"

usage() {
    printf 'Usage: resources/scripts/qualification-foundry.sh <qualification arguments...> | --warm-doppler\n' >&2
}

[[ $# -gt 0 ]] || {
    usage
    exit 64
}

if [[ "$1" == "--warm-doppler" ]]; then
    [[ $# -eq 1 && -x "$DOPPLER_TOUCHID" ]] || {
        usage
        exit 64
    }
    "$DOPPLER_TOUCHID" me >/dev/null
    printf '%s\n' "$(date +%s)" > "$DOPPLER_WARM_MARKER"
    chmod 600 "$DOPPLER_WARM_MARKER"
    printf 'qualification-foundry: Doppler warm-up recorded for one qualification flow\n'
    exit 0
fi

smb_secret=""
requires_smb_secret=1
gate2_prefix=""
case "${DETOURS_QUALIFICATION_GATE2_AUTHORIZED:-0}" in
    0) ;;
    1) gate2_prefix="env DETOURS_QUALIFICATION_GATE2_AUTHORIZED=1 " ;;
    *)
        printf 'qualification-foundry: DETOURS_QUALIFICATION_GATE2_AUTHORIZED must be 0 or 1\n' >&2
        exit 64
        ;;
esac
# shellcheck disable=SC2329
cleanup_secret() {
    unset smb_secret
}
trap cleanup_secret EXIT
trap 'exit 130' HUP INT TERM

cancel_commit=""
cancel_run_id=""

# shellcheck disable=SC2329
cancel_remote_run() {
    trap - HUP INT TERM
    if [[ -n "$cancel_commit" && -n "$cancel_run_id" ]]; then
        local quoted_commit quoted_run_id
        printf -v quoted_commit '%q' "$cancel_commit"
        printf -v quoted_run_id '%q' "$cancel_run_id"
        # shellcheck disable=SC2029
        ssh foundry \
            "cd ~/dev/detours && resources/scripts/qualification.sh cancel --commit $quoted_commit --run-id $quoted_run_id" \
            >/dev/null 2>&1 || true
    fi
    exit 130
}

if [[ "$1" == "--self-test" ]]; then
    [[ $# -eq 1 ]] || {
        usage
        exit 64
    }
    smb_secret="qualification-secret-canary-$(uuidgen)"
    # shellcheck disable=SC2016
    remote_command='cd ~/dev/detours && exec resources/scripts/qualification-secret-stdin.sh /bin/bash -c '\''printf "%s\n" "$DETOURS_SMB_TEST_PASSWORD"; test "$DETOURS_QUALIFICATION_SECRET_TRANSPORT" = stdin-v1'\'''
else
    if [[ "${1:-}" == "cancel" ]]; then
        requires_smb_secret=0
    fi
    if [[ "${1:-}" == "installed-smoke" \
        && "${3:-}" =~ ^(LOCAL_ROOT|LINUX_TARGET|INTEL_MAC_TARGET|WINDOWS_TARGET)$ ]]; then
        requires_smb_secret=0
    fi
    if [[ "${1:-}" == "installed-all" && "${2:-}" == "LOCAL_ROOT" ]]; then
        requires_smb_secret=0
    fi
    if [[ "${1:-}" == "visibility-probe" ]]; then
        requires_smb_secret=0
    fi
    if (( requires_smb_secret == 1 )); then
        warm_epoch=""
        if [[ -f "$DOPPLER_WARM_MARKER" ]]; then
            warm_epoch="$(<"$DOPPLER_WARM_MARKER")"
        fi
        rm -f -- "$DOPPLER_WARM_MARKER"
        now_epoch="$(date +%s)"
        [[ "$warm_epoch" =~ ^[0-9]+$ \
            && "$now_epoch" -ge "$warm_epoch" \
            && $((now_epoch - warm_epoch)) -lt 840 ]] || {
            printf 'qualification-foundry: Doppler is not explicitly warm; run %s --warm-doppler first\n' "$0" >&2
            exit 67
        }
        [[ -x "$GET_SECRET" ]] || {
            printf 'qualification-foundry: secret helper is unavailable\n' >&2
            exit 65
        }
        smb_secret="$($GET_SECRET infra DETOURS_SMB_TEST_PASSWORD prd)"
        [[ -n "$smb_secret" ]] || {
            printf 'qualification-foundry: credential is empty\n' >&2
            exit 66
        }
        remote_command="cd ~/dev/detours && exec ${gate2_prefix}resources/scripts/qualification-secret-stdin.sh resources/scripts/qualification.sh"
    else
        remote_command="cd ~/dev/detours && exec ${gate2_prefix}resources/scripts/qualification.sh"
    fi
    for argument in "$@"; do
        printf -v quoted_argument '%q' "$argument"
        remote_command+=" $quoted_argument"
    done

    arguments=("$@")
    for (( index = 0; index < ${#arguments[@]}; index++ )); do
        case "${arguments[$index]}" in
            --commit)
                (( index + 1 < ${#arguments[@]} )) && cancel_commit="${arguments[$((index + 1))]}"
                ;;
            --run-id)
                (( index + 1 < ${#arguments[@]} )) && cancel_run_id="${arguments[$((index + 1))]}"
                ;;
        esac
    done
    trap cancel_remote_run HUP INT TERM
fi

redact_secret() {
    local line
    while IFS= read -r line || [[ -n "$line" ]]; do
        printf '%s\n' "${line//"$smb_secret"/[REDACTED]}"
    done
}

set +e
if (( requires_smb_secret == 1 )); then
    # shellcheck disable=SC2029
    printf '%s\n' "$smb_secret" \
        | ssh foundry "$remote_command" 2>&1 \
        | redact_secret
    launcher_status="${PIPESTATUS[1]}"
else
    # shellcheck disable=SC2029
    ssh foundry "$remote_command"
    launcher_status="$?"
fi
set -e

if [[ "$launcher_status" -ne 0 ]]; then
    printf 'qualification-foundry: remote command failed with status %s\n' "$launcher_status" >&2
fi
exit "$launcher_status"
