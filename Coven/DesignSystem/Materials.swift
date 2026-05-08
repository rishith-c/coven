import SwiftUI

extension View {
    /// Sidebar surface — slightly thicker aerogel glass on top of the window chassis.
    func covenSidebar() -> some View {
        modifier(CovenSidebarModifier())
    }

    /// Generic glass surface for top tab bar, command bar, popovers.
    func covenGlass(radius: CGFloat = Radius.panel) -> some View {
        modifier(CovenGlassModifier(radius: radius))
    }

    /// Solid panel for *text-dense* surfaces (transcripts, code, file lists).
    /// Use sparingly — most empty/landing surfaces should remain translucent
    /// so the desktop reads through the aerogel chassis.
    func covenPanel(radius: CGFloat = Radius.panel) -> some View {
        modifier(CovenPanelModifier(radius: radius))
    }
}

private struct CovenSidebarModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .foregroundStyle(Color.ink0)
            .background {
                ZStack {
                    // Slightly thicker than the chassis so the sidebar reads as a band
                    Rectangle().fill(.thinMaterial)
                    Color.black.opacity(0.10)
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.06),
                            Color.clear
                        ],
                        startPoint: .top,
                        endPoint: UnitPoint(x: 0.5, y: 0.35)
                    )
                }
            }
            .overlay(alignment: .trailing) {
                Rectangle()
                    .fill(Color.ink3.opacity(0.22))
                    .frame(width: 0.5)
            }
    }
}

private struct CovenGlassModifier: ViewModifier {
    let radius: CGFloat
    func body(content: Content) -> some View {
        content
            .foregroundStyle(Color.ink0)
            .background {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(Color.canvas1.opacity(0.28))
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            }
    }
}

private struct CovenPanelModifier: ViewModifier {
    let radius: CGFloat
    func body(content: Content) -> some View {
        content
            .foregroundStyle(Color.ink0)
            .background(Color.canvas2.opacity(0.92))
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
    }
}
