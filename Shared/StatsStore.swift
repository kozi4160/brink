import Foundation
import Combine

/// Простая локальная статистика: минуты блокировок по дням и «страйк»
/// (сколько дней подряд пользователь вставал с кровати без досрочной
/// отмены — считаем по завершённым сессиям).
final class StatsStore: ObservableObject {
    static let shared = StatsStore()

    @Published private(set) var todayMinutes: Int = 0
    @Published private(set) var streak: Int = 0

    private let d: UserDefaults

    private init() {
        d = UserDefaults(suiteName: AppGroup.id) ?? .standard
        recompute()
    }

    func registerBlockedMinutes(_ minutes: Int) {
        guard minutes > 0 else { return }
        var h = history
        h[Self.dayKey(Date()), default: 0] += minutes
        persist(h)
        recompute()
    }

    // MARK: -

    private var history: [String: Int] {
        get {
            guard let data = d.data(forKey: "stats.history"),
                  let decoded = try? JSONDecoder().decode([String: Int].self, from: data) else {
                return [:]
            }
            return decoded
        }
        set { persist(newValue) }
    }

    private func persist(_ h: [String: Int]) {
        if let data = try? JSONEncoder().encode(h) {
            d.set(data, forKey: "stats.history")
        }
    }

    private func recompute() {
        let h = history
        todayMinutes = h[Self.dayKey(Date())] ?? 0

        var s = 0
        var day = Date()
        let cal = Calendar.current
        // Если сегодня ещё не было сессии, страйк считаем от вчера.
        if (h[Self.dayKey(Date())] ?? 0) == 0 {
            day = cal.date(byAdding: .day, value: -1, to: day) ?? day
        }
        while (h[Self.dayKey(day)] ?? 0) > 0 {
            s += 1
            day = cal.date(byAdding: .day, value: -1, to: day) ?? day
        }
        streak = s
    }

    static func dayKey(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f.string(from: date)
    }
}