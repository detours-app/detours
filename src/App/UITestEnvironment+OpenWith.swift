import Foundation

extension UITestEnvironment {
    struct OpenWithSource: Codable {
        let name: String
        let path: String
        let hostID: UUID?
        let isDirectory: Bool
    }

    struct OpenWithRecord: Codable {
        let application: String
        let sources: [OpenWithSource]
        let urls: [String]
        let route: String
    }

    @MainActor
    static func recordOpenWithLaunch(_ launch: OpenWithLaunch) throws {
        guard recordsOpenedItems, let directory = controlDirectory else {
            throw FileProviderError.unsupportedOperation("Open With recording requires the UI test control directory.")
        }
        let url = directory.appendingPathComponent(".detours-open-with-history.json")
        var records: [OpenWithRecord] = []
        if FileManager.default.fileExists(atPath: url.path) {
            records = try JSONDecoder().decode([OpenWithRecord].self, from: Data(contentsOf: url))
        }
        let sources = launch.items.map { item -> OpenWithSource in
            switch item.location {
            case .local(let url):
                return OpenWithSource(name: item.name, path: url.path, hostID: nil, isDirectory: item.isNavigableFolder)
            case .remote(let hostID, let path):
                return OpenWithSource(name: item.name, path: path, hostID: hostID, isDirectory: item.isNavigableFolder)
            }
        }
        records.append(OpenWithRecord(application: launch.applicationURL.path, sources: sources,
                                      urls: launch.urls.map(\.absoluteString), route: launch.route.rawValue))
        try JSONEncoder().encode(records).write(to: url, options: .atomic)
    }
}
