import Foundation

enum SearchResult {
    case solved([Direction])
    case impossible, limit
}

enum LevelSolver {
    static func search(_ engine: GameEngine, from start: FieldState, limit: Int = 150_000) -> SearchResult {
        struct Visit {
            let state: FieldState
            let parent: Int
            let direction: Direction
        }
        var visits = [Visit(state: start, parent: -1, direction: .up)]
        var seen: Set<FieldState> = [start]
        var cursor = 0
        while cursor < visits.count {
            let state = visits[cursor].state
            if engine.won(state) {
                var i = cursor
                var path: [Direction] = []
                while visits[i].parent >= 0 {
                    path.append(visits[i].direction)
                    i = visits[i].parent
                }
                return .solved(path.reversed())
            }
            for dir in Direction.allCases {
                let next = engine.step(state, dir)
                if seen.insert(next).inserted {
                    guard visits.count < limit else { return .limit }
                    visits.append(Visit(state: next, parent: cursor, direction: dir))
                }
            }
            cursor += 1
        }
        return .impossible
    }
}
