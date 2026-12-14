// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "RestEye",
    platforms: [.macOS(.v13)],
    products: [.executable(name: "RestEye", targets: ["RestEye"])],
    targets: [.executableTarget(name: "RestEye", resources: [.copy("Resources")])]
)
