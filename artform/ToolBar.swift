import SwiftUI

enum BrushStroke: String, CaseIterable {
    case single, double_, singleWavy, doubleWavy
    var label: String {
        switch self {
        case .single:     return "Single"
        case .double_:    return "Double"
        case .singleWavy: return "Single Wavy"
        case .doubleWavy: return "Double Wavy"
        }
    }
    var subtitle: String {
        switch self {
        case .single:     return "Clean contour line"
        case .double_:    return "Traditional bold outline"
        case .singleWavy: return "Rhythmic border wave"
        case .doubleWavy: return "Decorative folk frame"
        }
    }
    var icon: String {
        switch self {
        case .single:     return "minus"
        case .double_:    return "equal"
        case .singleWavy: return "wave.3.right"
        case .doubleWavy: return "waveform"
        }
    }
}

enum FillPattern: String, CaseIterable {
    case dots, stripes, crosshatch, waves, checks
    var label: String { rawValue.capitalized }
    var subtitle: String {
        switch self {
        case .dots:       return "Bindu stipple fill"
        case .stripes:    return "Kachni parallel lines"
        case .crosshatch: return "Woven kachni shading"
        case .waves:      return "Flowing water rhythm"
        case .checks:     return "Geometric woven motif"
        }
    }
    var icon: String {
        switch self {
        case .dots:       return "circle.grid.3x3.fill"
        case .stripes:    return "line.diagonal"
        case .crosshatch: return "grid"
        case .waves:      return "water.waves"
        case .checks:     return "checkerboard.rectangle"
        }
    }
}

enum DrawTool {
    case brush, bucket, pattern, eraser
}

enum EraserSize: String, CaseIterable {
    case small, medium, large
    var label: String { rawValue.capitalized }
    var width: CGFloat {
        switch self {
        case .small:  return 8
        case .medium: return 16
        case .large:  return 28
        }
    }
    var icon: String {
        switch self {
        case .small:  return "circle.fill"
        case .medium: return "circle.inset.filled"
        case .large:  return "largecircle.fill.circle"
        }
    }
}

