// In Xcode: add the local Swift package (this folder with Package.swift), product "PlateTagCore", to your app target.
// Add `plate_real.json` to the app target → Build Phases → Copy Bundle Resources.
import SwiftUI
import PlateTagCore

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

@main
struct PlateTaggerApp: App {
    @StateObject private var store = PlateTagStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
        }
    }
}

struct TagAssignment: Codable, Hashable {
    var tags: [String]
    var reviewedAt: Date
}

final class PlateTagStore: ObservableObject {
    @Published var plates: [PlateRecord] = []
    @Published var assignments: [String: TagAssignment] = [:]
    @Published var currentIndex: Int = 0
    @Published var errorMessage: String?
    @Published var onlyShowUntagged = false

    let suggestedTags: [String] = [
        "Standard",
        "College",
        "Veteran",
        "Disabled",
        "Military",
        "Government",
        "Organization",
        "Professional",
        "Specialty",
        "Niche"
    ]

    init() {
        loadPlates()
        loadAssignments()
    }

    var visiblePlates: [PlateRecord] {
        if onlyShowUntagged {
            return plates.filter { assignments[$0.id]?.tags.isEmpty != false }
        }
        return plates
    }

    var currentPlate: PlateRecord? {
        let list = visiblePlates
        guard !list.isEmpty else { return nil }

        let safeIndex = min(max(currentIndex, 0), list.count - 1)
        if safeIndex != currentIndex {
            currentIndex = safeIndex
        }

        return list[safeIndex]
    }

    var progressText: String {
        let reviewedCount = assignments.values.filter { !$0.tags.isEmpty }.count
        return "\(reviewedCount) tagged / \(plates.count) total"
    }

    func tags(for plate: PlateRecord) -> [String] {
        assignments[plate.id]?.tags ?? []
    }

    func setTag(_ tag: String, selected: Bool, for plate: PlateRecord) {
        var currentTags = Set(tags(for: plate))

        if selected {
            currentTags.insert(cleanTag(tag))
        } else {
            currentTags.remove(cleanTag(tag))
        }

        save(tags: Array(currentTags).sorted(), for: plate)
    }

    func addCustomTag(_ tag: String, to plate: PlateRecord) {
        let cleaned = cleanTag(tag)
        guard !cleaned.isEmpty else { return }

        var currentTags = Set(tags(for: plate))
        currentTags.insert(cleaned)
        save(tags: Array(currentTags).sorted(), for: plate)
    }

    func removeTag(_ tag: String, from plate: PlateRecord) {
        var currentTags = Set(tags(for: plate))
        currentTags.remove(tag)
        save(tags: Array(currentTags).sorted(), for: plate)
    }

    func nextPlate() {
        guard !visiblePlates.isEmpty else { return }
        currentIndex = min(currentIndex + 1, visiblePlates.count - 1)
    }

    func previousPlate() {
        guard !visiblePlates.isEmpty else { return }
        currentIndex = max(currentIndex - 1, 0)
    }

    func jumpToFirstUntagged() {
        let list = visiblePlates
        if let index = list.firstIndex(where: { assignments[$0.id]?.tags.isEmpty != false }) {
            currentIndex = index
        }
    }

    func exportURL() -> URL {
        documentsDirectory().appendingPathComponent("plate-tags.json")
    }

    private func save(tags: [String], for plate: PlateRecord) {
        assignments[plate.id] = TagAssignment(tags: tags, reviewedAt: Date())
        persistAssignments()
    }

    private func cleanTag(_ tag: String) -> String {
        tag.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func loadPlates() {
        let resourceBaseName = "plate_real"
        let bundles = resourceBundles()

        let url = bundles.lazy
            .flatMap { bundle -> [URL] in
                [
                    bundle.url(forResource: resourceBaseName, withExtension: "json"),
                    bundle.urls(forResourcesWithExtension: "json", subdirectory: nil)?
                        .first(where: { $0.lastPathComponent == "\(resourceBaseName).json" })
                ].compactMap { $0 }
            }
            .first

        guard let url else {
            let names = bundles
                .flatMap { $0.urls(forResourcesWithExtension: "json", subdirectory: nil) ?? [] }
                .map(\.lastPathComponent)
                .sorted()
                .joined(separator: ", ")
            plates = []
            errorMessage = """
            Missing \(resourceBaseName).json in the app bundle. Add the file from this repo folder to your target’s “Copy Bundle Resources”.
            JSON files currently in bundle: \(names.isEmpty ? "none" : names)
            """
            return
        }

        do {
            let data = try Data(contentsOf: url)
            plates = try JSONDecoder().decode([PlateRecord].self, from: data)
        } catch {
            errorMessage = "Could not load \(url.lastPathComponent): \(error.localizedDescription)"
            plates = []
        }
    }

    private func loadAssignments() {
        let url = exportURL()
        guard FileManager.default.fileExists(atPath: url.path) else { return }

        do {
            let data = try Data(contentsOf: url)
            assignments = try JSONDecoder().decode([String: TagAssignment].self, from: data)
        } catch {
            errorMessage = "Could not read saved tags: \(error.localizedDescription)"
        }
    }

    private func persistAssignments() {
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(assignments)
            try data.write(to: exportURL(), options: .atomic)
        } catch {
            errorMessage = "Could not save tags: \(error.localizedDescription)"
        }
    }

