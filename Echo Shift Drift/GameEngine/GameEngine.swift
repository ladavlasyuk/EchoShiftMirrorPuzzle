import Foundation

struct GameEngine {
    let a: Board
    let b: Board
    let period: Int
    init(_ level: Level) {
        a = Board(level.alpha)
        b = Board(level.beta)
        let traps = a.tiles.contains(.trap) || b.tiles.contains(.trap)
        let rails = !a.rails.isEmpty || !b.rails.isEmpty
        period = (traps ? 3 : 1) * (rails ? 2 : 1)
    }
    var initial: FieldState { FieldState(alpha: a.start, beta: b.start) }
    func won(_ s: FieldState) -> Bool { s.alpha == a.goal && s.beta == b.goal }
    func doorOpen(_ side: Int, _ s: FieldState) -> Bool {
        side == 0 ? s.switches & 2 != 0 || b.tiles[s.beta] == .plate : s.switches & 1 != 0 || a.tiles[s.alpha] == .plate
    }
    func step(_ s: FieldState, _ d: Direction) -> FieldState {
        resolve(s, d).state
    }
    func resolve(_ s: FieldState, _ d: Direction) -> (state: FieldState, hitTrap: Bool) {
        var n = s
        if s.holdA == 0 {
            n.alpha = MovementSystem.advance(s.alpha, on: a, direction: d, open: doorOpen(0, s), phase: s.phase)
        }
        if s.holdB == 0 {
            n.beta = MovementSystem.advance(
                s.beta, on: b, direction: d.reflected(vertical: s.vertical), open: doorOpen(1, s), phase: s.phase)
        }
        n.holdA = max(0, s.holdA - 1)
        n.holdB = max(0, s.holdB - 1)
        InteractionSystem.arrive(a, from: s.alpha, to: n.alpha, side: 0, state: &n)
        InteractionSystem.arrive(b, from: s.beta, to: n.beta, side: 1, state: &n)
        n.alpha = InteractionSystem.ride(n.alpha, a, phase: s.phase)
        n.beta = InteractionSystem.ride(n.beta, b, phase: s.phase)
        n.phase = (s.phase + 1) % period
        if n.phase % 3 == 0 && (a.tiles[n.alpha] == .trap || b.tiles[n.beta] == .trap) { return (initial, true) }
        return (n, false)
    }
    func valid(_ state: FieldState) -> Bool {
        a.tiles.indices.contains(state.alpha) && b.tiles.indices.contains(state.beta)
            && (0..<period).contains(state.phase) && (0...3).contains(state.switches) && (0...2).contains(state.holdA)
            && (0...2).contains(state.holdB) && a.tiles[state.alpha] != .wall && b.tiles[state.beta] != .wall
    }
}
