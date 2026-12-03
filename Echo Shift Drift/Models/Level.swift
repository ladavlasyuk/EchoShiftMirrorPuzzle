import Foundation

enum Direction: Int, CaseIterable, Codable {
    case up, right, down, left
    var dx: Int { [0, 1, 0, -1][rawValue] }
    var dy: Int { [-1, 0, 1, 0][rawValue] }
    var symbol: String { ["arrow.up", "arrow.right", "arrow.down", "arrow.left"][rawValue] }
    var name: String { ["Up", "Right", "Down", "Left"][rawValue] }
    func reflected(vertical: Bool) -> Self {
        if vertical { return [.down, .right, .up, .left][rawValue] }
        return [.up, .left, .down, .right][rawValue]
    }
}

enum Tile: String, CaseIterable {
    case floor = "."
    case wall = "#"
    case spawn = "A"
    case exit = "E"
    case portal = "p"
    case ice = "i"
    case gate = "d"
    case latch = "s"
    case plate = "b"
    case trap = "t"
    case rail = "m"
    case reverse = "r"
    case anchor = "a"
    case north = "^"
    case east = ">"
    case south = "v"
    case west = "<"
    var name: String {
        switch self {
        case .floor: return "Floor"
        case .wall: return "Wall"
        case .spawn: return "Signal"
        case .exit: return "Exit"
        case .portal: return "Portal"
        case .ice: return "Ice"
        case .gate: return "Door"
        case .latch: return "Switch"
        case .plate: return "Plate"
        case .trap: return "Pulse trap"
        case .rail: return "Platform"
        case .reverse: return "Inverter"
        case .anchor: return "Anchor"
        case .north: return "North gate"
        case .east: return "East gate"
        case .south: return "South gate"
        case .west: return "West gate"
        }
    }
    var glyph: String {
        switch self {
        case .floor: return "·"
        case .wall: return "▧"
        case .spawn: return "◆"
        case .exit: return "◎"
        case .portal: return "◉"
        case .ice: return "≋"
        case .gate: return "Ⅱ"
        case .latch: return "⊕"
        case .plate: return "⊙"
        case .trap: return "✳"
        case .rail: return "⇄"
        case .reverse: return "↶"
        case .anchor: return "⊥"
        case .north: return "↑"
        case .east: return "→"
        case .south: return "↓"
        case .west: return "←"
        }
    }
}

struct Level: Codable, Equatable, Identifiable {
    var id: String
    var name: String
    var chapter: Int
    var alpha: [String]
    var beta: [String]
    var par: Int
    var note: String
}

struct Board {
    let width: Int
    let height: Int
    let tiles: [Tile]
    let start: Int
    let goal: Int
    let portals: [Int]
    let rails: [Int]
    init(_ rows: [String]) {
        width = rows.first?.count ?? 0
        height = rows.count
        let tiles = rows.joined().map { Tile(rawValue: String($0)) ?? .wall }
        self.tiles = tiles
        start = tiles.firstIndex(of: .spawn) ?? 0
        goal = tiles.firstIndex(of: .exit) ?? 0
        portals = tiles.indices.filter { tiles[$0] == .portal }
        rails = tiles.indices.filter { tiles[$0] == .rail }
    }
}

struct FieldState: Hashable, Codable {
    var alpha: Int
    var beta: Int
    var switches = 0
    var vertical = false
    var holdA = 0
    var holdB = 0
    var phase = 0
}

struct Run: Codable, Equatable {
    var level: Level
    var state: FieldState
    var history: [FieldState] = []
    var seconds: Double = 0
    var discoveries: Set<String> = []
    init(_ level: Level) {
        self.level = level
        state = GameEngine(level).initial
    }
    mutating func undo() {
        if let previous = history.popLast() { state = previous }
    }
}
