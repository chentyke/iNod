#if targetEnvironment(macCatalyst)
import SwiftUI

struct MacSidebarHeader: View {
    let model: MacToolbarModel
    let showFeed: () -> Void

    var body: some View {
        let _ = model.revision
        VStack(spacing: 10) {
            Button {
                model.requestCompose()
            } label: {
                Label("发布帖子", image: .inkComposePost)
            }
            .buttonStyle(.seekPill(primary: false))

            ForEach(model.items(in: .sidebar)) { item in
                if case .menu(let title, let sections) = item.kind {
                    MacSidebarMenu(item: item, title: title ?? item.label, sections: sections, showFeed: showFeed)
                }
            }
        }
        .padding(.bottom, 8)
    }
}

private struct MacSidebarMenu: View {
    let item: MacToolbarItem
    let title: String
    let sections: [[MacToolbarMenuEntry]]
    let showFeed: () -> Void

    var body: some View {
        Menu {
            ForEach(sections.indices, id: \.self) { index in
                Section {
                    ForEach(sections[index]) { entry in
                        // A toggle draws the menu's own checkmark beside the current sort and category.
                        Toggle(entry.title, isOn: Binding(get: { entry.isOn }, set: { _ in
                            showFeed()
                            entry.action()
                        }))
                    }
                }
            }
        } label: {
            HStack(spacing: 8) {
                Image(item.image).foregroundStyle(.secondary).accessibilityHidden(true)
                Text(title).foregroundStyle(Color.seekInk).lineLimit(1)
                Spacer(minLength: 0)
                Image(.inkChoose).font(.caption).foregroundStyle(.secondary).accessibilityHidden(true)
            }
            .font(.subheadline)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
            .background(Color.seekCard, in: .capsule)
            .overlay { Capsule().strokeBorder(Color.seekHairline.opacity(0.6), lineWidth: 0.5) }
            .contentShape(.capsule)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .accessibilityLabel(item.label)
    }
}
#endif
