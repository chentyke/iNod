import NodeSeekCore
import SwiftUI

enum SeekLayout {
    static let readableWidth = CGFloat(FeedSplitLayout.readableWidth)
    static let gutter = CGFloat(FeedSplitLayout.gutter)
    static let columnWidth = readableWidth + 2 * gutter
    static let splitDividerWidth = CGFloat(FeedSplitLayout.dividerWidth)

    static func usesFeedSplit(forWidth width: CGFloat, supportsSplit: Bool, isCompact: Bool) -> Bool {
        FeedSplitLayout.usesSplit(width: Double(width), supportsSplit: supportsSplit, isCompact: isCompact)
    }

    static func feedPaneWidth(forTotalWidth totalWidth: CGFloat) -> CGFloat {
        CGFloat(FeedSplitLayout.feedPaneWidth(forTotalWidth: Double(totalWidth)))
    }

    static func sideMargin(forWidth width: CGFloat, _ style: ReadableMargin) -> CGFloat {
        switch style {
        case .keepsGutter:
            max(0, ((width - columnWidth) / 2).rounded(.down))
        case .replacesInset:
            // The margin stands in for the list's own inset, so it never drops below one gutter.
            max(gutter, ((width - readableWidth) / 2).rounded(.down))
        }
    }
}

enum ReadableMargin {
    /// A grouped list or form uses the margin in place of its own section inset, so the margin is at least
    /// one `gutter` even on an iPhone.
    case replacesInset
    case keepsGutter
}

/// The kind of scroll view that gets the readable-width margins. A sidebar beside the page (iPad, Mac) sits in
/// the scroll view's safe area, and the two kinds treat that safe area differently.
enum ReadableScroller {
    /// A `List` or `Form`. Its margins replace the safe-area inset, so they add the sidebar's inset back in.
    case list
    /// A `ScrollView`. It keeps its safe-area inset and adds the margins inside it, so they leave the sidebar out.
    case scrollView
}

extension View {
    /// Centres a list or scroll view's content in a readable column once the window is wider than one.
    ///
    /// Content margins also reach scroll views nested inside the content, so a horizontal scroll view
    /// inside a card sets its horizontal margins back with `contentMargins(.horizontal, 0, for: .scrollContent)`.
    func readableContentMargins(_ style: ReadableMargin = .replacesInset, in scroller: ReadableScroller = .list) -> some View {
        modifier(ReadableContentMargins(style: style, scroller: scroller))
    }

    func readableColumn() -> some View {
        frame(maxWidth: SeekLayout.columnWidth).frame(maxWidth: .infinity)
    }
}

private struct ReadableContentMargins: ViewModifier {
    let style: ReadableMargin
    let scroller: ReadableScroller
    @State private var margins = SideMargins()

    func body(content: Content) -> some View {
        content
            .contentMargins(.leading, margins.leading, for: .scrollContent)
            .contentMargins(.trailing, margins.trailing, for: .scrollContent)
            .onGeometryChange(for: SideMargins.self) { proxy in
                // A sidebar beside the page (iPad, Mac) sits in the safe area, and the scroll view runs on under it.
                // A list's margins replace that safe-area inset, so add it back on its side. A `ScrollView` keeps
                // the inset and adds the margins to it; adding it again pushed the cards off centre by a sidebar's width.
                let margin = SeekLayout.sideMargin(forWidth: proxy.size.width, style)
                guard scroller == .list else { return SideMargins(leading: margin, trailing: margin) }
                return SideMargins(leading: margin + proxy.safeAreaInsets.leading,
                                   trailing: margin + proxy.safeAreaInsets.trailing)
            } action: { margins = $0 }
    }
}

private struct SideMargins: Equatable {
    var leading: CGFloat = 0
    var trailing: CGFloat = 0
}

struct ReaderTabRow {
    let topInset: CGFloat
    let authorWidth: CGFloat

    init?(readerWidth: CGFloat, topInset: CGFloat) {
        let column = min(SeekLayout.readableWidth, readerWidth - 2 * SeekLayout.gutter)
        guard column >= 608 else { return nil }
        self.topInset = topInset
        self.authorWidth = column / 4 - 8
    }
}
