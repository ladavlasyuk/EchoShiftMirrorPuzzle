import Foundation

enum ControlMode: String, CaseIterable, Codable {
    case both = "Both"
    case swipe = "Swipes"
    case buttons = "Buttons"
}

struct Preferences: Codable {
    var sound = true
    var volume: Double = 0.6
    var haptics = true
    var reduced = false
    var controls: ControlMode = .both
    var theme = 0
}
