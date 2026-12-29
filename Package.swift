// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Jarvis",
    platforms: [.macOS("14.2")],
    targets: [
        .binaryTarget(
            name: "whisper",
            url: "https://github.com/ggml-org/whisper.cpp/releases/download/b5907/whisper-b5907-xcframework.zip",
            checksum: "2482ad38f3c8f25a0521d284c9ad3e5838aaa812f57c936f32624b9b7b1bc36c"
        ),
        .executableTarget(name: "Jarvis", dependencies: ["whisper"]),
        .testTarget(name: "JarvisTests", dependencies: ["Jarvis"]),
    ]
)
