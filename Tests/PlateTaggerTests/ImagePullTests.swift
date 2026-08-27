import XCTest
import PlateTagCore

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// Verifies `plate_real.json` decodes and remote plate images load from GitHub / CDN URLs
/// built by `PlateRecord.remoteImageURLs`.
final class ImagePullTests: XCTestCase {

    // MARK: - JSON

    func testPlateRealJSONDecodes() throws {
        let plates = try Self.loadAllPlates()
        XCTAssertGreaterThanOrEqual(plates.count, 8300, "Expected ~8331 rows from us-license-plates.csv")
        XCTAssertEqual(plates.first?.stateName, "AK")
        XCTAssertEqual(plates.first?.imageName, "Airforce.png")
    }

    // MARK: - Image pull (network)

    func testFirstPlateImagePullsFromRawGitHub() async throws {
        let plate = try XCTUnwrap(try Self.loadAllPlates().first)
        try await Self.assertImageLoads(from: plate, pickingHostContaining: "raw.githubusercontent.com")
    }

    func testFirstPlateImagePullsFromJsDelivr() async throws {
        let plate = try XCTUnwrap(try Self.loadAllPlates().first)
        try await Self.assertImageLoads(from: plate, pickingHostContaining: "cdn.jsdelivr.net")
    }

    // MARK: - Helpers

    private static func loadAllPlates() throws -> [PlateRecord] {
        let url = try XCTUnwrap(
            plateRealJSONURL(),
            "Could not find plate_real.json. It should sit next to Package.swift in the package root."
        )
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode([PlateRecord].self, from: data)
    }

    private static func assertImageLoads(
        from plate: PlateRecord,
        pickingHostContaining hostFragment: String
    ) async throws {
        let urls = plate.remoteImageURLs
        XCTAssertFalse(urls.isEmpty, "PlateRecord should produce at least one URL")

        let target = try XCTUnwrap(
            urls.first { $0.host?.contains(hostFragment) == true },
            "No URL with host containing \(hostFragment). Got: \(urls.map(\.absoluteString))"
        )

        var request = URLRequest(url: target)
        request.timeoutInterval = 45

        let (imageData, response) = try await URLSession.shared.data(for: request)
        let http = try XCTUnwrap(response as? HTTPURLResponse)
        XCTAssertEqual(http.statusCode, 200, "URL: \(target.absoluteString)")
        XCTAssertGreaterThan(imageData.count, 1000, "Expected image body, not an empty or tiny error page")

        #if canImport(UIKit)
        XCTAssertNotNil(UIImage(data: imageData), "Bytes should decode as UIImage (PNG/GIF/JPEG)")
        #elseif canImport(AppKit)
        XCTAssertNotNil(NSImage(data: imageData), "Bytes should decode as NSImage (PNG/GIF/JPEG)")
        #else
        XCTFail("Need UIKit or AppKit to verify image decode")
        #endif
    }

    /// Walks up from this file until `plate_real.json` is found (repository / package root).
    private static func plateRealJSONURL() -> URL? {
        var dir = URL(fileURLWithPath: #filePath, isDirectory: false).deletingLastPathComponent()
        for _ in 0 ..< 10 {
            let candidate = dir.appendingPathComponent("plate_real.json")
            if FileManager.default.fileExists(atPath: candidate.path) {
                return candidate
            }
            guard dir.path != "/" else { break }
            dir.deleteLastPathComponent()
        }
        return nil
    }
}
