import Foundation

enum Chapter {
    static let names = ["Awakening", "Reflection", "Connection", "Distortion", "Paradox", "Convergence"]
    static let notes = [
        "Two signals. One movement.", "Find a path through divided terrain.", "One field holds the key to the other.",
        "Fold distance and slide across ice.", "Change the rules of reflection.",
        "Bring every frequency into alignment.",
    ]
    static let lessons = [
        "Left and right are mirrored. Align both signals with the ring exits.",
        "Arrow gates accept entry only in the marked direction. Anchors hold a signal for two turns.",
        "A switch toggles doors in the other field. A plate opens them while occupied.",
        "Paired portals transfer you once per move. Ice carries you forward until you reach solid ground.",
        "Inverters switch the mirror axis. Platforms shuttle each turn. Pulse traps fire every third turn.",
        "Read both fields before moving. Switches, portals and timed tiles now work together.",
    ]
}

enum LevelLoader {
    static func load(bundle: Bundle = .main) -> [Level] {
        (1...6).flatMap { number -> [Level] in
            guard let url = bundle.url(forResource: "Chapter\(number)", withExtension: "json"),
                let data = try? Data(contentsOf: url), let levels = try? JSONDecoder().decode([Level].self, from: data)
            else { return [] }
            return levels.filter { LevelValidator.issue($0) == nil }
        }
    }
}
