#!/usr/bin/env swift
// Standalone: pull one plate image from GitHub with URLSession (not the app).
// Run: swift tools/pull_github_image.swift
// Or: chmod +x tools/pull_github_image.swift && ./tools/pull_github_image.swift

import Foundation

#if canImport(AppKit)
import AppKit
#endif

let imageURL = URL(string: "https://raw.githubusercontent.com/jonkeegan/us-license-plates/main/plates/AK/Airforce.png")!

let semaphore = DispatchSemaphore(value: 0)
var ok = false
var report = ""

let task = URLSession.shared.dataTask(with: imageURL) { data, response, error in
    defer { semaphore.signal() }

    if let error {
        report = "Request failed: \(error.localizedDescription)"
        return
    }
    guard let http = response as? HTTPURLResponse else {
        report = "Response was not HTTP"
        return
    }
    guard (200 ... 299).contains(http.statusCode) else {
        report = "HTTP \(http.statusCode)"
        return
    }
    guard let data, data.count > 100 else {
        report = "Body missing or too small (\(data?.count ?? 0) bytes)"
        return
    }

    let out = FileManager.default.temporaryDirectory.appendingPathComponent("plate_pull_swift_Airforce.png")
    do {
        try data.write(to: out, options: .atomic)
        report = "Saved \(data.count) bytes → \(out.path)"
        #if canImport(AppKit)
        if NSImage(data: data) != nil {
            report += "\nAppKit: decoded as NSImage OK"
        } else {
            report += "\nAppKit: could not decode as NSImage"
        }
        #endif
        ok = true
    } catch {
        report = "Write failed: \(error.localizedDescription)"
    }
}

task.resume()
semaphore.wait()

print(report)
if !ok {
    exit(1)
}
