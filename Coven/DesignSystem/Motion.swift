import SwiftUI

extension Animation {
    static let covenHover: Animation = .easeOut(duration: 0.15)
    static let covenTabSwitch: Animation = .smooth(duration: 0.22)
    static let covenSidebar: Animation = .spring(response: 0.28, dampingFraction: 0.85)
    static let covenModal: Animation = .spring(response: 0.32, dampingFraction: 0.8)
    static let covenGlassMorph: Animation = .smooth(duration: 0.4, extraBounce: 0.05)
}
