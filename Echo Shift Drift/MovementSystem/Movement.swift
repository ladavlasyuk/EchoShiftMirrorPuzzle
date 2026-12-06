import Foundation

enum MovementSystem {
    static func advance(_ position: Int, on board: Board, direction: Direction, open: Bool, phase: Int) -> Int {
        var current = position
        for _ in 0..<max(board.width, board.height) {
            let x = current % board.width + direction.dx
            let y = current / board.width + direction.dy
            guard (0..<board.width).contains(x), (0..<board.height).contains(y) else { break }
            let next = y * board.width + x
            let tile = board.tiles[next]
            if tile == .wall || (tile == .gate && !open) { break }
            if tile == .rail && board.rails.count == 2 && next != board.rails[phase % 2] { break }
            if [.north, .east, .south, .west].contains(tile)
                && tile != [Tile.north, .east, .south, .west][direction.rawValue]
            {
                break
            }
            current = next
            if tile != .ice { break }
        }
        if current != position && board.tiles[current] == .portal && board.portals.count == 2 {
            return board.portals[0] == current ? board.portals[1] : board.portals[0]
        }
        return current
    }
}
