import SwiftUI
import UIKit

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }

    init(hex: String, alpha: Double = 1.0) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)

        if cleaned.count == 8 {
            let a = Double((value >> 24) & 0xFF) / 255.0
            let r = Double((value >> 16) & 0xFF) / 255.0
            let g = Double((value >> 8) & 0xFF) / 255.0
            let b = Double(value & 0xFF) / 255.0
            self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
        } else {
            self.init(hex: UInt32(value), alpha: alpha)
        }
    }

    /// Adaptive light/dark color while preserving the established warm parchment palette in light mode.
    static func adaptive(light: UInt32, dark: UInt32, alpha: Double = 1.0) -> Color {
        Color(uiColor: UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            let r = CGFloat((hex >> 16) & 0xFF) / 255.0
            let g = CGFloat((hex >> 8) & 0xFF) / 255.0
            let b = CGFloat(hex & 0xFF) / 255.0
            return UIColor(red: r, green: g, blue: b, alpha: CGFloat(alpha))
        })
    }

    func rgbHexKey() -> String {
        let ui = UIColor(self)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        ui.getRed(&r, green: &g, blue: &b, alpha: &a)
        return String(format: "%02X%02X%02X",
                      Int((r * 255).rounded()),
                      Int((g * 255).rounded()),
                      Int((b * 255).rounded()))
    }
}

enum AppFontFamily {
    case sourceSerif
    case sfPro
}

enum MTheme {
    // Core established brand & heritage colors
    static let canvas       = Color.adaptive(light: 0xEDE3C3, dark: 0x1D1610)
    static let paper        = Color.adaptive(light: 0xF5EDD6, dark: 0x2A2018)
    static let surfaceCard  = Color.adaptive(light: 0xFBFCF8, dark: 0x33281E)
    static let surfacePill  = Color.adaptive(light: 0xFFF7E7, dark: 0x35291F)
    static let surfaceFrame = Color.adaptive(light: 0xE3D2AC, dark: 0x4E3D2B)
    static let ink          = Color.adaptive(light: 0x1A1009, dark: 0xF5EDD6)
    static let textPrimary  = Color.adaptive(light: 0x171717, dark: 0xF7F0DE)
    static let textSecondary = Color.adaptive(light: 0x72200A, dark: 0xF0C79E)
    /// Darkened warm ochre for >= 4.5:1 WCAG AA contrast on parchment cards.
    static let textMuted    = Color.adaptive(light: 0x765331, dark: 0xCCB08F)
    static let textSubtle   = Color.adaptive(light: 0x5A4F3E, dark: 0xC6B79F)
    static let border       = Color.adaptive(light: 0xC9A96E, dark: 0x7A6242)
    static let accent       = Color.adaptive(light: 0xC15023, dark: 0xD96A3B)
    static let selectedFill = Color.adaptive(light: 0xF0D9A8, dark: 0x56412B)
    static let tabHighlight = Color.adaptive(light: 0xEEE4D1, dark: 0x493A2B)
    static let trackBg      = Color.adaptive(light: 0xDDD5C8, dark: 0x3E3228)

    static let terracotta = Color(hex: "#B5451B")
    static let mustard    = Color(hex: "#D4960A")
    static let leaf       = Color(hex: "#3A6B35")
    static let rose       = Color(hex: "#A8304A")

    // Semantic tokens for adaptive light/dark UI elements
    static let onAccent           = Color(hex: "#F9F6F0")
    static let onboardingLogoBg   = Color.adaptive(light: 0xFEF1E1, dark: 0x35291F)
    static let onboardingLogoRing = Color.adaptive(light: 0xBB623F, dark: 0xD96A3B)
    static let lockedStone        = Color.adaptive(light: 0xCFC8BC, dark: 0x3B342D)
    static let lockedInk          = Color.adaptive(light: 0x4F4A42, dark: 0xC6B79F)
    static let lockedBadge        = Color.adaptive(light: 0x5E5852, dark: 0x5E564E)
    static let roadBase           = Color.adaptive(light: 0xA0714F, dark: 0x6E4B33)
    static let roadThread         = Color.adaptive(light: 0xF5EDD6, dark: 0xC9A96E)

    // Shared layout tokens
    static let floatingTabBarClearance: CGFloat = 92
    static let radiusControl: CGFloat = 8
    static let radiusCard: CGFloat = 14

    /// Paper canvas surface (stays bright warm white in light mode so folk pigments read authentically).
    static let artworkCanvas = Color(hex: "#FBFCF8")

    static func font(
        _ family: AppFontFamily = .sourceSerif,
        size: CGFloat,
        weight: Font.Weight = .regular
    ) -> Font {
        MFonts.make(family: family, size: size, weight: weight)
    }

