import Foundation
import XCTest
import DetoursProcess
@testable import Detours

final class GUIJobLauncherTests: XCTestCase {
    func testGUIUnitJobRequiresDetectorReadinessBeforeSubmission() throws {
        let result = try runGUIUnitScenario("not-ready")

        XCTAssertNotEqual(result.status, 0)
        XCTAssertTrue(result.output.contains("before readiness"), result.output)
        XCTAssertFalse(result.launches.contains("bootstrap"), result.launches)
    }

    func testGUIUnitJobFailsWhenItsDetectorEnds() throws {
        let result = try runGUIUnitScenario("detector-lost")

        XCTAssertNotEqual(result.status, 0)
        XCTAssertTrue(result.output.contains("log stream is not running"), result.output)
        XCTAssertTrue(result.launches.contains("bootout gui/"), result.launches)
    }

    func testFinalVisibleEvidenceRejectsCompletedGUIUnitJob() throws {
        let result = try runGUIUnitScenario("final-evidence")

        XCTAssertNotEqual(result.status, 0)
        XCTAssertTrue(result.output.contains("post-run prompt audit found a visible dialog"), result.output)
    }

    func testGUIUnitJobRejectsDetectorFailureDuringShutdown() throws {
        let result = try runGUIUnitScenario("shutdown-failure")

        XCTAssertNotEqual(result.status, 0)
        XCTAssertTrue(result.output.contains("prompt sentry did not stop cleanly"), result.output)
    }

    func testGUIUnitJobRejectsVisibleEvidenceRecordedDuringShutdown() throws {
        let result = try runGUIUnitScenario("shutdown-evidence")

        XCTAssertNotEqual(result.status, 0)
        XCTAssertTrue(result.output.contains("prompt sentry recorded a visible incident"), result.output)
    }

