import UIKit

enum HapticsManager {
    static func play(isCorrect: Bool, enabled: Bool) {
        guard enabled else { return }

        if isCorrect {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } else {
            UINotificationFeedbackGenerator().notificationOccurred(.error)
        }
    }
}
