// swift-tools-version: 6.0
import PackageDescription

// The Mac app imports SwiftUI and AppKit, so that target is only in the graph
// on macOS. WinnerPickerCore and its tests stay available everywhere.
var targets: [Target] = [
    .target(
        name: "WinnerPickerCore"
    ),
    .testTarget(
        name: "WinnerPickerCoreTests",
        dependencies: ["WinnerPickerCore"]
    )
]

#if os(macOS)
targets.append(
    .executableTarget(
        name: "WinnerPicker",
        dependencies: ["WinnerPickerCore"]
    )
)
#endif

let package = Package(
    name: "WinnerPicker",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "WinnerPickerCore", type: .static, targets: ["WinnerPickerCore"])
    ],
    targets: targets
)
