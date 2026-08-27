import Foundation

public struct PlateRecord: Decodable, Identifiable, Hashable, Sendable {
    public let stateName: String
    public let imageName: String
    public let plateTitle: String

    public var id: String { imageName }

    enum CodingKeys: String, CodingKey {
        case stateName
        case state
        case imageName
        case image
        case plateTitle
        case plate_title
        case plateImg
        case plate_img
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let value = try container.decodeIfPresent(String.self, forKey: .stateName) {
            stateName = value
        } else {
            stateName = try container.decode(String.self, forKey: .state)
        }

        if let value = try container.decodeIfPresent(String.self, forKey: .imageName) {
            imageName = value
        } else if let value = try container.decodeIfPresent(String.self, forKey: .plateImg) {
            imageName = value
        } else if let value = try container.decodeIfPresent(String.self, forKey: .plate_img) {
            imageName = value
        } else {
            imageName = try container.decode(String.self, forKey: .image)
        }

        if let value = try container.decodeIfPresent(String.self, forKey: .plateTitle) {
            plateTitle = value
        } else {
            plateTitle = try container.decodeIfPresent(String.self, forKey: .plate_title) ?? ""
        }
    }

    public init(stateName: String, imageName: String, plateTitle: String) {
        self.stateName = stateName
        self.imageName = imageName
        self.plateTitle = plateTitle
    }

    public var assetImageName: String {
        assetImageCandidates.first ?? imageName
    }

    public var assetImageCandidates: [String] {
        let url = URL(fileURLWithPath: imageName)
        let trimmed = url.deletingPathExtension().lastPathComponent
        if trimmed.isEmpty || trimmed == imageName {
            return [imageName]
        }
        return [imageName, trimmed]
    }

    public var stateFolderName: String {
        let normalized = stateName
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ".", with: "")
            .uppercased()
        if normalized.count == 2 { return normalized }
        return Self.stateNameToPostal[normalized] ?? normalized
    }

    private static let stateNameToPostal: [String: String] = [
        "ALABAMA": "AL", "ALASKA": "AK", "ARIZONA": "AZ", "ARKANSAS": "AR",
        "CALIFORNIA": "CA", "COLORADO": "CO", "CONNECTICUT": "CT", "DELAWARE": "DE",
        "FLORIDA": "FL", "GEORGIA": "GA", "HAWAII": "HI", "IDAHO": "ID",
        "ILLINOIS": "IL", "INDIANA": "IN", "IOWA": "IA", "KANSAS": "KS",
        "KENTUCKY": "KY", "LOUISIANA": "LA", "MAINE": "ME", "MARYLAND": "MD",
        "MASSACHUSETTS": "MA", "MICHIGAN": "MI", "MINNESOTA": "MN", "MISSISSIPPI": "MS",
        "MISSOURI": "MO", "MONTANA": "MT", "NEBRASKA": "NE", "NEVADA": "NV",
        "NEW HAMPSHIRE": "NH", "NEW JERSEY": "NJ", "NEW MEXICO": "NM", "NEW YORK": "NY",
        "NORTH CAROLINA": "NC", "NORTH DAKOTA": "ND", "OHIO": "OH", "OKLAHOMA": "OK",
        "OREGON": "OR", "PENNSYLVANIA": "PA", "RHODE ISLAND": "RI", "SOUTH CAROLINA": "SC",
        "SOUTH DAKOTA": "SD", "TENNESSEE": "TN", "TEXAS": "TX", "UTAH": "UT",
        "VERMONT": "VT", "VIRGINIA": "VA", "WASHINGTON": "WA", "WEST VIRGINIA": "WV",
        "WISCONSIN": "WI", "WYOMING": "WY", "DISTRICT OF COLUMBIA": "DC"
    ]

    public var remoteImageURLs: [URL] {
        let encodedState = stateFolderName.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed)
        let encodedImage = imageName.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed)

        guard let encodedState, let encodedImage else { return [] }

        return [
            URL(string: "https://cdn.jsdelivr.net/gh/jonkeegan/us-license-plates@main/plates/\(encodedState)/\(encodedImage)"),
            URL(string: "https://raw.githubusercontent.com/jonkeegan/us-license-plates/main/plates/\(encodedState)/\(encodedImage)")
        ].compactMap { $0 }
    }
}
