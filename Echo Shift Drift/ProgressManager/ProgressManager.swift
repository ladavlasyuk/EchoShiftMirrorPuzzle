import Foundation

struct Record: Codable, Equatable {
    var moves: Int
    var seconds: Double
}

struct Progress: Codable, Equatable {
    var results: [String: Record] = [:]
    var discoveries: Set<String> = []
    var totalSeconds: Double = 0
    var drifts = 0
    var campaignCount: Int { results.count }
    var percent: Int { campaignCount * 100 / 60 }
    mutating func finish(_ run: Run) {
        let key = run.level.id
        if key.hasPrefix("C") {
            let old = results[key]
            results[key] = Record(
                moves: min(run.history.count, old?.moves ?? Int.max),
                seconds: min(run.seconds, old?.seconds ?? .greatestFiniteMagnitude))
            discoveries.insert("First contact")
            if run.history.count == run.level.par { discoveries.insert("Perfect alignment") }
        }
        if key.hasPrefix("endless-") {
            drifts += 1
            discoveries.insert("Drifter")
        }
        discoveries.formUnion(run.discoveries)
    }
}

struct Achievement: Identifiable {
    let name: String
    let detail: String
    let icon: String
    var id: String { name }
    static let all = [
        Self(
            name: "First contact", detail: "Synchronize your first campaign field.",
            icon: "dot.radiowaves.left.and.right"),
        Self(name: "Perfect alignment", detail: "Match a campaign field’s optimal route.", icon: "scope"),
        Self(name: "Circuit closer", detail: "Activate a switch or a pressure plate.", icon: "switch.2"),
        Self(name: "Fold walker", detail: "Travel through a paired portal.", icon: "circle.hexagongrid"),
        Self(name: "Axis shifter", detail: "Step on a mirror inverter.", icon: "arrow.triangle.2.circlepath"),
        Self(name: "Still life", detail: "Hold a signal on an anchor.", icon: "pause.circle"),
        Self(name: "Ferryman", detail: "Ride a moving platform.", icon: "arrow.left.and.right"),
        Self(name: "Drifter", detail: "Solve a generated Endless field.", icon: "infinity"),
        Self(name: "Field architect", detail: "Save a verified field in the editor.", icon: "square.3.layers.3d"),
    ]
}
