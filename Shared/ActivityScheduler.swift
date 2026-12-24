import Foundation
import DeviceActivity

/// Планировщик «утреннего окна» безопасности.
///
/// DeviceActivitySchedule может повторяться только ежедневно в фиксированном
/// интервале, поэтому мы мониторим окно (по умолчанию 05:00–13:00,
/// настраивается в приложении) с шагом 1 минута. Расширение на каждом
/// шаге сверяется с сохранённым состоянием сессии и:
///   • включает щиты, если блокировка уже началась, а приложение мертво;
///   • снимает щиты, если блокировка закончилась.
/// Точный запуск по будильнику даёт Shortcut → App Intent (приложение
/// живо и ставит свои таймеры), а это окно — страховка.
enum ActivityScheduler {
    static let activityName = DeviceActivityName("brink.daily")

    private static var d: UserDefaults { UserDefaults(suiteName: AppGroup.id) ?? .standard }

    static var windowStartHour: Int {
        get { d.object(forKey: "window.startHour") as? Int ?? 5 }
        set {
            d.set(newValue, forKey: "window.startHour")
            ensureMonitoring()
        }
    }

    static var windowEndHour: Int {
        get { d.object(forKey: "window.endHour") as? Int ?? 13 }
        set {
            d.set(newValue, forKey: "window.endHour")
            ensureMonitoring()
        }
    }

    static func ensureMonitoring() {
        let sh = windowStartHour
        let eh = windowEndHour
        guard eh > sh, sh >= 0, eh <= 24 else { return }
        let minutes = (eh - sh) * 60
        let schedule = DeviceActivitySchedule(
            startDatetime: DateComponents(hour: sh, minute: 0),
            endDatetime: DateComponents(hour: eh, minute: 0),
            intervalCount: minutes // шаг 1 минута
        )
        do {
            try DeviceActivityCenter().startMonitoring(schedule, activityName)
        } catch {
            print("Brink: не удалось запустить мониторинг DeviceActivity: \(error)")
        }
    }
}