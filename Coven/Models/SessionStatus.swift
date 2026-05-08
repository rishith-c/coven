import Foundation
import SwiftUI

enum SessionStatus: String, Codable, CaseIterable, Sendable {
    case idle
    case live
    case error
    case archived

    /// Color from the design system status tokens.
    var dotColor: Color {
        switch self {
        case .idle:     return .statusIdle
        case .live:     return .statusLive
        case .error:    return .statusError
        case .archived: return .ink3
        }
    }
}
