import Foundation
import XCTest
import DetoursProcess
@testable import Detours

final class GUIJobLauncherTests: XCTestCase {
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
}
