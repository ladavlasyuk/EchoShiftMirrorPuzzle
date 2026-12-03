import Foundation

struct PersistenceService {
    private struct Envelope<T: Codable>: Codable {
        let version: Int
        let payload: T
    }
    let directory: URL
    init(directory: URL? = nil) {
        self.directory =
            directory
            ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("EchoShift", isDirectory: true)
        try? FileManager.default.createDirectory(at: self.directory, withIntermediateDirectories: true)
    }
    private func decode<T: Codable>(_ type: T.Type, _ data: Data) -> T? {
        guard let value = try? JSONDecoder().decode(Envelope<T>.self, from: data), value.version == 1 else {
            return nil
        }
        return value.payload
    }
    func read<T: Codable>(_ type: T.Type, _ key: String) -> T? {
        for suffix in [".json", ".backup"] {
            if let data = try? Data(contentsOf: directory.appendingPathComponent(key + suffix)),
                let value = decode(type, data)
            {
                return value
            }
        }
        return nil
    }
    func write<T: Codable>(_ value: T, _ key: String) throws {
        let url = directory.appendingPathComponent(key + ".json")
        let data = try JSONEncoder().encode(Envelope(version: 1, payload: value))
        let backup = directory.appendingPathComponent(key + ".backup")
        if let prior = try? Data(contentsOf: url), decode(T.self, prior) != nil {
            try prior.write(to: backup, options: .atomic)
        } else if !FileManager.default.fileExists(atPath: backup.path) {
            try data.write(to: backup, options: .atomic)
        }
        try data.write(to: url, options: .atomic)
    }
}