    private static let resolvedFrauncesFamily: String? = {
        UIFont.familyNames.first { $0.localizedCaseInsensitiveContains("fraunces") }
    }()

    static func luminari(size: CGFloat, relativeTo textStyle: UIFont.TextStyle = .title2, maxScale: CGFloat? = nil) -> Font {
        let fontName = UIFont(name: "Luminari-Regular", size: size) != nil ? "Luminari-Regular" : "Luminari"
        if let maxScale {
            let scaledSize = min(UIFontMetrics(forTextStyle: textStyle).scaledValue(for: size), size * maxScale)
            return .custom(fontName, fixedSize: scaledSize)
        }
        return .custom(fontName, size: size, relativeTo: textStyle.swiftUIStyle)
    }

    static func fraunces(
        size: CGFloat,
        weight: Font.Weight = .regular,
        italic: Bool = false,
        relativeTo textStyle: UIFont.TextStyle = .body,
        maxScale: CGFloat? = nil
    ) -> Font {
        let wght: Double = {
            switch weight {
            case .black, .heavy: return 900
            case .bold: return 700
            case .semibold: return 600
            case .medium: return 500
            default: return 400
            }
        }()
        if let family = resolvedFrauncesFamily,
           let baseName = UIFont.fontNames(forFamilyName: family).first(where: {
               italic ? $0.localizedCaseInsensitiveContains("italic") : !$0.localizedCaseInsensitiveContains("italic")
           }) ?? UIFont.fontNames(forFamilyName: family).first {
            // OpenType variation axes matching established identity: SOFT = 0, WONK = 1, wght = requested weight
            let desc = UIFontDescriptor(fontAttributes: [
                .name: baseName,
                UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String): [
                    0x77676874: wght,
                    0x534F4654: 0.0,
                    0x574F4E4B: 1.0
                ]
            ])
            let baseFont = UIFont(descriptor: desc, size: size)
            let metrics = UIFontMetrics(forTextStyle: textStyle)
            let scaledFont = maxScale.map { metrics.scaledFont(for: baseFont, maximumPointSize: size * $0) } ?? metrics.scaledFont(for: baseFont)
            return Font(scaledFont)
        }
        return .system(textStyle.swiftUIStyle, design: .serif, weight: weight)
    }

    static let heading: Font = MFonts.make(family: .sourceSerif, size: 22, weight: .semibold, relativeTo: .title2)
    static let body: Font = MFonts.make(family: .sfPro, size: 15, weight: .regular, relativeTo: .body)
}

private extension UIFont.TextStyle {
    var swiftUIStyle: Font.TextStyle {
        switch self {
        case .largeTitle:  return .largeTitle
        case .title1:      return .title
        case .title2:      return .title2
        case .title3:      return .title3
        case .headline:    return .headline
        case .subheadline: return .subheadline
        case .callout:     return .callout
        case .footnote:    return .footnote
        case .caption1:    return .caption
        case .caption2:    return .caption2
        default:           return .body
        }
    }
}

/// Unified primary call-to-action button style: clean terracotta fill without heavy dark borders.
struct PrimaryCTAButtonStyle: ButtonStyle {
    var maxWidth: CGFloat? = .infinity

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(MTheme.fraunces(size: 15, weight: .semibold, relativeTo: .headline))
            .tracking(0.8)
            .foregroundColor(MTheme.onAccent)
            .frame(maxWidth: maxWidth)
            .frame(minHeight: 52)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(MTheme.accent)
            )
            .opacity(configuration.isPressed ? 0.88 : 1.0)
            .scaleEffect(configuration.isPressed ? 0.985 : 1.0)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

/// Visual chrome matching PrimaryCTAButtonStyle for NavigationLink labels.
struct PrimaryCTALabel<Content: View>: View {
    var maxWidth: CGFloat? = .infinity
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .font(MTheme.fraunces(size: 15, weight: .semibold, relativeTo: .headline))
            .tracking(0.8)
            .foregroundColor(MTheme.onAccent)
            .frame(maxWidth: maxWidth)
            .frame(minHeight: 52)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(MTheme.accent)
            )
    }
}

enum MFonts {
    static func make(
        family: AppFontFamily,
        size: CGFloat,
        weight: Font.Weight,
        relativeTo textStyle: UIFont.TextStyle = .body
    ) -> Font {
        switch family {
        case .sourceSerif:
            return MTheme.fraunces(size: size, weight: weight, relativeTo: textStyle)
        case .sfPro:
            return .system(size: size, weight: weight, design: .default)
        }
    }
}

