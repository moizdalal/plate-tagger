import Foundation

#if canImport(AppKit)
import AppKit
#endif

@main
enum ImagePullProbe {
    static func main() async {
        let imageURL = URL(string: "https://raw.githubusercontent.com/jonkeegan/us-license-plates/main/plates/AK/Airforce.png")!

        do {
            var request = URLRequest(url: imageURL)
            request.timeoutInterval = 60
            let (data, response) = try await URLSession.shared.data(for: request)

            guard let http = response as? HTTPURLResponse else {
                fputs("Not an HTTP response\n", stderr)
                exit(1)
            }
            guard (200 ... 299).contains(http.statusCode) else {
                fputs("HTTP \(http.statusCode)\n", stderr)
                exit(1)
            }
            guard data.count > 100 else {
                fputs("Body too small: \(data.count) bytes\n", stderr)
                exit(1)
            }

            let out = FileManager.default.temporaryDirectory.appendingPathComponent("plate_pull_swift_Airforce.png")
            try data.write(to: out, options: .atomic)
            print("Saved \(data.count) bytes → \(out.path)")

            #if canImport(AppKit)
            if NSImage(data: data) != nil {
                print("AppKit: NSImage decode OK")
            } else {
                print("AppKit: NSImage decode failed")
            }
            #endif
        } catch {
            fputs("Error: \(error.localizedDescription)\n", stderr)
            exit(1)
        }
    }
}
