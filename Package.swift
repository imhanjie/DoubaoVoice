// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "DoubaoVoice",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "DoubaoVoice", targets: ["DoubaoVoice"])
    ],
    targets: [
        .target(
            name: "DoubaoVoiceCore",
            path: "Sources/DoubaoVoiceCore"
        ),
        .executableTarget(
            name: "DoubaoVoice",
            dependencies: ["DoubaoVoiceCore"],
            path: "Sources/DoubaoVoice"
        ),
        .testTarget(
            name: "DoubaoVoiceTests",
            dependencies: ["DoubaoVoiceCore"],
            path: "Tests/DoubaoVoiceTests"
        )
    ]
)
