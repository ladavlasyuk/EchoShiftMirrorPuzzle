import UIKit

enum HapticService {
    static func fire(win: Bool) {
        if win {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        } else {
            UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        }
    }
}
