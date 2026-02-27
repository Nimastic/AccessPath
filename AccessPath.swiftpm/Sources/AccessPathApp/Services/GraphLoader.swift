import Foundation

enum GraphLoaderError: LocalizedError {
    case missingResource(String)
    case decodingFailed(String)

    var errorDescription: String? {
        switch self {
        case .missingResource(let filename):
            return "Could not locate bundled graph resource: \(filename).json"
        case .decodingFailed(let filename):
            return "Could not decode graph resource: \(filename).json"
        }
    }
}

enum GraphLoader {
    static func loadGraph(filename: String) throws -> CampusGraph {
        guard let url = graphResourceURL(filename: filename) else {
            throw GraphLoaderError.missingResource(filename)
        }

        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()

        do {
            return try decoder.decode(CampusGraph.self, from: data)
        } catch {
            throw GraphLoaderError.decodingFailed(filename)
        }
    }

    private static func graphResourceURL(filename: String) -> URL? {
        let candidateSubdirectories: [String?] = ["Graphs", "Resources/Graphs", nil]

        for bundle in candidateBundles() {
            for subdirectory in candidateSubdirectories {
                if let url = bundle.url(forResource: filename, withExtension: "json", subdirectory: subdirectory) {
                    return url
                }
            }

            if let resourceRoot = bundle.resourceURL,
               let discovered = recursiveFindJSON(named: filename + ".json", under: resourceRoot) {
                return discovered
            }
        }

        return nil
    }

    private static func candidateBundles() -> [Bundle] {
        var bundles = [Bundle.main]
        bundles.append(contentsOf: Bundle.allFrameworks)
        bundles.append(contentsOf: Bundle.allBundles)

        var seen = Set<URL>()
        return bundles.filter { bundle in
            let url = bundle.bundleURL.standardizedFileURL
            return seen.insert(url).inserted
        }
    }

    private static func recursiveFindJSON(named targetName: String, under root: URL) -> URL? {
        guard let enumerator = FileManager.default.enumerator(
            at: root,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) else {
            return nil
        }

        for case let fileURL as URL in enumerator {
            guard fileURL.lastPathComponent == targetName else { continue }
            return fileURL
        }

        return nil
    }
}
