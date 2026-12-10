import Observation
import SwiftUI

enum MacToolbarSection {
    case leading
    case trailing
    case sidebar

    static let toolbar: [MacToolbarSection] = [.leading, .trailing]
}

struct MacToolbarItem: Identifiable, Equatable {
    enum Kind: Equatable {
        case button
        case menu(title: String?, sections: [[MacToolbarMenuEntry]])
        case share(URL)
        case search(prompt: String, text: String)
    }

    let id: String
    var label: String
    var image: ImageResource
    var kind: Kind = .button
    var isEnabled = true
    var isNavigational = false
    var width: CGFloat?
    var action: @MainActor () -> Void = {}
    var onTextChange: @MainActor (String) -> Void = { _ in }

    static let composeID = "compose"
    static let replyID = "reply"
    static let collectionID = "collection"

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.id == rhs.id && lhs.label == rhs.label && lhs.image == rhs.image
            && lhs.kind == rhs.kind && lhs.isEnabled == rhs.isEnabled && lhs.isNavigational == rhs.isNavigational
            && lhs.width == rhs.width
    }
}

struct MacToolbarMenuEntry: Identifiable, Equatable {
    let id: String
    var title: String
    var image: ImageResource?
    var isOn = false
    var isDestructive = false
    var action: @MainActor () -> Void

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.id == rhs.id && lhs.title == rhs.title && lhs.image == rhs.image
            && lhs.isOn == rhs.isOn && lhs.isDestructive == rhs.isDestructive
    }
}

@MainActor
@Observable
final class MacToolbarModel {
    @MainActor
    final class Registration {
        let section: MacToolbarSection
        var items: [MacToolbarItem]

        init(section: MacToolbarSection, items: [MacToolbarItem]) {
            self.section = section
            self.items = items
        }
    }

    private struct WeakRegistration {
        weak var value: Registration?
    }

    @ObservationIgnored private var registrations: [ObjectIdentifier: WeakRegistration] = [:]
    @ObservationIgnored private var order: [ObjectIdentifier] = []
    private(set) var revision = 0
    private(set) var composeRequests = 0

    func requestCompose() { composeRequests += 1 }

    var tracksSidebar = true {
        didSet { if tracksSidebar != oldValue { revision += 1 } }
    }

    func items(in section: MacToolbarSection) -> [MacToolbarItem] {
        for id in order.reversed() {
            if let registration = registrations[id]?.value, registration.section == section, !registration.items.isEmpty {
                return registration.items
            }
        }
        return []
    }

    func item(_ id: String, in section: MacToolbarSection) -> MacToolbarItem? {
        _ = revision
        return items(in: section).first { $0.id == id && $0.isEnabled }
    }

    func activate(_ registration: Registration) {
        let gone = registrations.filter { $0.value.value == nil }.keys
        order.removeAll { gone.contains($0) }
        for id in gone { registrations[id] = nil }
        let id = ObjectIdentifier(registration)
        registrations[id] = WeakRegistration(value: registration)
        order.removeAll { $0 == id }
        order.append(id)
        revision += 1
    }

    func deactivate(_ registration: Registration) {
        let id = ObjectIdentifier(registration)
        guard registrations.removeValue(forKey: id) != nil else { return }
        order.removeAll { $0 == id }
        revision += 1
    }

    func refresh(_ registration: Registration) {
        guard registrations[ObjectIdentifier(registration)] != nil else { return }
        revision += 1
    }

    func perform(_ id: String, in section: MacToolbarSection) {
        item(id, in: section)?.action()
    }

    func updateSearchText(_ text: String, of itemID: String, in section: MacToolbarSection) {
        items(in: section).first { $0.id == itemID }?.onTextChange(text)
    }

    func performMenuEntry(_ entryID: String, of itemID: String, in section: MacToolbarSection) {
        guard case .menu(_, let sections)? = item(itemID, in: section)?.kind else { return }
        sections.joined().first { $0.id == entryID }?.action()
    }
}

extension View {
    func macToolbar(_ section: MacToolbarSection, items: @autoclosure () -> [MacToolbarItem]) -> some View {
        #if targetEnvironment(macCatalyst)
        modifier(MacToolbarRegistrationModifier(section: section, items: items()))
        #else
        self
        #endif
    }
}

#if targetEnvironment(macCatalyst)
private struct MacToolbarRegistrationModifier: ViewModifier {
    let section: MacToolbarSection
    let items: [MacToolbarItem]
    @Environment(MacToolbarModel.self) private var model: MacToolbarModel?
    @State private var registration: MacToolbarModel.Registration?

    func body(content: Content) -> some View {
        registration?.items = items
        return content
            .onAppear {
                let registration = registration ?? MacToolbarModel.Registration(section: section, items: items)
                self.registration = registration
                model?.activate(registration)
            }
            .onDisappear {
                if section != .sidebar, let registration { model?.deactivate(registration) }
            }
            .onChange(of: items) {
                if let registration { model?.refresh(registration) }
            }
    }
}
#endif