struct FloatingToolbar: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding var activeTool: DrawTool
    @Binding var brushStroke: BrushStroke
    @Binding var fillPattern: FillPattern
    let canUndo: Bool
    let canRedo: Bool
    var onUndo: () -> Void
    var onRedo: () -> Void
    @Binding var selectedColor: Color
    var onEraserSizeChange: ((CGFloat) -> Void)? = nil
    var symmetryOn: Bool = false
    var symmetryMode: SymmetryMode = .vertical
    var onToggleSymmetry: (() -> Void)? = nil
    var onSelectSymmetryMode: ((SymmetryMode) -> Void)? = nil
    var canClear: Bool = false
    var onClear: (() -> Void)? = nil
    var isMenuOpen: Binding<Bool>? = nil

    @State private var openMenu: OpenMenu? = nil
    @State private var selectedTheme: ColorTheme = .classic
    @State private var eraserSize: EraserSize = .medium
    @Namespace private var toolNamespace

    enum OpenMenu: Equatable {
        case brush, pattern, palette, eraser, symmetry
    }

    private var menuTransition: AnyTransition {
        reduceMotion ? .opacity : .scale(scale: 0.9, anchor: .bottom).combined(with: .opacity)
    }

    var body: some View {
        VStack(spacing: 10) {
            if let menu = openMenu {
                menuContent(for: menu)
                    .transition(menuTransition)
            }

            expandedPill
        }
        .animation(reduceMotion ? .none : .spring(response: 0.26, dampingFraction: 0.78), value: openMenu)
        .onChange(of: openMenu) { _, newValue in
            isMenuOpen?.wrappedValue = (newValue != nil)
        }
        .onChange(of: isMenuOpen?.wrappedValue ?? false) { _, newValue in
            if !newValue && openMenu != nil {
                openMenu = nil
            }
        }
    }

    @ViewBuilder
    private func menuContent(for menu: OpenMenu) -> some View {
        switch menu {
        case .brush:
            VerticalMenu(
                title: "Brush Stroke",
                items: BrushStroke.allCases.map {
                    MenuItem(id: $0.rawValue, label: $0.label, subtitle: $0.subtitle, icon: $0.icon, isSelected: brushStroke == $0)
                },
                onSelect: { id in
                    if let s = BrushStroke.allCases.first(where: { $0.rawValue == id }) {
                        Haptics.selection()
                        brushStroke = s
                        activeTool = .brush
                    }
                    openMenu = nil
                }
            )
        case .pattern:
            VerticalMenu(
                title: "Fill Pattern",
                items: FillPattern.allCases.map {
                    MenuItem(id: $0.rawValue, label: $0.label, subtitle: $0.subtitle, icon: $0.icon, isSelected: fillPattern == $0)
                },
                onSelect: { id in
                    if let p = FillPattern.allCases.first(where: { $0.rawValue == id }) {
                        Haptics.selection()
                        fillPattern = p
                        activeTool = .pattern
                    }
                    openMenu = nil
                }
            )
        case .eraser:
            VerticalMenu(
                title: "Eraser Size",
                items: EraserSize.allCases.map {
                    MenuItem(id: $0.rawValue, label: $0.label, subtitle: nil, icon: $0.icon, isSelected: eraserSize == $0)
                },
                onSelect: { id in
                    if let size = EraserSize.allCases.first(where: { $0.rawValue == id }) {
                        Haptics.selection()
                        eraserSize = size
                        activeTool = .eraser
                        onEraserSizeChange?(size.width)
                    }
                    openMenu = nil
                }
            )
        case .palette:
            PalettePanel(
                selectedColor: $selectedColor,
                selectedTheme: $selectedTheme,
                onDismiss: {}
            )
        case .symmetry:
            VerticalMenu(
                title: "Symmetry",
                items: SymmetryMode.allCases.map {
                    MenuItem(
                        id: $0.rawValue,
                        label: $0.label,
                        subtitle: $0.subtitle,
                        icon: $0.icon,
                        isSelected: symmetryOn && symmetryMode == $0
                    )
                },
                onSelect: { id in
                    if let mode = SymmetryMode.allCases.first(where: { $0.rawValue == id }) {
                        Haptics.selection()
                        onSelectSymmetryMode?(mode)
                    }
                    openMenu = nil
                }
            )
        }
    }

    private var expandedPill: some View {
        HStack(spacing: 0) {
            ToolbarButton(
                icon: "paintbrush.pointed",
                label: "Brush",
                detail: brushStroke.label,
                hasSubmenu: true,
                isSelected: activeTool == .brush,
                namespace: toolNamespace,
                action: {
                    if activeTool == .brush {
                        openMenu = openMenu == .brush ? nil : .brush
                    } else {
                        activeTool = .brush
                        openMenu = nil
                    }
                },
                onLongPress: {
                    activeTool = .brush
                    openMenu = openMenu == .brush ? nil : .brush
                }
            )

            ToolbarButton(
                icon: "drop.fill",
                label: "Fill bucket",
                detail: "Solid color",
                hasSubmenu: false,
                isSelected: activeTool == .bucket,
                namespace: toolNamespace,
                action: {
                    activeTool = .bucket
                    openMenu = nil
                },
                onLongPress: {
                    activeTool = .bucket
                    openMenu = nil
                }
            )

            ToolbarButton(
                icon: "paintbrush",
                label: "Pattern fill",
                detail: fillPattern.label,
                hasSubmenu: true,
                isSelected: activeTool == .pattern,
                namespace: toolNamespace,
                action: {
                    if activeTool == .pattern {
                        openMenu = openMenu == .pattern ? nil : .pattern
                    } else {
                        activeTool = .pattern
                        openMenu = nil
                    }
                },
                onLongPress: {
                    activeTool = .pattern
                    openMenu = openMenu == .pattern ? nil : .pattern
                }
            )

            ToolbarButton(
                icon: "eraser",
                label: "Eraser",
                detail: eraserSize.label,
                hasSubmenu: true,
                isSelected: activeTool == .eraser,
                namespace: toolNamespace,
                action: {
                    if activeTool == .eraser {
                        openMenu = openMenu == .eraser ? nil : .eraser
                    } else {
                        activeTool = .eraser
                        openMenu = nil
                    }
                },
                onLongPress: {
                    activeTool = .eraser
                    openMenu = openMenu == .eraser ? nil : .eraser
                }
            )

            if let onToggleSymmetry {
                ToolbarButton(
                    icon: symmetryMode.icon,
                    label: "Symmetry",
                    detail: symmetryOn ? symmetryMode.label : "Off",
                    hint: "Double tap to toggle symmetry, press and hold for symmetry modes",
                    hasSubmenu: true,
                    isSelected: symmetryOn,
                    action: {
                        onToggleSymmetry()
                        openMenu = nil
                    },
                    onLongPress: {
                        openMenu = openMenu == .symmetry ? nil : .symmetry
                    }
                )
            }

            pillDivider

            PaletteToolbarButton(selectedColor: selectedColor, isActive: openMenu == .palette) {
                SoundFX.playTap()
                openMenu = openMenu == .palette ? nil : .palette
            }

            pillDivider

            ToolbarButton(
                icon: "arrow.uturn.backward",
                label: "Undo",
                detail: nil,
                hint: "Reverts the last stroke or fill",
                hasSubmenu: false,
                isSelected: false,
                isDisabled: !canUndo,
                action: {
                    onUndo()
                    openMenu = nil
                },
                onLongPress: {
                    onUndo()
                    openMenu = nil
                }
            )

            ToolbarButton(
                icon: "arrow.uturn.forward",
                label: "Redo",
                detail: nil,
                hint: "Restores the last undone stroke or fill",
                hasSubmenu: false,
                isSelected: false,
                isDisabled: !canRedo,
                action: {
                    onRedo()
                    openMenu = nil
                },
                onLongPress: {
                    onRedo()
                    openMenu = nil
                }
            )

            if let onClear {
                ToolbarButton(
                    icon: "trash",
                    label: "Clear canvas",
                    detail: nil,
                    hint: "Opens confirmation to clear the drawing",
                    hasSubmenu: false,
                    isSelected: false,
                    isDisabled: !canClear,
                    action: {
                        onClear()
                        openMenu = nil
                    },
                    onLongPress: {
                        onClear()
                        openMenu = nil
                    }
                )
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .frame(maxWidth: 420)
        .background(pillBackground)
    }

    private var pillBackground: some View {
        Capsule()
            .fill(MTheme.paper)
            .shadow(color: Color.black.opacity(0.16), radius: 10, x: 0, y: 4)
            .overlay(Capsule().strokeBorder(MTheme.border, lineWidth: 1))
    }

    private var pillDivider: some View {
        Rectangle()
            .fill(MTheme.border.opacity(0.55))
            .frame(width: 1, height: 22)
            .padding(.horizontal, 1)
            .accessibilityHidden(true)
    }
}

struct PaletteToolbarButton: View {
    let selectedColor: Color
    let isActive: Bool
    let action: () -> Void

    var body: some View {
        let pigmentName = MadhubaniPalettes.name(for: selectedColor)
        Button(action: action) {
            ZStack {
                RoundedRectangle(cornerRadius: MTheme.radiusControl)
                    .fill(isActive ? MTheme.selectedFill : Color.clear)
                    .overlay(
                        RoundedRectangle(cornerRadius: MTheme.radiusControl)
                            .strokeBorder(isActive ? MTheme.border : Color.clear, lineWidth: 1)
                    )
                    .frame(width: 36, height: 38)
                Circle()
                    .fill(selectedColor)
                    .frame(width: 22, height: 22)
                    .overlay(Circle().strokeBorder(MTheme.ink.opacity(0.28), lineWidth: 1.5))
                    .shadow(color: selectedColor.opacity(0.35), radius: 2, x: 0, y: 1)
            }
            .frame(minWidth: 32, maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Color palette")
        .accessibilityValue(pigmentName)
        .accessibilityHint("Opens traditional Madhubani pigment palettes")
    }
}

struct PalettePanel: View {
    @Binding var selectedColor: Color
    @Binding var selectedTheme: ColorTheme
    let onDismiss: () -> Void

    private let columns = [GridItem(.adaptive(minimum: 40), spacing: 4)]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            themeScroller
                .padding(.top, 12)
            Divider()
                .background(MTheme.border.opacity(0.45))
                .padding(.horizontal, 12)
            colorGrid
                .padding(.horizontal, 12)

            HStack(alignment: .center, spacing: 8) {
                Circle()
                    .fill(selectedColor)
                    .frame(width: 12, height: 12)
                    .overlay(Circle().strokeBorder(MTheme.ink.opacity(0.25), lineWidth: 0.75))
                VStack(alignment: .leading, spacing: 1) {
                    Text(MadhubaniPalettes.name(for: selectedColor))
                        .font(MTheme.fraunces(size: 12, weight: .medium, relativeTo: .caption1))
                        .foregroundColor(MTheme.textSecondary)
                    if let origin = MadhubaniPalettes.origin(for: selectedColor) {
                        Text(origin)
                            .font(MTheme.fraunces(size: 10, italic: true, relativeTo: .caption2))
                            .foregroundColor(MTheme.textMuted)
                    }
                }
                Spacer()
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 12)
        }
        .frame(maxWidth: 300)
        .background(
            RoundedRectangle(cornerRadius: MTheme.radiusCard)
                .fill(MTheme.paper)
                .shadow(color: Color.black.opacity(0.18), radius: 12, x: 0, y: 4)
                .overlay(RoundedRectangle(cornerRadius: MTheme.radiusCard).strokeBorder(MTheme.border, lineWidth: 1))
        )
    }

    private var themeScroller: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(ColorTheme.allCases, id: \.label) { theme in
                    ThemeChip(theme: theme, isSelected: selectedTheme == theme) {
                        Haptics.selection()
                        selectedTheme = theme
                    }
                }
            }
            .padding(.horizontal, 12)
        }
    }

    private var colorGrid: some View {
        LazyVGrid(columns: columns, spacing: 4) {
            ForEach(MadhubaniPalettes.swatches(for: selectedTheme)) { swatch in
                ColorSwatch(
                    swatch: swatch,
                    selectedColor: $selectedColor,
                    onSelect: onDismiss
                )
            }
        }
    }
}

