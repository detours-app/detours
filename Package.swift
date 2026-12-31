// swift-tools-version: 6.2

import Foundation
import PackageDescription

let detoursSwiftSettings: [SwiftSetting] = {
    var settings: [SwiftSetting] = [
        .unsafeFlags(["-Xfrontend", "-disable-dynamic-actor-isolation"])
    ]
    guard ProcessInfo.processInfo.environment["DETOURS_SCREENSHOT_FIXTURES"] == "1" else {
        return settings
    }
    settings.append(.define("DETOURS_SCREENSHOT_FIXTURES"))
    return settings
}()

let package = Package(
    name: "Detours",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "Detours", targets: ["Detours"]),
        .executable(name: "detours-server", targets: ["detours-server"]),
        .library(name: "DetoursProcess", targets: ["DetoursProcess"]),
        .library(name: "QualificationSupport", targets: ["QualificationSupport"]),
        .executable(name: "detours-qualification-guard", targets: ["detours-qualification-guard"]),
        .executable(
            name: "detours-qualification-smb-mounter",
            targets: ["detours-qualification-smb-mounter"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle.git", exact: "2.11.2")
    ],
    targets: [
        .target(
            name: "SevenZip", path: "src/SevenZip",
            exclude: ["README.md", "License.txt", "copying.txt", "unRarLicense.txt"]
        ),
        .target(name: "ArchiveStreamBridge", dependencies: ["SevenZip"], path: "src/ArchiveStreamBridge"),
        .target(name: "FilesystemPrimitives", path: "src/FilesystemPrimitives"),
        .target(
            name: "RemoteOperationSupport",
            dependencies: ["FilesystemPrimitives"],
            path: "src/RemoteOperationSupport"
        ),
        .target(
            name: "DetoursProcess",
            dependencies: ["ArchiveStreamBridge", "RemoteOperationSupport"],
            path: "src/Shared",
            linkerSettings: [
                .linkedLibrary("util", .when(platforms: [.linux]))
            ]
        ),
        .target(
            name: "QualificationSupport",
            path: "src/QualificationSupport"
        ),
        .executableTarget(
            name: "detours-qualification-guard",
            dependencies: ["QualificationSupport"],
            path: "src/QualificationGuard"
        ),
        .executableTarget(
            name: "detours-qualification-smb-mounter",
            path: "src/QualificationSMBMounter"
        ),
        .executableTarget(
            name: "Detours",
            dependencies: [
                "DetoursProcess", "RemoteOperationSupport",
                .product(name: "Sparkle", package: "Sparkle")
            ],
            path: "src/Detours",
            swiftSettings: detoursSwiftSettings,
            linkerSettings: [.unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"])]
        ),
        .executableTarget(
            name: "detours-server",
            dependencies: ["DetoursProcess", "RemoteOperationSupport"],
            path: "src/Server"
        ),
        .testTarget(
            name: "DetoursTests",
            dependencies: ["Detours", "DetoursProcess", "RemoteOperationSupport", "QualificationSupport", "detours-server"],
            path: "Tests",
            exclude: ["TEST_LOG.md", "UITests", "DetoursProcessTests", "Automation"]
        ),
        .testTarget(
            name: "DetoursProcessTests",
            dependencies: ["DetoursProcess"],
            path: "Tests/DetoursProcessTests"
        ),
    ],
    cxxLanguageStandard: .cxx17
)
