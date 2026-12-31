import SwiftUI
import UIKit

extension Color {
    private static func adaptive(_ light: UInt32, _ dark: UInt32) -> Color {
        func color(_ hex: UInt32) -> UIColor {
            UIColor(red: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1)
        }
        return Color(UIColor { $0.userInterfaceStyle == .dark ? color(dark) : color(light) })
    }

    /// PeePal yellow, from the logo
    static let brand = adaptive(0xFFE49B, 0xFFE49B)
    /// Always dark: text and icons that sit on the yellow
    static let onBrand = adaptive(0x2B2210, 0x2B2210)
    static let page = adaptive(0xFFFFFF, 0x1B1913)
    static let tint = adaptive(0xFFF4D6, 0x2C281D)
    static let ink = adaptive(0x2B2210, 0xF7F0DF)
    static let inkSoft = adaptive(0x665C45, 0xB9AF98)
    static let rule = adaptive(0xEBE2CC, 0x3B3628)
    static let openGreen = adaptive(0x1F6B3A, 0x86D39C)
    static let alert = adaptive(0xA3341F, 0xFFA48F)
}

extension Font {
    // Avenir Next, as in the first version, but growing with the reader's text size
    static let titleLarge = custom("AvenirNext-Bold", size: 26, relativeTo: .title)
    static let titleSmall = custom("AvenirNext-Bold", size: 20, relativeTo: .title3)
    static let rowTitle = custom("AvenirNext-DemiBold", size: 17, relativeTo: .headline)
    static let text = custom("AvenirNext-Medium", size: 16, relativeTo: .body)
    static let small = custom("AvenirNext-Medium", size: 14, relativeTo: .subheadline)
    static let smallBold = custom("AvenirNext-DemiBold", size: 14, relativeTo: .subheadline)
}

extension Color {
    /// The map panel. iOS 26 and later draw their own Liquid Glass behind it.
    static var panel: Color {
        if #available(iOS 26, *) { return page.opacity(0.82) } // Enough of a base for small text to stay readable
        return .page
    }
}

extension View {
    /// Liquid Glass for controls that float over the map; a plain raised circle before iOS 26
    @ViewBuilder func floatingCircle() -> some View {
        if #available(iOS 26, *) {
            glassEffect(.regular.interactive(), in: .circle)
        } else {
            background(Color.page, in: Circle()).shadow(color: .black.opacity(0.18), radius: 6, y: 2)
        }
    }

    @ViewBuilder func panelBackground() -> some View {
        if #available(iOS 26, *) { self } else { presentationBackground(Color.page) }
    }
}

struct MainButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.rowTitle)
            .foregroundColor(isEnabled ? .onBrand : .inkSoft)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 52)
            .padding(.horizontal, 16)
            .background(isEnabled ? Color.brand : .clear, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(isEnabled ? .clear : Color.rule, lineWidth: 1))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

struct SecondButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.rowTitle)
            .foregroundColor(.ink)
            .frame(maxWidth: .infinity, minHeight: 48)
            .padding(.horizontal, 12)
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.inkSoft, lineWidth: 1))
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

/// A text-only button with a full-size touch target
struct TextButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.smallBold)
            .foregroundColor(.ink)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

struct FilterChip: View {
    let title: String
    @Binding var isOn: Bool

    var body: some View {
        Button { isOn.toggle() } label: {
            HStack(spacing: 6) {
                if isOn { Image(systemName: "checkmark").font(.caption.bold()) }
                Text(title).font(.smallBold)
            }
            .foregroundColor(isOn ? .onBrand : .ink)
            .padding(.horizontal, 14)
            .frame(minHeight: 36)
            .background(isOn ? Color.brand : .clear, in: Capsule())
            .overlay(Capsule().stroke(isOn ? .clear : Color.inkSoft.opacity(0.6), lineWidth: 1))
            .frame(minHeight: 44) // Full-size touch target
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

/// A labelled field, so the question stays visible while someone types
struct LabelledField<Field: View>: View {
    let label: String
    var problem: String?
    @ViewBuilder let field: Field

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.smallBold).foregroundColor(.ink)
            field
                .font(.text)
                .foregroundColor(.ink)
                .padding(.horizontal, 14)
                .frame(minHeight: 48)
                .background(Color.page, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(problem == nil ? Color.inkSoft.opacity(0.7) : .alert, lineWidth: 1))
                .accessibilityLabel(label)
            if let problem {
                Text(problem).font(.small).foregroundColor(.alert)
            }
        }
    }
}

struct Notice: View {
    let text: String
    var isProblem = false

    var body: some View {
        Label {
            Text(text).font(.small).fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: isProblem ? "exclamationmark.triangle.fill" : "info.circle.fill")
        }
        .foregroundColor(isProblem ? .alert : .ink)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.tint, in: RoundedRectangle(cornerRadius: 12))
    }
}

/// One choice in a short list, with the whole row tappable
struct ChoiceRow: View {
    let title: String
    let isChosen: Bool
    let choose: () -> Void

    var body: some View {
        Button(action: choose) {
            HStack(spacing: 12) {
                Image(systemName: isChosen ? "largecircle.fill.circle" : "circle").font(.title3)
                Text(title).font(.text).multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .foregroundColor(isChosen ? .onBrand : .ink)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(minHeight: 52)
            .background(isChosen ? Color.brand : Color.tint, in: RoundedRectangle(cornerRadius: 12))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}
