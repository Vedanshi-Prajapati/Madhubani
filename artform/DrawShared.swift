import SwiftUI
import UIKit

enum Tool: String, CaseIterable {
    case brush
    case eraser
    case bucket
    case pattern
}

enum DrawTab: CaseIterable {
    case draw, assist

    var label: String {
        switch self {
        case .draw: return "Draw"
        case .assist: return "Assist"
        }
    }

    var icon: String {
        switch self {
        case .draw: return "hand.draw"
        case .assist: return "sparkles"
        }
    }
}

struct DrawTabButton: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let tab: DrawTab
    let isSelected: Bool
    let action: () -> Void
    @State private var pressed = false

    var body: some View {
        Button {
            SoundFX.playTap()
            action()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: tab.icon)
                    .font(.system(size: 13, weight: isSelected ? .semibold : .regular))
                Text(tab.label)
                    .font(MTheme.fraunces(size: 14, weight: isSelected ? .semibold : .medium, relativeTo: .subheadline))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .foregroundColor(isSelected ? MTheme.accent : MTheme.textSubtle)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 9)
            .background(
                Capsule()
                    .fill(isSelected ? MTheme.selectedFill : Color.clear)
                    .animation(reduceMotion ? .none : .spring(response: 0.28, dampingFraction: 0.75), value: isSelected)
            )
            .scaleEffect(pressed && !reduceMotion ? 0.94 : 1.0)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab == .draw ? "Draw mode" : "Assist mode, enables smoothing and mirror symmetry")
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in pressed = true }
                .onEnded { _ in pressed = false }
        )
    }
}

struct PressableButton<Label: View>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding var isPressed: Bool
    let action: () -> Void
    @ViewBuilder let label: () -> Label

    var body: some View {
        Button {
            action()
        } label: {
            label()
        }
        .buttonStyle(.plain)
        .scaleEffect(isPressed && !reduceMotion ? 0.94 : 1.0)
        .animation(reduceMotion ? .none : .spring(response: 0.2, dampingFraction: 0.65), value: isPressed)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in isPressed = true }
                .onEnded { _ in isPressed = false }
        )
    }
}

struct SoundToggleButton: View {
    @EnvironmentObject private var app: AppState

    var body: some View {
        Menu {
            Button {
                app.soundEnabled.toggle()
                Haptics.selection()
            } label: {
                Label(
                    app.soundEnabled ? "Mute Sound" : "Unmute Sound",
                    systemImage: app.soundEnabled ? "speaker.slash" : "speaker.wave.2"
                )
            }

            Divider()

            ForEach(BGMTrack.allCases) { track in
                Button {
                    app.bgmTrack = track
                    if !app.soundEnabled {
                        app.soundEnabled = true
                    }
                    Haptics.selection()
                } label: {
                    if app.soundEnabled && app.bgmTrack == track {
                        Label(track.label, systemImage: "checkmark")
                    } else {
                        Label(track.label, systemImage: track.icon)
                    }
                }
            }
        } label: {
            Image(systemName: app.soundEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(app.soundEnabled ? MTheme.textSecondary : MTheme.textMuted)
                .frame(width: 44, height: 44)
                .background(
                    Circle()
                        .fill(MTheme.surfacePill)
                        .overlay(Circle().strokeBorder(MTheme.border.opacity(0.8), lineWidth: 1))
                        .shadow(color: Color.black.opacity(0.05), radius: 3, x: 0, y: 1)
                )
        }
        .accessibilityLabel("Ambient music")
        .accessibilityValue(app.soundEnabled ? app.bgmTrack.label : "Muted")
        .accessibilityHint("Opens sound menu to mute or choose Bansuri, Tanpura, Singing Bowl, or Wind Chimes")
    }
}

typealias BrushStrokeStyle = BrushStroke

struct ZoomHUD: View {
    @ObservedObject var transform: CanvasTransform
    @Binding var zoomScale: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 4) {
            Button {
                Haptics.selection()
                let next = max(transform.scale - 0.25, transform.minScale)
                applyScale(next)
            } label: {
                Image(systemName: "minus")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(MTheme.ink)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Zoom out")

            Button {
                Haptics.impact(.soft)
                transform.resetToIdentity(animated: !reduceMotion)
                zoomScale = 1.0
            } label: {
                Text(String(format: "%.1f×", transform.scale))
                    .font(MTheme.fraunces(size: 15, weight: .semibold, relativeTo: .subheadline))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .monospacedDigit()
                    .foregroundColor(MTheme.ink)
                    .frame(minWidth: 46, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Zoom \(Int((transform.scale * 100).rounded())) percent")
            .accessibilityHint("Double tap to reset zoom to 100 percent")

            Button {
                Haptics.selection()
                let next = min(transform.scale + 0.25, transform.maxScale)
                applyScale(next)
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(MTheme.ink)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Zoom in")

            Slider(
                value: Binding(
                    get: { transform.scale },
                    set: { newVal in
                        transform.setScale(newVal)
                        zoomScale = newVal
                    }
                ),
                in: transform.minScale...transform.maxScale
            )
            .tint(MTheme.accent)
            .frame(minWidth: 90, maxWidth: 140)
            .padding(.trailing, 8)
            .accessibilityLabel("Canvas zoom level")
            .accessibilityValue("\(Int((transform.scale * 100).rounded())) percent")
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(
            Capsule()
                .fill(MTheme.surfacePill)
                .overlay(Capsule().strokeBorder(MTheme.surfaceFrame, lineWidth: 1))
                .shadow(color: Color.black.opacity(0.06), radius: 4, x: 0, y: 2)
        )
    }

    private func applyScale(_ next: CGFloat) {
        if reduceMotion {
            transform.setScale(next)
        } else {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                transform.setScale(next)
            }
        }
        zoomScale = transform.scale
    }
}
