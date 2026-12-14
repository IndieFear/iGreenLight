import SwiftUI

enum Xbox {
    static let accent = Color(red: 0.063, green: 0.486, blue: 0.063)
    static let brightGreen = Color(red: 0.29, green: 0.76, blue: 0.28)
    static let surface = Color.primary.opacity(0.055)
    static let surfaceRaised = Color.primary.opacity(0.11)
    static let secondaryText = Color.secondary
    static let corner: CGFloat = 12
}

extension View {
    @ViewBuilder func glassPanel(radius: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        if #available(macOS 26, iOS 26, *) {
            glassEffect(.regular, in: shape)
        } else {
            background(.regularMaterial, in: shape)
        }
    }

    @ViewBuilder func glassButton(prominent: Bool) -> some View {
        if #available(macOS 26, iOS 26, *) {
            if prominent { buttonStyle(.glassProminent) }
            else { buttonStyle(.glass) }
        } else {
            if prominent { buttonStyle(.borderedProminent) }
            else { buttonStyle(.bordered) }
        }
    }

    func xboxFocus(_ focused: Bool, corner: CGFloat = Xbox.corner, scale: CGFloat = 1.015) -> some View {
        overlay {
            RoundedRectangle(cornerRadius: corner + 3, style: .continuous)
                .strokeBorder(Color.accentColor, lineWidth: 3)
                .padding(-4).opacity(focused ? 1 : 0).allowsHitTesting(false)
        }
        .scaleEffect(focused ? scale : 1)
        .zIndex(focused ? 1 : 0)
        .animation(.easeOut(duration: 0.14), value: focused)
    }
}

/// A button the controller can reach. The label is told whether it has the focus.
struct PadButton<Label: View>: View {
    let id: String
    var priority = 0
    var corner: CGFloat = Xbox.corner
    var scale: CGFloat = 1.015
    var adjust: ((Int) -> Void)? = nil
    let action: () -> Void
    @ViewBuilder var label: (_ focused: Bool) -> Label
    @ObservedObject private var nav = PadNavigator.shared

    var body: some View {
        let focused = nav.isFocused(id)
        Button {
            nav.pointerUsed()
            action()
        } label: {
            label(focused).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .xboxFocus(focused, corner: corner, scale: scale)
        .padFocusable(id, priority: priority, adjust: adjust, action: action)
    }
}

struct XboxButton: View {
    let id: String
    let title: String
    var systemImage: String? = nil
    var prominent = true
    let action: () -> Void
    @ObservedObject private var nav = PadNavigator.shared

    var body: some View {
        Button {
            nav.pointerUsed()
            action()
        } label: {
            if let systemImage { Label(title, systemImage: systemImage) }
            else { Text(title) }
        }
        .font(.headline)
        .controlSize(.large)
        .buttonBorderShape(.capsule)
        .glassButton(prominent: prominent)
        .xboxFocus(nav.isFocused(id), corner: 24)
        .padFocusable(id, action: action)
    }
}

/// Controller button glyphs for the hint bar.
struct PadGlyph: View {
    enum Kind { case a, b, x, y, lb, rb, holdMenu }
    let kind: Kind

    var body: some View {
        switch kind {
        case .a: face("A", Color(red: 0.42, green: 0.85, blue: 0.35))
        case .b: face("B", Color(red: 0.95, green: 0.33, blue: 0.30))
        case .x: face("X", Color(red: 0.30, green: 0.62, blue: 0.98))
        case .y: face("Y", Color(red: 0.98, green: 0.82, blue: 0.25))
        case .lb: bumper("LB")
        case .rb: bumper("RB")
        case .holdMenu: bumper("Hold ≡")
        }
    }

    private func face(_ s: String, _ c: Color) -> some View {
        Text(s).font(.system(size: 11, weight: .heavy)).foregroundStyle(.black)
            .frame(width: 20, height: 20).background(c, in: Circle())
    }

    private func bumper(_ s: String) -> some View {
        Text(s).font(.system(size: 10, weight: .heavy)).foregroundStyle(.black)
            .padding(.horizontal, 6).frame(height: 18).background(.white.opacity(0.85), in: RoundedRectangle(cornerRadius: 5))
    }
}

/// "Ⓐ Select  Ⓑ Back …" along the bottom, shown while a controller is connected.
struct PadHints: View {
    let hints: [(PadGlyph.Kind, String)]
    @ObservedObject private var nav = PadNavigator.shared

    var body: some View {
        if nav.padConnected {
            HStack(spacing: 14) {
                ForEach(Array(hints.enumerated()), id: \.offset) { _, h in
                    HStack(spacing: 6) {
                        PadGlyph(kind: h.0)
                        if !h.1.isEmpty { Text(h.1).font(.footnote.weight(.medium)).foregroundStyle(Xbox.secondaryText) }
                    }
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 8)
            .glassPanel(radius: 22)
            .padding(.bottom, 10)
            .allowsHitTesting(false)
        }
    }
}

// MARK: Settings rows (also used by the in-stream menu)

private struct SettingLabel: View {
    let title: String
    let detail: String?
    @State private var showDetail = false

    var body: some View {
        HStack(spacing: 6) {
            Text(title).fixedSize(horizontal: false, vertical: true)
            if let detail {
                Button { showDetail.toggle() } label: {
                    Image(systemName: "info.circle").foregroundStyle(.secondary)
                        .padding(.vertical, 4).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("About \(title)")
                .popover(isPresented: $showDetail) {
                    ScrollView {
                        Text(detail).font(.callout).lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(18)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    .frame(idealWidth: 320, maxWidth: 360, idealHeight: 180, maxHeight: 350)
                    .presentationCompactAdaptation(.popover)
                }
            }
        }
    }
}

struct XboxRow<Value: View>: View {
    let id: String
    let title: String
    var detail: String? = nil
    let action: () -> Void
    @ViewBuilder var value: () -> Value

    var body: some View {
        PadButton(id: id, scale: 1, action: action) { _ in
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).foregroundStyle(.primary)
                    if let detail {
                        Text(detail).font(.caption).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 4)
                value()
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, minHeight: 30)
        }
    }
}

struct XboxToggleRow: View {
    let id: String
    let title: String
    var detail: String? = nil
    var disabled = false
    @Binding var isOn: Bool
    @ObservedObject private var nav = PadNavigator.shared

    var body: some View {
        Toggle(isOn: $isOn) {
            SettingLabel(title: title, detail: detail)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .toggleStyle(.switch)
        .disabled(disabled)
        .accessibilityHint(detail ?? "")
        .xboxFocus(nav.isFocused(id), scale: 1)
        .padFocusable(id, adjust: { d in if !disabled { isOn = d > 0 } }) {
            if !disabled { isOn.toggle() }
        }
    }
}

struct XboxChoiceRow<T: Hashable>: View {
    let id: String
    let title: String
    var detail: String? = nil
    let options: [T]
    let label: (T) -> String
    @Binding var selection: T
    @ObservedObject private var nav = PadNavigator.shared

    private func step(_ d: Int) {
        guard !options.isEmpty else { return }
        let i = options.firstIndex(of: selection) ?? 0
        selection = options[((i + d) % options.count + options.count) % options.count]
    }

    var body: some View {
        LabeledContent {
            Picker(title, selection: $selection) {
                ForEach(options, id: \.self) { option in Text(label(option)).tag(option) }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .tint(.primary)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityHint(detail ?? "")
        } label: {
            SettingLabel(title: title, detail: detail)
        }
        .xboxFocus(nav.isFocused(id), scale: 1)
        .padFocusable(id, adjust: step) { step(1) }
    }
}
