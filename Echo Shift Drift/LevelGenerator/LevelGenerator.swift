import Foundation

struct SeededRandom: RandomNumberGenerator {
    var seed: UInt64
    mutating func next() -> UInt64 {
        seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        var z = seed
        z ^= z >> 29
        z = z &* 0x9E37_79B9_7F4A_7C15
        return z ^ (z >> 32)
    }
}

enum LevelGenerator {
    static func candidate<R: RandomNumberGenerator>(chapter: Int, index: Int, rng: inout R) -> Level {
        let w = index % 4 == 2 ? 5 : 6
        let h = index % 3 == 2 ? 5 : 4
        func field(_ extras: [Character], _ rng: inout R) -> [String] {
            var cells = Array(repeating: Character("."), count: w * h)
            let positions = cells.indices.shuffled(using: &rng)
            let walls = (chapter == 0 ? 2 : 4) + index % 4
            let features = ["A", "E"] as [Character]
            for (p, t) in zip(positions, features + Array(repeating: "#", count: walls) + extras) { cells[p] = t }
            return (0..<h).map { String(cells[$0 * w..<($0 + 1) * w]) }
        }
        let specials: [([Character], [Character])]
        switch chapter {
        case 0: specials = [([], [])]
        case 1: specials = [([">"], ["^"]), (["<", "v"], [">"]), (["^"], ["a"]), (["a"], ["<", "v"])]
        case 2: specials = [(["s"], ["d"]), (["b"], ["d"]), (["s", "d"], ["s", "d"])]
        case 3:
            specials = [
                (["p", "p"], ["i", "i"]), (["i", "i", "p", "p"], ["p", "p"]), (["i", "i", "i"], ["p", "p", "i"]),
            ]
        case 4:
            specials = [
                (["r"], ["a"]), (["a", "t"], ["r"]), (["r", "t"], ["m", "m"]), (["m", "m", "a"], ["r", "t"]),
            ]
        default:
            specials = [
                (["p", "p", "s"], ["d", "t", "a"]), (["r", "i", "a"], ["m", "m", "t"]),
                (["b", "p", "p"], ["d", "r", "i"]), (["m", "m", "s", "a"], ["d", "t", "r"]),
                (["i", "s", "^"], ["d", "p", "p", "t"]),
            ]
        }
        let tiles = specials[index % specials.count]
        return Level(
            id: "", name: "", chapter: chapter, alpha: field(tiles.0, &rng), beta: field(tiles.1, &rng), par: 0,
            note: "")
    }

    static func endless(seed: UInt64) -> Level? {
        var rng = SeededRandom(seed: seed)
        func verify(_ candidate: Level, minimum: Int) -> Level? {
            let engine = GameEngine(candidate)
            guard case .solved(let path) = LevelSolver.search(engine, from: engine.initial, limit: 8_000),
                path.count >= minimum
            else { return nil }
            var level = candidate
            level.id = "endless-\(seed)"
            level.name = "Drift \(String(format:"%04d",Int(seed%10000)))"
            level.par = path.count
            level.note = Chapter.lessons[level.chapter]
            return level
        }
        for _ in 0..<32 {
            let chapter = Int.random(in: 1...5, using: &rng)
            let index = Int.random(in: 0...9, using: &rng)
            if let level = verify(candidate(chapter: chapter, index: index, rng: &rng), minimum: 6) { return level }
        }
        func connectedRows(reflected: Bool) -> [String] {
            var cells = Array(repeating: Character("."), count: 24)
            for y in 1...3 {
                for x in 0..<5 where Bool.random(using: &rng) { cells[y * 6 + x] = "#" }
            }
            cells[0] = "A"
            cells[23] = "E"
            return (0..<4).map { y in
                let row = String(cells[y * 6..<y * 6 + 6])
                return reflected ? String(row.reversed()) : row
            }
        }
        let alpha = connectedRows(reflected: false)
        let beta = connectedRows(reflected: true)
        return verify(Level(id: "", name: "", chapter: 0, alpha: alpha, beta: beta, par: 0, note: ""), minimum: 8)
    }
}