private struct ThemeChip: View {
    let theme: ColorTheme
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            Text(theme.label)
                .font(MTheme.fraunces(size: 12, weight: isSelected ? .semibold : .regular, relativeTo: .caption1))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .foregroundColor(isSelected ? MTheme.accent : MTheme.textSecondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .frame(minHeight: 32)
                .background(
                    Capsule()
                        .fill(isSelected ? MTheme.selectedFill : Color.clear)
                        .overlay(
                            Capsule().strokeBorder(
                                isSelected ? MTheme.accent.opacity(0.45) : MTheme.border.opacity(0.45),
                                lineWidth: 1
                            )
                        )
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(theme.label) pigment palette")
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}

struct ColorSwatch: View {
    let swatch: PigmentSwatch
    @Binding var selectedColor: Color
    let onSelect: () -> Void

    private var isSelected: Bool {
        swatch.color.rgbHexKey() == selectedColor.rgbHexKey()
    }

    var body: some View {
        Button {
            Haptics.selection()
            selectedColor = swatch.color
            onSelect()
        } label: {
            Circle()
                .fill(swatch.color)
                .frame(width: 30, height: 30)
                .overlay(
                    Circle().strokeBorder(
                        isSelected ? MTheme.accent : MTheme.ink.opacity(0.2),
                        lineWidth: isSelected ? 2.5 : 1.0
                    )
                )
                .shadow(color: swatch.color.opacity(0.35), radius: 2, x: 0, y: 1)
                .scaleEffect(isSelected ? 1.12 : 1.0)
                .animation(.spring(response: 0.2, dampingFraction: 0.7), value: isSelected)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(swatch.name)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}

struct MenuItem {
    let id: String
    let label: String
    var subtitle: String? = nil
    let icon: String
    let isSelected: Bool
}

struct VerticalMenu: View {
    let title: String
    let items: [MenuItem]
    let onSelect: (String) -> Void

    var body: some View {
        VStack(spacing: 0) {
            Text(title.uppercased())
                .font(MTheme.fraunces(size: 10, weight: .semibold, relativeTo: .caption2))
                .tracking(0.8)
                .foregroundColor(MTheme.textMuted)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 14)
                .padding(.top, 10)
                .padding(.bottom, 6)

            ForEach(items, id: \.id) { item in
                Button { onSelect(item.id) } label: {
                    HStack(spacing: 10) {
                        Image(systemName: item.icon)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(item.isSelected ? MTheme.accent : MTheme.ink)
                            .frame(width: 20)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(item.label)
                                .font(MTheme.fraunces(size: 13, weight: item.isSelected ? .semibold : .regular, relativeTo: .footnote))
                                .foregroundColor(item.isSelected ? MTheme.accent : MTheme.textSecondary)
                            if let subtitle = item.subtitle {
                                Text(subtitle)
                                    .font(MTheme.fraunces(size: 10, italic: true, relativeTo: .caption2))
                                    .foregroundColor(MTheme.textMuted)
                            }
                        }
                        Spacer()
                        if item.isSelected {
                            Image(systemName: "checkmark")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(MTheme.accent)
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(item.isSelected ? MTheme.selectedFill : Color.clear)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(item.subtitle.map { "\(item.label), \($0)" } ?? item.label)
                .accessibilityAddTraits(item.isSelected ? [.isSelected] : [])

                if item.id != items.last?.id {
                    Divider()
                        .background(MTheme.border.opacity(0.4))
                        .padding(.horizontal, 10)
                }
            }
        }
        .frame(width: 214)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(MTheme.paper)
                .shadow(color: Color.black.opacity(0.18), radius: 10, x: 0, y: 4)
                .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(MTheme.border, lineWidth: 1))
        )
    }
}

struct ToolbarButton: View {
    let icon: String
    let label: String
    let detail: String?
    var hint: String? = nil
    let hasSubmenu: Bool
    let isSelected: Bool
    var isDisabled: Bool = false
    var namespace: Namespace.ID? = nil
    let action: () -> Void
    let onLongPress: () -> Void

    @State private var suppressNextTap = false

    var body: some View {
        Button {
            guard !isDisabled else { return }
            if suppressNextTap {
                suppressNextTap = false
                return
            }
            SoundFX.playTap()
            action()
        } label: {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .medium))
                .foregroundColor(isDisabled ? MTheme.ink.opacity(0.24) : isSelected ? MTheme.accent : MTheme.ink)
                .frame(maxWidth: .infinity, minHeight: 40)
                .background {
                    if isSelected {
                        let box = RoundedRectangle(cornerRadius: MTheme.radiusControl)
                            .fill(MTheme.selectedFill)
                            .overlay(RoundedRectangle(cornerRadius: MTheme.radiusControl).strokeBorder(MTheme.border, lineWidth: 1))
                        if let ns = namespace {
                            box.matchedGeometryEffect(id: "activeTool", in: ns)
                        } else {
                            box
                        }
                    }
                }
                .frame(minWidth: 32, maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.40).onEnded { _ in
                guard !isDisabled, hasSubmenu else { return }
                suppressNextTap = true
                Haptics.impact(.light)
                onLongPress()
                // Reset flag if user drags off the button and Button's action never fires.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                    suppressNextTap = false
                }
            }
        )
        .disabled(isDisabled)
        .accessibilityLabel(label)
        .accessibilityValue(detail ?? "")
        .accessibilityHint(hint ?? (hasSubmenu ? "Double tap to select, tap again or press and hold for options" : ""))
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        .accessibilityShowsLargeContentViewer {
            Label(label, systemImage: icon)
        }
    }
}
