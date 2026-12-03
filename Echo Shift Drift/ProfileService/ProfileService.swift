import Foundation
import UIKit

struct PlayerProfile: Codable, Equatable {
    var name = "Player"
    var portrait: String?
}

struct ProfileService {
    let store: PersistenceService
    func load() -> PlayerProfile { store.read(PlayerProfile.self, "profile") ?? PlayerProfile() }
    func photo(_ profile: PlayerProfile) -> UIImage? {
        guard let key = profile.portrait, key == URL(fileURLWithPath: key).lastPathComponent else { return nil }
        return UIImage(contentsOfFile: store.directory.appendingPathComponent(key).path)
    }
    func save(name: String, image: UIImage?, replacing: Bool, prior: PlayerProfile) throws -> PlayerProfile {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        var profile = prior
        profile.name = clean.isEmpty ? "Player" : String(clean.prefix(28))
        if replacing {
            profile.portrait = nil
            if let image {
                guard let data = image.jpegData(compressionQuality: 0.84) else { throw CocoaError(.fileWriteUnknown) }
                let key = UUID().uuidString + ".jpg"
                try data.write(to: store.directory.appendingPathComponent(key), options: .atomic)
                profile.portrait = key
            }
        }
        try store.write(profile, "profile")
        if replacing, let old = prior.portrait, old == URL(fileURLWithPath: old).lastPathComponent {
            try? FileManager.default.removeItem(at: store.directory.appendingPathComponent(old))
        }
        return profile
    }
}
