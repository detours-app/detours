import Foundation
import XCTest

final class BuildCacheTests: XCTestCase {
    func testWholeUIRunIncludesSeparatelySeededCases() throws {
        let script = try String(contentsOfFile: "resources/scripts/qualification-workflows.sh", encoding: .utf8)
        let start = try XCTUnwrap(script.range(of: "run_installed_all() {"))
        let end = try XCTUnwrap(script.range(of: "run_installed_qualification_batch() {"))
        let runner = String(script[start.lowerBound..<end.lowerBound])
        for test in [
            "WindowPaneGeometryUITests/testOversizedSavedWindowFrameComesBackAtItsSavedSize",
            "WindowPaneGeometryUITests/testPoisonedSavedWindowFrameFallsBackWithoutJump",
            "WindowPaneGeometryUITests/testPoisonedSplitDefaultsFallBackWithoutUnusablePanes",
            "ChromePolishUITests/testSidebarMountedVolumesExposeEject",
            "QuietProCaptureTests/testCaptureAccessibilityScenes",
        ] {
            XCTAssertTrue(runner.contains("-skip-testing:DetoursUITests/\(test)"), "\(test) must be left out of the shared batch")
            XCTAssertEqual(runner.components(separatedBy: test).count, 3, "\(test) must also run with its seed")
        }
        XCTAssertTrue(runner.contains("run_installed_once session LOCAL_ROOT 1"))
        XCTAssertTrue(runner.contains("\"\" LOCAL_ROOT \"$DETOURS_SEEDED_CASE\""))
    }

    func testBundleUsesTheExecutableReportedByTheCurrentBuild() throws {
        let script = try String(contentsOfFile: "resources/scripts/build.sh", encoding: .utf8)
        XCTAssertTrue(script.contains("swift build \"${BUILD_ARGS[@]}\""))
        XCTAssertTrue(script.contains("BUILT_DIRECTORY=$(swift build \"${BUILD_ARGS[@]}\" --show-bin-path)"))
        XCTAssertTrue(script.contains("BUILT_BINARY=\"$BUILT_DIRECTORY/Detours\""))
        XCTAssertFalse(script.contains("BUILT_BINARY=\".build/"))
        let helper = try String(contentsOfFile: "resources/scripts/build-server-darwin.sh", encoding: .utf8)
        XCTAssertTrue(helper.contains("BUILT_DIRECTORY=$(swift build \"${BUILD_ARGS[@]}\" --show-bin-path)"))
        XCTAssertTrue(helper.contains("cp \"$BUILT_DIRECTORY/detours-server\" \"$SERVER_BINARY\""))
        XCTAssertFalse(helper.contains(".build/apple/Products/Release"))
        let cache = try String(contentsOfFile: "resources/scripts/server-cache-hash.sh", encoding: .utf8)
        XCTAssertTrue(cache.contains("shasum -a 256 resources/scripts/build-server-darwin.sh"))
    }

    func testHashTriggersRebuildWhenSourceChanges() throws {
        let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        let serverProbe = root
            .appendingPathComponent("src/Server", isDirectory: true)
            .appendingPathComponent(".build-cache-test-\(UUID().uuidString).swift")
        let unrelatedProbe = root
            .appendingPathComponent("src/Detours", isDirectory: true)
            .appendingPathComponent(".build-cache-test-\(UUID().uuidString).swift")
        defer {
            try? FileManager.default.removeItem(at: serverProbe)
            try? FileManager.default.removeItem(at: unrelatedProbe)
        }

        let initialHash = try serverCacheHash()

        try "let serverCacheProbe = 1\n".write(to: serverProbe, atomically: true, encoding: .utf8)
        let changedServerHash = try serverCacheHash()
        XCTAssertNotEqual(initialHash, changedServerHash)

        try FileManager.default.removeItem(at: serverProbe)
        let restoredHash = try serverCacheHash()
        XCTAssertEqual(initialHash, restoredHash)

        try "let unrelatedCacheProbe = 1\n".write(to: unrelatedProbe, atomically: true, encoding: .utf8)
        let unrelatedHash = try serverCacheHash()
        XCTAssertEqual(initialHash, unrelatedHash)
    }

    func testBuildRequiresLinuxAndDarwinHelpers() throws {
        let script = try String(contentsOfFile: "resources/scripts/build.sh", encoding: .utf8)

        XCTAssertTrue(script.contains("detours-server-x86_64-linux"))
        XCTAssertTrue(script.contains("detours-server-x86_64-darwin"))
        XCTAssertTrue(script.contains("build-server-linux.sh"))
        XCTAssertTrue(script.contains("build-server-darwin.sh"))
        XCTAssertTrue(script.contains("Contents/Resources/Servers"))
    }

