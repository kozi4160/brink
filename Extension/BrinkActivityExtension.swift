import Foundation
import DeviceActivity
import FamilyControls

/// DeviceActivity-расширение: «страховка» на случай, если приложение
/// выгрузили из памяти во время сессии.
///
/// События приходят каждый Maintenance-интервал «утреннего окна»
/// (см. ActivityScheduler). На каждом событии сверяем сохранённое
/// состояние с текущим временем и приводим щиты в корректный вид:
///   • now ∈ [freeUntil, blockUntil)  → наложить щиты выбранного блока;
///   • now ≥ blockUntil               → снять щиты и очистить сессию;
///   • сессии нет                     → гарантированно снять щиты.
final class BrinkActivityExtension: DeviceActivityMonitor {

    override func eventDidCommit(activityName: DeviceActivityName,
                                 with data: DeviceActivityResults<DeviceActivityData>) {
        Self.enforce()
    }

    override func eventDidStart(activityName: DeviceActivityName,
                                with data: DeviceActivityResults<DeviceActivityData>) {
        Self.enforce()
    }

    static func enforce() {
        let d = UserDefaults(suiteName: AppGroup.id) ?? .standard
        let now = Date()

        guard let idString = d.string(forKey: SessionKeys.blockId),
              let blockId = UUID(uuidString: idString),
              let freeTs = d.object(forKey: SessionKeys.freeUntil) as? Double,
              let blockTs = d.object(forKey: SessionKeys.blockUntil) as? Double else {
            // Активной сессии нет — убираем возможные остатки щитов.
            ShieldEnforcer.remove()
            return
        }

        let freeUntil = Date(timeIntervalSince1970: freeTs)
        let blockUntil = Date(timeIntervalSince1970: blockTs)

        if now >= blockUntil {
            // Блокировка завершилась, пока приложение спало.
            ShieldEnforcer.remove()
            let minutes = d.integer(forKey: SessionKeys.blockMinutes)
            StatsStore.shared.registerBlockedMinutes(minutes)
            [SessionKeys.blockId, SessionKeys.freeUntil,
             SessionKeys.blockUntil, SessionKeys.blockMinutes].forEach {
                d.removeObject(forKey: $0)
            }
            return
        }

        guard now >= freeUntil else { return } // ещё свободное время — щиты не нужны

        // Идём фаза блокировки: восстанавливаем щиты, если их нет
        // (например, приложение было убито сразу после запуска сессии).
        guard let data = d.data(forKey: SessionKeys.blocks),
              let blocks = try? JSONDecoder().decode([Block].self, from: data),
              let block = blocks.first(where: { $0.id == blockId }) else {
            return
        }
        ShieldEnforcer.apply(block.selection)
    }
}