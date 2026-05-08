import SwiftUI
import AppKit

struct ProjectContextPanel: View {
    let project: Project
    let onClose: () -> Void
    let onOpenDocChat: (ClaudeDocAgent.DocKind) -> Void

    private var docsURL: URL { project.rootURL.appendingPathComponent("docs", isDirectory: true) }

    private var docItems: [DocItem] {
        [
            DocItem(name: "PRD.md", path: docsURL.appendingPathComponent("PRD.md"), kind: .prd),
            DocItem(name: "DESIGN.md", path: docsURL.appendingPathComponent("DESIGN.md"), kind: .design),
            DocItem(name: "PROGRESS.md", path: docsURL.appendingPathComponent("PROGRESS.md"), kind: nil),
            DocItem(name: "DECISIONS.md", path: docsURL.appendingPathComponent("DECISIONS.md"), kind: nil),
            DocItem(name: "CONVENTIONS.md", path: docsURL.appendingPathComponent("CONVENTIONS.md"), kind: nil),
        ]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Project Context")
                    .font(.system(.headline, design: .default, weight: .semibold))
                    .foregroundStyle(Color.ink0)
                Spacer()
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color.ink2)
                        .frame(width: 22, height: 22)
                        .background(Circle().fill(Color.canvas3.opacity(0.6)))
                }
                .buttonStyle(.plain)
            }
            .padding(Spacing.s12)

            Rectangle().fill(Color.ink3.opacity(0.18)).frame(height: 0.5)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: Spacing.s16) {
                    SectionLabel(title: "DOCS")

                    ForEach(docItems) { item in
                        DocRow(item: item, onOpenChat: onOpenDocChat)
                    }

                    SectionLabel(title: "SKILLS")

                    SkillRow(name: "coven-context", path: project.rootURL.appendingPathComponent(".claude/skills/coven-context"))

                    Rectangle().fill(Color.ink3.opacity(0.12)).frame(height: 0.5)
                        .padding(.vertical, Spacing.s4)

                    Button(action: syncConventions) {
                        HStack(spacing: Spacing.s4) {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.system(size: 11, weight: .medium))
                            Text("Sync conventions")
                                .font(.covenLabel)
                        }
                        .foregroundStyle(Color.covenAccent)
                    }
                    .buttonStyle(.plain)
                }
                .padding(Spacing.s12)
            }
        }
        .frame(width: 260)
        .background(Color.canvas2.opacity(0.92))
        .overlay(alignment: .leading) {
            Rectangle().fill(Color.ink3.opacity(0.22)).frame(width: 0.5)
        }
    }

    private func syncConventions() {
        try? ConventionsRenderer.syncConventions(at: project.rootURL)
    }
}

// MARK: - Models

private struct DocItem: Identifiable {
    let name: String
    let path: URL
    let kind: ClaudeDocAgent.DocKind?
    var id: String { name }
}

// MARK: - Subviews

private struct SectionLabel: View {
    let title: String
    var body: some View {
        Text(title)
            .font(.covenCaption)
            .tracking(0.6)
            .foregroundStyle(Color.ink2)
    }
}

private struct DocRow: View {
    let item: DocItem
    let onOpenChat: (ClaudeDocAgent.DocKind) -> Void

    private var exists: Bool {
        FileManager.default.fileExists(atPath: item.path.path)
    }

    private var lineCount: Int? {
        guard let data = try? String(contentsOf: item.path, encoding: .utf8) else { return nil }
        return data.components(separatedBy: "\n").count
    }

    var body: some View {
        Button {
            if let kind = item.kind {
                onOpenChat(kind)
            } else {
                NSWorkspace.shared.open(item.path)
            }
        } label: {
            HStack(spacing: Spacing.s8) {
                Image(systemName: exists ? "doc.text.fill" : "doc.text")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(exists ? Color.ink0 : Color.ink2)

                VStack(alignment: .leading, spacing: 1) {
                    Text(item.name)
                        .font(.covenLabel)
                        .foregroundStyle(Color.ink0)
                        .lineLimit(1)
                    if let count = lineCount {
                        Text("\(count) lines")
                            .font(.system(.caption2, design: .default))
                            .foregroundStyle(Color.ink2)
                    } else {
                        Text("Not created")
                            .font(.system(.caption2, design: .default))
                            .foregroundStyle(Color.ink2)
                    }
                }
                Spacer()
                Image(systemName: item.kind != nil ? "bubble.left.fill" : "arrow.up.forward")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(Color.ink2)
            }
            .padding(.horizontal, Spacing.s8)
            .padding(.vertical, Spacing.s4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
                    .fill(Color.canvas3.opacity(0.3))
            )
        }
        .buttonStyle(.plain)
    }
}

private struct SkillRow: View {
    let name: String
    let path: URL

    private var installed: Bool {
        FileManager.default.fileExists(atPath: path.appendingPathComponent("SKILL.md").path)
    }

    var body: some View {
        HStack(spacing: Spacing.s8) {
            Image(systemName: installed ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(installed ? Color.statusLive : Color.ink2)
            Text(name)
                .font(.covenLabel)
                .foregroundStyle(Color.ink0)
            Spacer()
        }
        .padding(.horizontal, Spacing.s8)
        .padding(.vertical, Spacing.s4)
    }
}
