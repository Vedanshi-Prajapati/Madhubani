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
    let tab: DrawTab
    let isSelected: Bool
    let action: () -> Void
    @State private var pressed = false

    var body: some View {
        Button {
            action()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: tab.icon)
                    .font(.system(size: 13, weight: isSelected ? .semibold : .regular))
                Text(tab.label)
                    .font(MTheme.fraunces(size: 14, weight: .semibold))
            }
            .foregroundColor(isSelected ? MTheme.accent : Color(hex: "#665C4B"))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 9)
            .background(
                Capsule()
                    .fill(isSelected ? MTheme.selectedFill : Color.clear)
                    .animation(.spring(response: 0.28, dampingFraction: 0.75), value: isSelected)
            )
            .scaleEffect(pressed ? 0.93 : 1.0)
            .animation(.spring(response: 0.2, dampingFraction: 0.65), value: pressed)
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in pressed = true }
                .onEnded { _ in pressed = false }
        )
    }
}

struct PressableButton<Label: View>: View {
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
        .scaleEffect(isPressed ? 0.94 : 1.0)
        .animation(.spring(response: 0.2, dampingFraction: 0.65), value: isPressed)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in isPressed = true }
                .onEnded { _ in isPressed = false }
        )
    }
}
typealias BrushStrokeStyle = BrushStroke

struct ZoomHUD: View {
    @ObservedObject var transform: CanvasTransform
    @Binding var zoomScale: CGFloat

    var body: some View {
        HStack(spacing: 12) {
            Button {
                let next = max(transform.scale - 0.25, 0.75)
                withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) { transform.setScale(next) }
                zoomScale = transform.scale
            } label: {
                Image(systemName: "minus")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(MTheme.ink)
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.plain)

            Text(String(format: "%.1f", transform.scale))
                .font(MTheme.fraunces(size: 20))
                .foregroundColor(Color(hex: "#1A1009"))
                .frame(minWidth: 36)
                .onTapGesture {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) { transform.resetToIdentity() }
                    zoomScale = 1.0
                }

            Button {
                let next = min(transform.scale + 0.25, 5.0)
                withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) { transform.setScale(next) }
                zoomScale = transform.scale
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(MTheme.ink)
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.plain)

            Slider(value: Binding(
                get: { transform.scale },
                set: { newVal in
                    transform.setScale(newVal)
                    zoomScale = newVal
                }
            ), in: 0.75...3.0)
            .tint(MTheme.accent)
            .frame(width: 140)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
        .background(
            Capsule()
                .fill(Color(hex: "#FFF7E7"))
                .overlay(Capsule().strokeBorder(Color(hex: "#E4D4BA"), lineWidth: 1))
                .shadow(color: MTheme.ink.opacity(0.06), radius: 4, x: 0, y: 2)
        )
    }
}