    func testClientOnlyTestManifestChangeKeepsHelperCache() throws {
        let source = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        let fixture = try createTempDirectory()
        defer { cleanupTempDirectory(fixture) }
        for relative in ["src", "Tests", "resources/fixtures/rar", "resources/fixtures/content-search"] {
            let destination = fixture.appendingPathComponent(relative)
            try FileManager.default.createDirectory(at: destination.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            try FileManager.default.copyItem(at: source.appendingPathComponent(relative), to: destination)
        }
        let scripts = fixture.appendingPathComponent("resources/scripts")
        try FileManager.default.createDirectory(at: scripts, withIntermediateDirectories: true)
        for script in ["server-cache-hash.sh", "build-server-linux.sh", "build-server-darwin.sh"] {
            try FileManager.default.copyItem(at: source.appendingPathComponent("resources/scripts/" + script),
                                             to: scripts.appendingPathComponent(script))
        }
        let manifest = try String(contentsOf: source.appendingPathComponent("Package.swift"), encoding: .utf8)
        let fixtureManifest = fixture.appendingPathComponent("Package.swift")
        try manifest.write(to: fixtureManifest, atomically: true, encoding: .utf8)
        let before = try serverCacheHash(in: fixture)
        let clientOnly = manifest.replacingOccurrences(of: "\"Automation\"", with: "\"AutomationClientOnly\"")
        XCTAssertNotEqual(manifest, clientOnly)
        try clientOnly.write(to: fixtureManifest, atomically: true, encoding: .utf8)
        XCTAssertEqual(before, try serverCacheHash(in: fixture))
    }

    func testBuildScriptCopiesPreviewAssetsAndChecksRequiredFiles() throws {
        let script = try String(contentsOfFile: "resources/scripts/build.sh", encoding: .utf8)

        XCTAssertTrue(script.contains("check_preview_assets"))
        XCTAssertTrue(script.contains("resources/PreviewAssets"))
        XCTAssertTrue(script.contains("Contents/Resources/PreviewAssets"))
        XCTAssertTrue(script.contains("manifest.json"))
        XCTAssertTrue(script.contains("markdown-it.min.js"))
        XCTAssertTrue(script.contains("dompurify.min.js"))
        XCTAssertTrue(script.contains("highlight.min.js"))
        XCTAssertTrue(script.contains("markdown-renderer.js"))
        XCTAssertTrue(script.contains("preview-runtime.js"))
        XCTAssertTrue(script.contains("preview-lazy.js"))
        XCTAssertTrue(script.contains("preview.css"))
    }

    func testBuiltAppDeclaresProtectedFileLocationUsageDescriptions() throws {
        let script = try String(contentsOfFile: "resources/scripts/build.sh", encoding: .utf8)
        let requiredUsageDescriptions = [
            "NSDesktopFolderUsageDescription",
            "NSDocumentsFolderUsageDescription",
            "NSDownloadsFolderUsageDescription",
            "NSFileProviderDomainUsageDescription",
            "NSNetworkVolumesUsageDescription",
            "NSRemovableVolumesUsageDescription",
        ]

        for key in requiredUsageDescriptions {
            XCTAssertTrue(script.contains("<key>\(key)</key>"), "Missing \(key) from generated Info.plist")
        }
    }

    func testGeneratedHelpersIgnored() throws {
        XCTAssertTrue(try isIgnored("resources/Servers/detours-server-x86_64-linux"))
        XCTAssertTrue(try isIgnored("resources/Servers/detours-server-x86_64-darwin"))
        XCTAssertTrue(try isIgnored("resources/Servers/.cache-hash"))
        XCTAssertTrue(try isIgnored("resources/Servers/.cache-hash-linux"))
        XCTAssertTrue(try isIgnored("resources/Servers/.cache-hash-darwin"))
    }

    private func serverCacheHash(in directory: URL? = nil) throws -> String {
        let process = Process()
        let output = Pipe()
        let error = Pipe()
        process.executableURL = URL(fileURLWithPath: "/bin/bash")
        process.arguments = ["resources/scripts/server-cache-hash.sh"]
        process.currentDirectoryURL = directory
        process.standardOutput = output
        process.standardError = error

        try process.run()
        process.waitUntilExit()

        let stderr = String(data: error.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        XCTAssertEqual(process.terminationStatus, 0, stderr)
        return String(data: output.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    private func isIgnored(_ path: String) throws -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        process.arguments = ["check-ignore", "-q", path]
        try process.run()
        process.waitUntilExit()
        return process.terminationStatus == 0
    }
}