    func testOneShotCommandPreservesFailureAndArguments() throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture) }
        let result = try runShell(Self.qualificationHarness, fixture: fixture)

        XCTAssertEqual(result.status, 7, result.output)
        let log = fixture.appendingPathComponent("failure.log")
        XCTAssertEqual(try String(contentsOf: log, encoding: .utf8), "argument with spaces & <quotes>\n")
        let plist = fixture.appendingPathComponent("failure.log.job.plist")
        let dictionary = try XCTUnwrap(
            PropertyListSerialization.propertyList(from: Data(contentsOf: plist), format: nil) as? [String: Any]
        )
        XCTAssertEqual(dictionary["KeepAlive"] as? Bool, false)
        XCTAssertEqual(dictionary["RunAtLoad"] as? Bool, true)
        let arguments = try XCTUnwrap(dictionary["ProgramArguments"] as? [String])
        XCTAssertEqual(arguments.last, "argument with spaces & <quotes>")
    }

    private func makeFixture() throws -> URL {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("detours-gui-launcher-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
        return directory
    }

    private func runGUIUnitScenario(_ scenario: String) throws -> (status: Int32, output: String, launches: String) {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture) }
        try Data(scenario.utf8).write(to: fixture.appendingPathComponent("scenario"))
        let result = try runShell(Self.guiUnitHarness, fixture: fixture)
        let launches = (try? String(contentsOf: fixture.appendingPathComponent("launches"), encoding: .utf8)) ?? ""
        return (result.status, result.output, launches)
    }

    private func runShell(_ script: String, fixture: URL) throws -> (status: Int32, output: String) {
        let process = Process()
        let output = Pipe()
        process.executableURL = URL(fileURLWithPath: "/bin/bash")
        process.arguments = ["-c", script, "gui-launcher-test", FileManager.default.currentDirectoryPath, fixture.path]
        process.standardOutput = output
        process.standardError = output
        try process.run()
        let drain = PipeDrain.start(reading: output.fileHandleForReading)
        process.waitUntilExit()
        return (process.terminationStatus, try XCTUnwrap(String(data: drain.wait(), encoding: .utf8)))
    }

    private static let qualificationHarness = #"""
    set -euo pipefail
    SCRIPT_DIR="$1/resources/scripts"
    WORK="$2"
    run_dir() { printf '%s\n' "$WORK"; }
    assert_prompt_guard_healthy() { return 0; }
    path_is_within() { [[ "$1" == "$2"/* ]]; }
    fail() { printf '%s\n' "$*" >&2; exit 1; }
    launchctl() {
        case "$1" in
            submit) printf 'restart-capable submit is prohibited\n' >&2; return 69 ;;
            bootstrap)
                local PLIST="$3"
                local INDEX=0
                local VALUE
                local ARGUMENTS=()
                while VALUE="$(/usr/libexec/PlistBuddy -c "Print :ProgramArguments:$INDEX" "$PLIST" 2>/dev/null)"; do
                    ARGUMENTS+=("$VALUE")
                    INDEX=$((INDEX + 1))
                done
                "${ARGUMENTS[@]}" || true
                return 0
                ;;
            bootout|remove) return 0 ;;
            *) return 1 ;;
        esac
    }
    source "$SCRIPT_DIR/qualification-workflows.sh"
    run_gui_command "$WORK/failure.log" /bin/bash -c 'printf "%s\n" "$1"; exit 7' command \
        'argument with spaces & <quotes>'
    """#

    private static let guiUnitHarness = #"""
    set -euo pipefail
    SOURCE="$1/resources/scripts"
    ROOT="$2"
    mkdir -p "$ROOT/resources/scripts" "$ROOT/bin"
    cp "$SOURCE/gui-test.sh" "$SOURCE/gui-job.sh" "$SOURCE/qualification-prompts.sh" \
        "$ROOT/resources/scripts/"
    cat > "$ROOT/resources/scripts/qualification-prompt-guard.sh" <<'GUARD'
    #!/bin/bash
    set -eu
    ROOT="$3"
    EVIDENCE="$5"
    [[ "$(cat "$ROOT/scenario")" != not-ready ]] || exit 91
    sleep 60 &
    STREAM=$!
    sleep 60 &
    VISIBLE=$!
    cleanup() { kill "$STREAM" "$VISIBLE" 2>/dev/null || true; wait 2>/dev/null || true; }
    finish() {
        [[ "$(cat "$ROOT/scenario")" != shutdown-failure ]] || { cleanup; exit 91; }
        [[ -f "$EVIDENCE/stop-requested.env" ]] || { cleanup; exit 91; }
        kill -0 "$STREAM" 2>/dev/null || { cleanup; exit 91; }
        kill -0 "$VISIBLE" 2>/dev/null || { cleanup; exit 91; }
        cleanup
        if [[ "$(cat "$ROOT/scenario")" == shutdown-evidence ]]; then
            printf 'visible_prompt: owner=UserNotificationCenter window=fixture\n' > "$EVIDENCE/visible-incident.log"
        fi
        printf 'status=passed\n' > "$EVIDENCE/stopped.env"
        exit 0
    }
    trap finish TERM INT HUP
    trap cleanup EXIT
    printf 'stream_pid=%s\nvisible_pid=%s\n' "$STREAM" "$VISIBLE" > "$EVIDENCE/ready.env"
    wait "$STREAM" || true
    wait "$VISIBLE" || true
    GUARD
    cat > "$ROOT/resources/scripts/qualification-visible-prompt-scan.js" <<'SCAN'
    function run() { return "visible_prompt: owner=UserNotificationCenter window=fixture"; }
    SCAN
    cat > "$ROOT/bin/launchctl" <<'LAUNCH'
    #!/bin/bash
    set -eu
    printf '%s\n' "$*" >> "$GUI_LAUNCH_TEST_ROOT/launches"
    case "$1" in
        bootstrap)
            READY="$(find "$GUI_LAUNCH_TEST_ROOT/.build/qualification" -name ready.env)"
            [[ -f "$READY" ]] || exit 73
            if [[ "$(cat "$GUI_LAUNCH_TEST_ROOT/scenario")" == detector-lost ]]; then
                STREAM="$(sed -n 's/^stream_pid=//p' "$READY")"
                kill "$STREAM"
                for ATTEMPT in {1..100}; do
                    kill -0 "$STREAM" 2>/dev/null || break
                    sleep 0.01
                done
            fi
            STATUS="$(/usr/libexec/PlistBuddy -c 'Print :ProgramArguments:2' "$3")"
            printf '0\n' > "$STATUS"
            ;;
        bootout) ;;
        *) exit 74 ;;
    esac
    LAUNCH
    chmod +x "$ROOT/bin/launchctl" "$ROOT/resources/scripts/qualification-prompt-guard.sh"
    export GUI_LAUNCH_TEST_ROOT="$ROOT"
    export PATH="$ROOT/bin:$PATH"
    export DETOURS_GUI_TEST_DEADLINE=3
    /bin/bash "$ROOT/resources/scripts/gui-test.sh" --filter ClipboardManagerTests
    """#
}
