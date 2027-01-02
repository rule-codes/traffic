// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "traffic",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Traffic", targets: ["Traffic"]),
        .library(name: "Traffic PostgreSQL", targets: ["Traffic PostgreSQL"]),
        .library(name: "Traffic Test Support", targets: ["Traffic Test Support"]),
    ],
    traits: [
        .trait(name: "PostgreSQL", description: "Traffic PostgreSQL: the counts in the tables and views of a PostgreSQL database")
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/async", branch: "main", traits: ["Deque"]),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-3986", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-791", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-9110", branch: "main"),
        .package(url: "https://github.com/rule-codes/iso-4217", branch: "main"),
        .package(url: "https://github.com/rule-codes/iso-9075-2", branch: "main"),
        .package(url: "https://github.com/rule-codes/iso-9075-3", branch: "main", traits: ["Interface"]),
        .package(url: "https://github.com/rule-codes/money", branch: "main"),
        .package(url: "https://github.com/rule-codes/postgresql", branch: "main", traits: ["Socket"]),
        .package(url: "https://github.com/rule-codes/product", branch: "main", traits: ["Macro"]),
        .package(url: "https://github.com/rule-codes/sql", branch: "main"),
        .package(url: "https://github.com/rule-codes/throttle", branch: "main"),
        .package(url: "https://github.com/rule-codes/time", branch: "main"),
    ],
    targets: [
        .target(
            name: "Traffic",
            dependencies: [
                .product(name: "Async Channel", package: "async"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986"),
                .product(name: "IETF RFC 791", package: "ietf-rfc-791"),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
                .product(name: "ISO 4217", package: "iso-4217"),
                .product(name: "Money", package: "money"),
                .product(name: "Product Macro", package: "product"),
                .product(name: "Throttle", package: "throttle"),
                .product(name: "Time", package: "time"),
            ]
        ),
        .target(
            name: "Traffic PostgreSQL",
            dependencies: [
                .target(name: "Traffic"),
                .product(name: "Cardinal", package: "cardinal", condition: .when(traits: ["PostgreSQL"])),
                .product(name: "ISO 4217", package: "iso-4217", condition: .when(traits: ["PostgreSQL"])),
                .product(name: "ISO 9075-2", package: "iso-9075-2", condition: .when(traits: ["PostgreSQL"])),
                .product(name: "ISO 9075-3", package: "iso-9075-3", condition: .when(traits: ["PostgreSQL"])),
                .product(name: "Money", package: "money", condition: .when(traits: ["PostgreSQL"])),
                .product(name: "PostgreSQL", package: "postgresql", condition: .when(traits: ["PostgreSQL"])),
                .product(name: "PostgreSQL SQL", package: "postgresql", condition: .when(traits: ["PostgreSQL"])),
                .product(name: "SQL", package: "sql", condition: .when(traits: ["PostgreSQL"])),
                .product(name: "Time", package: "time", condition: .when(traits: ["PostgreSQL"])),
            ]
        ),
        .target(
            name: "Traffic Test Support",
            dependencies: [
                .target(name: "Traffic")
            ]
        ),
        .testTarget(
            name: "Traffic Tests",
            dependencies: [
                .target(name: "Traffic"),
                .target(name: "Traffic Test Support"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "IETF RFC 9110", package: "ietf-rfc-9110"),
                .product(name: "Throttle", package: "throttle"),
            ]
        ),
        .testTarget(
            name: "Traffic PostgreSQL Tests",
            dependencies: [
                .target(name: "Traffic"),
                .target(name: "Traffic Test Support"),
                .target(name: "Traffic PostgreSQL"),
                .product(name: "Cardinal", package: "cardinal", condition: .when(traits: ["PostgreSQL"])),
                .product(name: "ISO 4217", package: "iso-4217", condition: .when(traits: ["PostgreSQL"])),
                .product(name: "ISO 9075-2", package: "iso-9075-2", condition: .when(traits: ["PostgreSQL"])),
                .product(name: "ISO 9075-3", package: "iso-9075-3", condition: .when(traits: ["PostgreSQL"])),
                .product(name: "Money", package: "money", condition: .when(traits: ["PostgreSQL"])),
                .product(name: "PostgreSQL", package: "postgresql", condition: .when(traits: ["PostgreSQL"])),
                .product(name: "PostgreSQL Test Support", package: "postgresql", condition: .when(traits: ["PostgreSQL"])),
                .product(name: "PostgreSQL SQL", package: "postgresql", condition: .when(traits: ["PostgreSQL"])),
                .product(name: "SQL", package: "sql", condition: .when(traits: ["PostgreSQL"])),
                .product(name: "Time", package: "time", condition: .when(traits: ["PostgreSQL"])),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