/// Shared parchment backdrop that scales cleanly across iPhone, iPad, Landscape, and Dark Mode.
struct ParchmentBackground: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Image("backg")
                    .resizable()
                    .scaledToFill()
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()

                if colorScheme == .dark {
                    Color(hex: "#18110B").opacity(0.84)
                }
            }
        }
        .ignoresSafeArea()
    }
}

// Reference-counted tab bar hiding so pushing LevelIntroView -> DrawScreen never flickers or un-hides the tab bar.
private struct TabBarHideTokensKey: EnvironmentKey {
    static let defaultValue: Binding<Set<UUID>> = .constant([])
}

extension EnvironmentValues {
    var tabBarHideTokens: Binding<Set<UUID>> {
        get { self[TabBarHideTokensKey.self] }
        set { self[TabBarHideTokensKey.self] = newValue }
    }
}

extension View {
    func hidesFloatingTabBar(_ hidden: Bool = true) -> some View {
        modifier(HideFloatingTabBarModifier(hidden: hidden))
    }
}

private struct HideFloatingTabBarModifier: ViewModifier {
    let hidden: Bool
    @Environment(\.tabBarHideTokens) private var hideTokens
    @State private var token = UUID()

    func body(content: Content) -> some View {
        content
            .onAppear {
                if hidden {
                    DispatchQueue.main.async {
                        hideTokens.wrappedValue.insert(token)
                    }
                }
            }
            .onDisappear {
                if hidden {
                    DispatchQueue.main.async {
                        hideTokens.wrappedValue.remove(token)
                    }
                }
            }
    }
}

private struct SelectAppTabKey: EnvironmentKey {
    static let defaultValue: (Int) -> Void = { _ in }
}

extension EnvironmentValues {
    var selectAppTab: (Int) -> Void {
        get { self[SelectAppTabKey.self] }
        set { self[SelectAppTabKey.self] = newValue }
    }
}

private struct JourneyNextLevelKey: EnvironmentKey {
    static let defaultValue: ((Int) -> Void)? = nil
}

extension EnvironmentValues {
    var openNextLevel: ((Int) -> Void)? {
        get { self[JourneyNextLevelKey.self] }
        set { self[JourneyNextLevelKey.self] = newValue }
    }
}

/// Restores the native UIKit edge swipe-back gesture on pushed screens that hide the navigation bar.
struct EnableInteractivePopGesture: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> Controller { Controller() }
    func updateUIViewController(_ uiViewController: Controller, context: Context) {}

    final class Controller: UIViewController, UIGestureRecognizerDelegate {
        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            navigationController?.interactivePopGestureRecognizer?.isEnabled = true
            navigationController?.interactivePopGestureRecognizer?.delegate = self
        }

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            (navigationController?.viewControllers.count ?? 0) > 1
        }
    }
}

extension View {
    func enablesInteractivePopGesture() -> some View {
        background(EnableInteractivePopGesture().frame(width: 0, height: 0))
    }
}

enum ColorTheme: CaseIterable {
    case classic, earthy, indigoNight, festive

    var label: String {
        switch self {
        case .classic: return "Classic"
        case .earthy: return "Earthy"
        case .indigoNight: return "Indigo"
        case .festive: return "Festive"
        }
    }
}

struct PigmentSwatch: Identifiable {
    let id: String
    let name: String
    let origin: String
    let color: Color

    init(name: String, origin: String, hex: String) {
        self.id = "\(name)-\(hex)"
        self.name = name
        self.origin = origin
        self.color = Color(hex: hex)
    }
}

