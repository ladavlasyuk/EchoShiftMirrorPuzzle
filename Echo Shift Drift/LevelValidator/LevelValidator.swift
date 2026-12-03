import Foundation

enum LevelValidator {
    static func issue(_ level: Level) -> String? {
        guard (0..<6).contains(level.chapter), level.par >= 0 else { return "Invalid field metadata." }
        guard level.alpha.count == level.beta.count, level.alpha.first?.count == level.beta.first?.count else {
            return "Use matching field sizes."
        }
        for rows in [level.alpha, level.beta] {
            guard let w = rows.first?.count, (3...8).contains(w), (2...6).contains(rows.count),
                rows.allSatisfy({ $0.count == w })
            else { return "Use a rectangular field between 3 × 2 and 8 × 6." }
            let cells = rows.joined()
            guard cells.allSatisfy({ Tile(rawValue: String($0)) != nil }) else { return "An unknown tile is present." }
            guard cells.filter({ $0 == "A" }).count == 1, cells.filter({ $0 == "E" }).count == 1 else {
                return "Place one signal and one exit in each field."
            }
            for (ch, name) in [(Character("p"), "portals"), (Character("m"), "platform cells")] {
                let count = cells.filter { $0 == ch }.count
                if count != 0 && count != 2 { return "Place exactly two \(name) in the same field." }
            }
        }
        return nil
    }
}
