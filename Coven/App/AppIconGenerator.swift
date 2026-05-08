import SwiftUI
import AppKit

struct AppIconView: View {
    let size: CGFloat

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(red: 0.12, green: 0.12, blue: 0.16), Color(red: 0.06, green: 0.06, blue: 0.10)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Circle()
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.covenAccent, Color.covenAccent.opacity(0.6)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: size * 0.035
                )
                .frame(width: size * 0.52, height: size * 0.52)

            Circle()
                .fill(Color.covenAccent)
                .frame(width: size * 0.1, height: size * 0.1)
        }
        .frame(width: size, height: size)
    }
}

@MainActor
enum AppIconGenerator {
    static func generateAll() {
        let sizes: [(CGFloat, String)] = [
            (16, "16"), (32, "16@2x"), (32, "32"), (64, "32@2x"),
            (128, "128"), (256, "128@2x"), (256, "256"), (512, "256@2x"),
            (512, "512"), (1024, "512@2x"),
        ]

        let outputDir = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("CovenAppIcon", isDirectory: true)
        try? FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)

        for (size, name) in sizes {
            let view = AppIconView(size: size)
            let renderer = ImageRenderer(content: view)
            renderer.scale = 1
            if let image = renderer.nsImage {
                let url = outputDir.appendingPathComponent("icon_\(name).png")
                if let tiff = image.tiffRepresentation,
                   let rep = NSBitmapImageRep(data: tiff),
                   let png = rep.representation(using: .png, properties: [:]) {
                    try? png.write(to: url)
                }
            }
        }

        print("Icons generated at: \(outputDir.path)")
    }
}
