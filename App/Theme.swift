import SwiftUI

/// Тёмная «рассветная» тема приложения.
enum Theme {
    static let bgTop = Color(red: 0.10, green: 0.10, blue: 0.22)
    static let bgBottom = Color(red: 0.03, green: 0.03, blue: 0.08)
    static let accent = Color(red: 1.00, green: 0.62, blue: 0.25) // рассветный оранжевый
    static let free = Color(red: 0.35, green: 0.85, blue: 0.60)
    static let blocked = Color(red: 1.00, green: 0.38, blue: 0.38)
    static let card = Color.white.opacity(0.07)

    /// Палитра акцентных цветов для блоков.
    static let palette: [String] = [
        "#FF9F43", "#FF6B6B", "#4ECDC4", "#54A0FF", "#C56CF0", "#FECA57"
    ]

    static func color(fromHex hex: String) -> Color {
        var s = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("#") { s.removeFirst() }
        guard s.count == 6, let value = UInt64(s, radix: 16) else { return accent }
        return Color(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }
}

/// Фон: мягкий рассветный градиент.
struct BackgroundGradient: View {
    var body: some View {
        LinearGradient(
            colors: [Theme.bgTop, Theme.bgBottom],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }
}

/// Стиль карточки: полупрозрачная «стеклянная» подложка.
struct CardBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Theme.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
            )
    }
}

extension View {
    func cardStyle() -> some View { modifier(CardBackground()) }
}

/// Круговой индикатор-кольцо с содержимым в центре.
struct Ring<Content: View>: View {
    let progress: Double // 0...1
    let color: Color
    @ViewBuilder var content: Content

    var body: some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.15), lineWidth: 16)
            Circle()
                .trim(from: 0, to: max(0, min(1, progress)))
                .stroke(color, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.5), value: progress)
            content
        }
        .frame(width: 260, height: 260)
    }
}