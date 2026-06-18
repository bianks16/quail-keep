//
//  QKComponents.swift
//  QuailKeep
//
//  Reusable themed component library — cards, buttons, chips, rings, speckle texture.
//

import SwiftUI

// MARK: - Card container

struct QKCard<Content: View>: View {
    var padding: CGFloat = 16
    let content: Content
    init(padding: CGFloat = 16, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.content = content()
    }
    var body: some View {
        content
            .padding(padding)
            .background(QK.card)
            .cornerRadius(18)
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(QK.border, lineWidth: 1))
            .shadow(color: QK.shadow, radius: 10, x: 0, y: 6)
    }
}

// MARK: - Button styles

struct QKPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .opacity(configuration.isPressed ? 0.9 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

enum QKButtonKind { case primary, secondary, olive, danger }

struct QKButton: View {
    let title: String
    var icon: String? = nil
    var kind: QKButtonKind = .primary
    var fullWidth: Bool = true
    let action: () -> Void

    private var fill: Color {
        switch kind {
        case .primary: return QK.primary
        case .secondary: return QK.bgSecondary
        case .olive: return QK.olive
        case .danger: return QK.danger
        }
    }
    private var fg: Color {
        switch kind {
        case .primary: return QK.onPrimary
        case .secondary: return QK.onSecondary
        case .olive: return QK.onOlive
        case .danger: return .white
        }
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon = icon { Image(systemName: icon) }
                Text(title).fontWeight(.semibold)
            }
            .font(.system(size: 16, weight: .semibold))
            .foregroundColor(fg)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .padding(.vertical, 14)
            .padding(.horizontal, 18)
            .background(fill)
            .cornerRadius(14)
        }
        .buttonStyle(QKPressStyle())
    }
}

// MARK: - Chip (selectable)

struct QKChip: View {
    let title: String
    var icon: String? = nil
    let selected: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let icon = icon { Image(systemName: icon).font(.system(size: 13, weight: .semibold)) }
                Text(title).font(.system(size: 14, weight: .semibold))
            }
            .foregroundColor(selected ? QK.onPrimary : QK.textSecond)
            .padding(.vertical, 9)
            .padding(.horizontal, 14)
            .background(selected ? QK.primary : QK.bgSecondary)
            .cornerRadius(20)
            .overlay(RoundedRectangle(cornerRadius: 20)
                .stroke(selected ? QK.primaryActive : QK.border, lineWidth: 1))
        }
        .buttonStyle(QKPressStyle())
    }
}

// MARK: - Section header

struct QKSectionHeader: View {
    let title: String
    var subtitle: String? = nil
    var icon: String? = nil
    var body: some View {
        HStack(spacing: 8) {
            if let icon = icon {
                Image(systemName: icon).foregroundColor(QK.primary)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(QK.textMain)
                if let subtitle = subtitle {
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundColor(QK.textSecond)
                }
            }
            Spacer()
        }
    }
}

// MARK: - Stat badge

struct QKStat: View {
    let value: String
    let label: String
    var color: Color = QK.primary
    var icon: String? = nil
    var body: some View {
        VStack(spacing: 4) {
            if let icon = icon {
                Image(systemName: icon).font(.system(size: 16, weight: .semibold)).foregroundColor(color)
            }
            Text(value)
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(QK.textMain)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(QK.textSecond)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(QK.bgSecondary)
        .cornerRadius(14)
    }
}

// MARK: - Progress ring (speckled lay-rate / cycle dial)

struct QKRing: View {
    var progress: Double            // 0...1
    var size: CGFloat = 120
    var lineWidth: CGFloat = 14
    var tint: Color = QK.primary
    var centerTop: String = ""
    var centerBottom: String = ""

    var body: some View {
        ZStack {
            Circle()
                .stroke(QK.bgDepth, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: CGFloat(min(max(progress, 0), 1)))
                .stroke(
                    AngularGradient(gradient: Gradient(colors: [tint.opacity(0.7), tint, QK.primaryGlow]),
                                    center: .center),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 2) {
                Text(centerTop)
                    .font(.system(size: size * 0.24, weight: .bold))
                    .foregroundColor(QK.textMain)
                if !centerBottom.isEmpty {
                    Text(centerBottom)
                        .font(.system(size: size * 0.1, weight: .medium))
                        .foregroundColor(QK.textSecond)
                }
            }
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Status pill

struct QKStatusPill: View {
    let text: String
    let color: Color
    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .bold))
            .foregroundColor(color)
            .padding(.vertical, 5)
            .padding(.horizontal, 10)
            .background(color.opacity(0.16))
            .cornerRadius(10)
    }
}

// MARK: - Speckled "quail egg" decorative background

/// A deterministic field of small speckle dots, evoking a quail egg shell.
/// Uses a fixed seed grid (no Date/random at render) so it is stable across redraws.
struct QKSpeckle: View {
    var count: Int = 60
    var color: Color = QK.quailBrown
    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(0..<count, id: \.self) { i in
                    let p = Self.point(i, in: geo.size)
                    Circle()
                        .fill(color.opacity(Self.opacity(i)))
                        .frame(width: Self.diameter(i), height: Self.diameter(i))
                        .position(x: p.x, y: p.y)
                }
            }
        }
        .allowsHitTesting(false)
    }
    // Pseudo-random but deterministic placement based on index.
    static func point(_ i: Int, in size: CGSize) -> CGPoint {
        let fx = (sin(Double(i) * 12.9898) * 43758.5453).truncatingRemainder(dividingBy: 1)
        let fy = (sin(Double(i) * 78.233) * 12543.123).truncatingRemainder(dividingBy: 1)
        return CGPoint(x: abs(fx) * size.width, y: abs(fy) * size.height)
    }
    static func diameter(_ i: Int) -> CGFloat { CGFloat(2 + (i % 4)) }
    static func opacity(_ i: Int) -> Double { 0.10 + Double(i % 5) * 0.04 }
}

// MARK: - Empty state

struct QKEmptyState: View {
    let icon: String
    let title: String
    let message: String
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 40, weight: .light))
                .foregroundColor(QK.primary.opacity(0.7))
            Text(title)
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(QK.textMain)
            Text(message)
                .font(.system(size: 13))
                .foregroundColor(QK.textSecond)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(28)
    }
}

// MARK: - Labeled text field row

struct QKField: View {
    let label: String
    var placeholder: String = ""
    @Binding var text: String
    var keyboard: UIKeyboardType = .default
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(QK.textSecond)
            TextField(placeholder, text: $text)
                .keyboardType(keyboard)
                .font(.system(size: 16))
                .foregroundColor(QK.textMain)
                .padding(12)
                .background(QK.bgSecondary)
                .cornerRadius(12)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(QK.border, lineWidth: 1))
        }
    }
}

// MARK: - Scale-in on appear modifier

struct QKAppear: ViewModifier {
    @State private var shown = false
    var delay: Double = 0
    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown ? 0 : 14)
            .onAppear {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.8).delay(delay)) {
                    shown = true
                }
            }
    }
}
extension View {
    func qkAppear(delay: Double = 0) -> some View { modifier(QKAppear(delay: delay)) }
}
