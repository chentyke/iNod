import SwiftUI

enum DockMetrics {
    static let foldedHeight: CGFloat = 22
    static let openHeight: CGFloat = 42
    static let itemWidth: CGFloat = 46
    static let cardInset: CGFloat = 12
    static let bodyGap: CGFloat = 8
    static let openMargin: CGFloat = 8
    static var openDrop: CGFloat { (cardInset + foldedHeight / 2) - (openMargin + openHeight / 2) }
}

struct CommentReactionDot: View {
    let tint: Color
    let count: Int?
    var isSelected = false

    var body: some View {
        HStack(spacing: 3) {
            Circle()
                .fill(tint.opacity(isSelected ? 0.85 : 0.38))
                .frame(width: 8, height: 8)
                .overlay { if isSelected { Circle().stroke(tint.opacity(0.2), lineWidth: 3).padding(-2) } }
            if let count, count > 0 {
                Text(count.formatted())
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(isSelected ? tint : Color.secondary)
            }
        }
        .monospacedDigit()
    }
}

struct CommentReactionPill: View {
    let symbol: ImageResource
    let count: Int?
    let tint: Color
    var isSelected = false

    var body: some View {
        HStack(spacing: 4) {
            Image(symbol).foregroundStyle(tint.opacity(isSelected ? 1 : 0.75))
            if let count, count > 0 {
                Text(count.formatted()).foregroundStyle(isSelected ? tint : Color.secondary)
            }
        }
        .font(.body.weight(.semibold))
        .monospacedDigit()
        .lineLimit(1)
        .padding(.horizontal, 11)
        .frame(minWidth: DockMetrics.itemWidth, minHeight: DockMetrics.openHeight)
        .background { if isSelected { Capsule().fill(tint.opacity(0.1)).padding(4) } }
        .contentShape(.rect)
    }
}

struct CommentToolButtonLabel: View {
    let symbol: ImageResource

    var body: some View {
        Image(symbol)
            .font(.body.weight(.semibold))
            .foregroundStyle(Color.seekButtonIcon)
            .frame(width: DockMetrics.itemWidth, height: DockMetrics.openHeight)
            .contentShape(.rect)
    }
}
