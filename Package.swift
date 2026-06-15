// swift-tools-version: 6.2
//
//  Package.swift
//  IPagingView
//
//  Created by ibabyblue on 2026/06/15.
//  Copyright © 2026 ibabyblue. All rights reserved.
//

import PackageDescription

let package = Package(
    name: "IPagingView",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "IPagingView", targets: ["IPagingView"]),
    ],
    targets: [
        .target(name: "IPagingView"),
        .testTarget(name: "IPagingViewTests", dependencies: ["IPagingView"]),
    ]
)
