import Foundation

enum AppRoute: Hashable {
    case home
    case moduleCenter
    case moduleDetail(moduleId: String)
    case practice(moduleId: String, sessionType: SessionType)
    case sessionSummary(sessionId: String)
    case mistakeBook(moduleId: String?)
    case stats(moduleId: String?)
    case settings
}