struct MadhubaniPalettes {
    static func swatches(for theme: ColorTheme) -> [PigmentSwatch] {
        switch theme {
        case .classic:
            return [
                PigmentSwatch(name: "Sindoor Red", origin: "Kusum flower & sindoor", hex: "#C0392B"),
                PigmentSwatch(name: "Turmeric Gold", origin: "Ground haldi root", hex: "#E8A020"),
                PigmentSwatch(name: "Peepal Green", origin: "Crushed leaves & bel", hex: "#2E7D32"),
                PigmentSwatch(name: "Royal Indigo", origin: "Natural neel plant", hex: "#283593"),
                PigmentSwatch(name: "Kohl Ink", origin: "Lampblack soot & gum", hex: "#1A1009"),
                PigmentSwatch(name: "Marigold", origin: "Palash & genda petals", hex: "#F4890A"),
                PigmentSwatch(name: "Ochre Yellow", origin: "Mineral clay & pollen", hex: "#DEB824"),
                PigmentSwatch(name: "Alta Crimson", origin: "Red lac dye", hex: "#7B1830"),
                PigmentSwatch(name: "Peacock Teal", origin: "Indigo blended with leaf", hex: "#00695C"),
                PigmentSwatch(name: "Bark Brown", origin: "Tree bark & earth", hex: "#6D4C1F"),
                PigmentSwatch(name: "Rice Cream", origin: "Ground rice paste (aripan)", hex: "#F5EDD6")
            ]
        case .earthy:
            return [
                PigmentSwatch(name: "Terracotta", origin: "Red river clay (geru)", hex: "#C1440E"),
                PigmentSwatch(name: "Clay Sienna", origin: "Sun-baked loam earth", hex: "#A05C3B"),
                PigmentSwatch(name: "Mustard Earth", origin: "Haldi & yellow ochre", hex: "#C8922A"),
                PigmentSwatch(name: "Moss Leaf", origin: "Aged green leaf wash", hex: "#6B7C45"),
                PigmentSwatch(name: "Sandstone", origin: "Powdered silt & chalk", hex: "#D9C5A0"),
                PigmentSwatch(name: "Charcoal", origin: "Wood ash & soot", hex: "#3D3D3D"),
                PigmentSwatch(name: "Tamarind", origin: "Seed & bark extract", hex: "#5C3A1E"),
                PigmentSwatch(name: "River Slate", origin: "Mineral mud & neel", hex: "#4A7C74"),
                PigmentSwatch(name: "Brick Red", origin: "Kiln earth pigment", hex: "#9B3A1A"),
                PigmentSwatch(name: "Linen", origin: "Unbleached rice & chalk", hex: "#EDE0C4")
            ]
        case .indigoNight:
            return [
                PigmentSwatch(name: "Deep Indigo", origin: "Fermented neel leaf", hex: "#1A1B6B"),
                PigmentSwatch(name: "Midnight Blue", origin: "Indigo & lampblack", hex: "#0D1B3E"),
                PigmentSwatch(name: "Monsoon Gray", origin: "Ash & rice water", hex: "#4A5568"),
                PigmentSwatch(name: "Moon Cream", origin: "Rice paste wash", hex: "#F0E6C8"),
                PigmentSwatch(name: "Antique Gold", origin: "Ochre & turmeric", hex: "#B8973C"),
                PigmentSwatch(name: "Forest Teal", origin: "Neel & crushed leaf", hex: "#1B6B6A"),
                PigmentSwatch(name: "Lotus Plum", origin: "Beet & lac tint", hex: "#6B2D5E"),
                PigmentSwatch(name: "Night Ink", origin: "Deep lampblack soot", hex: "#0C0C14"),
                PigmentSwatch(name: "River Blue", origin: "Diluted neel wash", hex: "#3A6186"),
                PigmentSwatch(name: "Mist Silver", origin: "Chalk & fine ash", hex: "#9BA3B2")
            ]
        case .festive:
            return [
                PigmentSwatch(name: "Kumkum Red", origin: "Haldi & lime crimson", hex: "#E31E24"),
                PigmentSwatch(name: "Gulal Pink", origin: "Rose & hibiscus petals", hex: "#E91E8C"),
                PigmentSwatch(name: "Saffron", origin: "Kesar & palash bloom", hex: "#F47920"),
                PigmentSwatch(name: "Haldi Yellow", origin: "Fresh turmeric root", hex: "#F8C300"),
                PigmentSwatch(name: "Parrot Green", origin: "Young bean & leaf juice", hex: "#78BE20"),
                PigmentSwatch(name: "Krishna Blue", origin: "Bright indigo & chalk", hex: "#0077B6"),
                PigmentSwatch(name: "Jamun Purple", origin: "Crushed jamun berry", hex: "#7B2FBE"),
                PigmentSwatch(name: "Lagoon Cyan", origin: "Mineral blue wash", hex: "#00B4D8"),
                PigmentSwatch(name: "Kesariya", origin: "Marigold & kesar", hex: "#F4A500"),
                PigmentSwatch(name: "Kohl Ink", origin: "Lampblack soot & gum", hex: "#1A1009"),
                PigmentSwatch(name: "Chalk White", origin: "Lime & rice powder", hex: "#FAFAF0")
            ]
        }
    }

    static func colors(for theme: ColorTheme) -> [Color] {
        swatches(for: theme).map(\.color)
    }

    static func name(for color: Color) -> String {
        let key = color.rgbHexKey()
        for theme in ColorTheme.allCases {
            if let match = swatches(for: theme).first(where: { $0.color.rgbHexKey() == key }) {
                return match.name
            }
        }
        return "Custom Pigment"
    }

    static func origin(for color: Color) -> String? {
        let key = color.rgbHexKey()
        for theme in ColorTheme.allCases {
            if let match = swatches(for: theme).first(where: { $0.color.rgbHexKey() == key }) {
                return match.origin
            }
        }
        return nil
    }
}
