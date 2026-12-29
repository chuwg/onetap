import SwiftUI

/// 빈 화면과 인사말에 나오는 동글동글한 얼굴
struct Buddy: View {
    enum Mood { case calm, happy, sleepy }

    let mood: Mood
    var size: CGFloat = 48

    var body: some View {
        ZStack {
            Circle().fill(Theme.accentSoft)
            HStack(spacing: size * 0.46) { cheek; cheek }
                .offset(y: size * 0.1)
            HStack(spacing: size * 0.22) { eye; eye }
                .offset(y: -size * 0.06)
            Arc(isSmile: true)
                .stroke(Theme.ink, style: line)
                .frame(width: size * (mood == .happy ? 0.24 : 0.14), height: size * (mood == .happy ? 0.11 : 0.05))
                .offset(y: size * 0.13)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private var line: StrokeStyle { StrokeStyle(lineWidth: size * 0.045, lineCap: .round) }

    private var cheek: some View {
        Ellipse().fill(Theme.accentFill.opacity(0.35)).frame(width: size * 0.14, height: size * 0.09)
    }

    @ViewBuilder
    private var eye: some View {
        switch mood {
        case .calm:
            Capsule().fill(Theme.ink).frame(width: size * 0.075, height: size * 0.12)
        case .happy, .sleepy:
            Arc(isSmile: mood == .sleepy)
                .stroke(Theme.ink, style: line)
                .frame(width: size * 0.12, height: size * 0.06)
        }
    }

    private struct Arc: Shape {
        let isSmile: Bool

        func path(in rect: CGRect) -> Path {
            let edge = isSmile ? rect.minY : rect.maxY
            let control = isSmile ? rect.maxY + rect.height : rect.minY - rect.height
            return Path { path in
                path.move(to: CGPoint(x: rect.minX, y: edge))
                path.addQuadCurve(to: CGPoint(x: rect.maxX, y: edge), control: CGPoint(x: rect.midX, y: control))
            }
        }
    }
}

struct EmptyMessage: View {
    let mood: Buddy.Mood
    let title: String
    var detail: String?

    var body: some View {
        VStack(spacing: 10) {
            Buddy(mood: mood, size: 88)
            Text(title).font(.headline).foregroundStyle(Theme.ink)
            if let detail {
                Text(detail).font(.subheadline).foregroundStyle(Theme.subInk).multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }
}
