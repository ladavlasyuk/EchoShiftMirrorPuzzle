import Foundation

enum InteractionSystem {
    static func arrive(_ board: Board, from: Int, to: Int, side: Int, state: inout FieldState) {
        guard from != to else { return }
        switch board.tiles[to] {
        case .latch: state.switches ^= 1 << side
        case .reverse: state.vertical.toggle()
        case .anchor:
            if side == 0 { state.holdA = 2 } else { state.holdB = 2 }
        default: break
        }
    }
    static func ride(_ position: Int, _ board: Board, phase: Int) -> Int {
        guard board.rails.count == 2, position == board.rails[phase % 2] else { return position }
        return board.rails[1 - phase % 2]
    }
}