    private func documentsDirectory() -> URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    private func resourceBundles() -> [Bundle] {
        [Bundle.main]
    }
}

struct ContentView: View {
    @EnvironmentObject private var store: PlateTagStore
    @State private var customTag = ""

    var body: some View {
        NavigationStack {
            Group {
                if let plate = store.currentPlate {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 20) {
                            header
                            plateImage(for: plate)
                            details(for: plate)
                            suggestedTagSection(for: plate)
                            currentTagsSection(for: plate)
                            customTagSection(for: plate)
                            controls
                            exportSection
                        }
                        .padding()
                    }
                } else {
                    ContentUnavailableView(
                        "No Plates Available",
                        systemImage: "car.fill",
                        description: Text(store.errorMessage ?? "Load your plate data to begin tagging.")
                    )
                    .padding()
                }
            }
            .navigationTitle("Plate Tagger")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Toggle("Untagged Only", isOn: $store.onlyShowUntagged)
                        .toggleStyle(.switch)
                        .onChange(of: store.onlyShowUntagged, initial: false) { _, _ in
                            store.currentIndex = 0
                        }
                }
            }
            .alert("Notice", isPresented: Binding(
                get: { store.errorMessage != nil },
                set: { if !$0 { store.errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(store.errorMessage ?? "")
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(store.progressText)
                .font(.headline)

            if !store.visiblePlates.isEmpty {
                Text("Showing \(store.currentIndex + 1) of \(store.visiblePlates.count)")
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func plateImage(for plate: PlateRecord) -> some View {
        return Group {
            if !plate.remoteImageURLs.isEmpty {
                RemotePlateImageView(urls: plate.remoteImageURLs)
            } else {
                missingImageView(message: "Could not build image URL")
            }
        }
    }

    private func missingImageView(message: String) -> some View {
        RoundedRectangle(cornerRadius: 16)
            .fill(Color(.secondarySystemBackground))
            .frame(height: 220)
            .overlay {
                VStack(spacing: 8) {
                    Image(systemName: "photo")
                        .font(.largeTitle)
                    Text("Image failed to load")
                        .font(.headline)
                    Text(message)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                        .font(.caption)
                }
                .padding()
            }
    }

    private func details(for plate: PlateRecord) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(plate.stateName)
                .font(.title2.bold())

            Text(plate.imageName)
                .font(.caption)
                .foregroundStyle(.secondary)

            Text(plate.remoteImageURLs.first?.absoluteString ?? "No remote image URL")
                .font(.caption2)
                .foregroundStyle(.secondary)

            if !plate.plateTitle.isEmpty {
                Text(plate.plateTitle)
            }
        }
    }

    private func suggestedTagSection(for plate: PlateRecord) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Suggested Tags")
                .font(.headline)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), spacing: 10)], spacing: 10) {
                ForEach(store.suggestedTags, id: \.self) { tag in
                    let isSelected = store.tags(for: plate).contains(tag)

                    Button {
                        store.setTag(tag, selected: !isSelected, for: plate)
                    } label: {
                        HStack {
                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                            Text(tag)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(isSelected ? Color.blue.opacity(0.18) : Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func currentTagsSection(for plate: PlateRecord) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Current Tags")
                .font(.headline)

            if store.tags(for: plate).isEmpty {
                Text("No tags yet.")
                    .foregroundStyle(.secondary)
            } else {
                FlowLayout(items: store.tags(for: plate)) { tag in
                    HStack(spacing: 8) {
                        Text(tag)
                        Button {
                            store.removeTag(tag, from: plate)
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(Capsule())
                }
            }
        }
    }

    private func customTagSection(for plate: PlateRecord) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Custom Tag")
                .font(.headline)

            HStack {
                TextField("Add a custom tag", text: $customTag)
                    .textFieldStyle(.roundedBorder)

                Button("Add") {
                    store.addCustomTag(customTag, to: plate)
                    customTag = ""
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }

    private var controls: some View {
        HStack(spacing: 12) {
            Button("Previous") {
                store.previousPlate()
            }
            .buttonStyle(.bordered)

            Button("Next") {
                store.nextPlate()
            }
            .buttonStyle(.borderedProminent)

            Button("First Untagged") {
                store.jumpToFirstUntagged()
            }
            .buttonStyle(.bordered)
        }
    }

    private var exportSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Saved Output")
                .font(.headline)

            Text(store.exportURL().path)
                .font(.caption)
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
        }
    }
}

struct FlowLayout<Data: RandomAccessCollection, Content: View>: View where Data.Element: Hashable {
    let items: Data
    let content: (Data.Element) -> Content

    init(items: Data, @ViewBuilder content: @escaping (Data.Element) -> Content) {
        self.items = items
        self.content = content
    }

    var body: some View {
        GeometryReader { geometry in
            self.generateContent(in: geometry)
        }
        .frame(minHeight: 10)
    }

    private func generateContent(in geometry: GeometryProxy) -> some View {
        var width = CGFloat.zero
        var height = CGFloat.zero

        return ZStack(alignment: .topLeading) {
            ForEach(Array(items), id: \.self) { item in
                content(item)
                    .padding(4)
                    .alignmentGuide(.leading) { dimension in
                        if abs(width - dimension.width) > geometry.size.width {
                            width = 0
                            height -= dimension.height
                        }
                        let result = width
                        if item == items.last {
                            width = 0
                        } else {
                            width -= dimension.width
                        }
                        return result
                    }
                    .alignmentGuide(.top) { _ in
                        let result = height
                        if item == items.last {
                            height = 0
                        }
                        return result
                    }
            }
        }
    }
}

struct RemotePlateImageView: View {
    let urls: [URL]
    @StateObject private var loader = RemoteImageLoader()

    var body: some View {
        Group {
            if let image = loader.image {
                image
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity)
                    .frame(height: 220)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            } else if let errorMessage = loader.errorMessage {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(.secondarySystemBackground))
                    .frame(height: 220)
                    .overlay {
                        VStack(spacing: 8) {
                            Image(systemName: "photo")
                                .font(.largeTitle)
                            Text("Image failed to load")
                                .font(.headline)
                            Text(errorMessage)
                                .multilineTextAlignment(.center)
                                .foregroundStyle(.secondary)
                                .font(.caption)
                            ForEach(urls, id: \.absoluteString) { url in
                                Text(url.absoluteString)
                                    .multilineTextAlignment(.center)
                                    .foregroundStyle(.secondary)
                                    .font(.caption2)
                            }
                        }
                        .padding()
                    }
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .frame(height: 220)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            }
        }
        .task(id: urls.map(\.absoluteString).joined(separator: "|")) {
            await loader.load(from: urls)
        }
    }
}

@MainActor
final class RemoteImageLoader: ObservableObject {
    @Published var image: Image?
    @Published var errorMessage: String?

    func load(from urls: [URL]) async {
        image = nil
        errorMessage = nil

        for url in urls {
            do {
                var request = URLRequest(url: url)
                request.cachePolicy = .reloadIgnoringLocalCacheData
                request.timeoutInterval = 30

                let (data, response) = try await URLSession.shared.data(for: request)
                if let httpResponse = response as? HTTPURLResponse, !(200...299).contains(httpResponse.statusCode) {
                    errorMessage = "HTTP \(httpResponse.statusCode)"
                    continue
                }

                #if canImport(UIKit)
                if let uiImage = UIImage(data: data) {
                    image = Image(uiImage: uiImage)
                    return
                } else {
                    errorMessage = "Downloaded data was not a valid image."
                }
                #elseif canImport(AppKit)
                if let nsImage = NSImage(data: data) {
                    image = Image(nsImage: nsImage)
                    return
                } else {
                    errorMessage = "Downloaded data was not a valid image."
                }
                #else
                errorMessage = "This platform cannot decode remote images."
                return
                #endif
            } catch {
                errorMessage = error.localizedDescription
            }
        }

        if errorMessage == nil {
            errorMessage = "Image failed to load from all configured hosts."
        }
    }
}
