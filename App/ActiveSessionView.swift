import SwiftUI
import UIKit

/// Экран активной сессии: большое кольцо-таймер, фаза,
/// и (если разрешено) кнопка экстренного отключения.
struct ActiveSessionView: View {
    let block: Block

    @EnvironmentObject private var session: SessionManager
    @Environment(\.dismiss) private var dismiss

    @State private var now = Date()
    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        let phase = session.phase ?? .free
        let freeUntil = session.freeUntil ?? now
        let blockUntil = session.blockUntil ?? now
        let color = phase == .free ? Theme.free : Theme.blocked

        // Прогресс кольца: доля ОСТАВШЕГОСЯ времени.
        let progress: Double = {
            switch phase {
            case .free:
                let total = max(block.freeTotal, 1)
                return (freeUntil.timeIntervalSinceNow) / total
            case .blocked:
                let total = max(block.blockTotal, 1)
                return (blockUntil.timeIntervalSinceNow) / total
            }
        }()

        ZStack {
            (phase == .free
             ? LinearGradient(colors: [Color(red: 0.05, green: 0.25, blue: 0.20), Theme.bgBottom],
                              startPoint: .top, endPoint: .bottom)
             : LinearGradient(colors: [Color(red: 0.30, green: 0.08, blue: 0.08), Theme.bgBottom],
                              startPoint: .top, endPoint: .bottom)
            ).ignoresSafeArea()

            VStack(spacing: 26) {
                Spacer()

                Text(block.name)
                    .font(.title2.weight(.bold))
                Text(phase == .free
                     ? "Свободное время — потом блокировка"
                     : "Заблокировано. Встань и начни день!")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                Ring(progress: max(0, min(1, progress)), color: color) {
                    VStack(spacing: 6) {
                        Text(timeString(phase == .free
                                        ? freeUntil.timeIntervalSince(now)
                                        : blockUntil.timeIntervalSince(now)))
                            .font(.system(size: 56, weight: .bold, design: .rounded))
                            .monospacedDigit()
                        Text(phase == .free ? "до блокировки" : "до разблокировки")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                if phase == .blocked {
                    if block.allowEmergency {
                        HoldToUnlockButton {
                            UINotificationFeedbackGenerator().notificationOccurred(.warning)
                            session.cancel()
                        }
                    } else {
                        Label("Экстренное отключение выключено для этого блока",
                              systemImage: "lock.shield.fill")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                    }
                } else {
                    Button("Остановить сценарий") {
                        session.cancel()
                    }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                }
            }
            .padding(.bottom, 40)

            VStack {
                HStack {
                    Spacer()
                    Button {
                        dismiss() // просто закрыть экран; сессия продолжается
                    } label: {
                        Image(systemName: "xmark")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.7))
                            .frame(width: 34, height: 34)
                            .background(Circle().fill(Color.white.opacity(0.1)))
                    }
                }
                .padding(20)
                Spacer()
            }
        }
        .preferredColorScheme(.dark)
        .onReceive(ticker) { date in
            now = date
        }
    }

    private func timeString(_ interval: TimeInterval) -> String {
        let total = max(0, Int(interval))
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        if h > 0 {
            return String(format: "%d:%02d:%02d", h, m, s)
        }
        return String(format: "%02d:%02d", m, s)
    }
}

// MARK: - Кнопка «удерживать, чтобы разблокировать»

/// Удерживание 2 секунды с заполняющимся индикатором —
/// защита от случайного нажатия посреди ночи/утра.
struct HoldToUnlockButton: View {
    let action: () -> Void

    @State private var holding = false
    @State private var progress: Double = 0

    private let tick = Timer.publish(every: 0.05, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            Capsule()
                .fill(Color.white.opacity(0.12))

            GeometryReader { geo in
                Capsule()
                    .fill(Theme.blocked.opacity(0.85))
                    .frame(width: geo.size.width * progress)
            }
            .clipShape(Capsule())

            Text(progress >= 1 ? "Разблокируем…" : "Удерживай, чтобы разблокировать")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
        }
        .frame(width: 300, height: 56)
        .contentShape(Capsule())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if !holding {
                        holding = true
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    }
                }
                .onEnded { _ in
                    holding = false
                    if progress >= 1 {
                        action()
                    }
                    withAnimation(.easeOut(duration: 0.3)) {
                        progress = 0
                    }
                }
        )
        .onReceive(tick) { _ in
            if holding {
                // 2 секунды удержания: +0.05 сек / 2 сек за тик
                progress = min(1, progress + 0.025)
            }
        }
        .animation(.linear(duration: 0.05), value: progress)
    }
}