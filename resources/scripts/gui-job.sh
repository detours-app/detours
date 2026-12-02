#!/bin/bash

# Shared one-shot launchd configuration for GUI verification commands.

write_gui_job_plist() {
    local GUI_PLIST="$1"
    local GUI_LABEL="$2"
    local GUI_STDOUT="$3"
    local GUI_STDERR="$4"
    shift 4
    local GUI_ARGUMENT
    local GUI_INDEX=0
    [[ $# -gt 0 && ! -e "$GUI_PLIST" ]] || return 64
    (
        umask 077
        /usr/bin/plutil -create xml1 "$GUI_PLIST" || exit 1
        /usr/bin/plutil -insert Label -string "$GUI_LABEL" "$GUI_PLIST" || exit 1
        /usr/bin/plutil -insert RunAtLoad -bool true "$GUI_PLIST" || exit 1
        /usr/bin/plutil -insert KeepAlive -bool false "$GUI_PLIST" || exit 1
        /usr/bin/plutil -insert StandardOutPath -string "$GUI_STDOUT" "$GUI_PLIST" || exit 1
        /usr/bin/plutil -insert StandardErrorPath -string "$GUI_STDERR" "$GUI_PLIST" || exit 1
        /usr/bin/plutil -insert ProgramArguments -json '[]' "$GUI_PLIST" || exit 1
        for GUI_ARGUMENT in "$@"; do
            /usr/bin/plutil -insert "ProgramArguments.$GUI_INDEX" -string "$GUI_ARGUMENT" "$GUI_PLIST" || exit 1
            GUI_INDEX=$((GUI_INDEX + 1))
        done
        /usr/bin/plutil -lint "$GUI_PLIST" >/dev/null
    )
}
