// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "DuoTravel",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(name: "DuoTravel", targets: ["DuoTravel"]),
    ],
    dependencies: [
        .package(url: "https://github.com/supabase-community/supabase-swift.git", from: "2.0.0"),
    ],
    targets: [
        .target(
            name: "DuoTravel",
            dependencies: [
                .product(name: "Supabase", package: "supabase-swift"),
            ],
            path: "DuoTravel/Sources"
        ),
    ]
)
