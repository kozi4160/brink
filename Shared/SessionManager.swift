import Foundation
import Combine

/// Фаза активной сессии.
enum SessionPhase: String {
    case free      // идёт свободное использование
    case blocked   // идёт блокировка
}

/// Состояние активной сессии «свободное время → блокировка».
///
/// Состояние пишется в App Group UserDefaults, поэтому его могут читать
/// и приложение, и DeviceActivity-расширение (страховка на случай,
/// если приложение выгрузили из памяти во время блокировки).
final class SessionManager: ObservableObject {
    static let shared = SessionManager()

    @Published private(set) var blockId: UUID?
    @Published private(set) var freeUntil: Date?
    @Published private(set) var blockUntil: Date?
    @Published private(set) var blockMinutes: Int = 0

    private let d: UserDefaults
    private var timers: [Timer] = []

    private init() {
        d = UserDefaults(suiteName: AppGroup.id) ?? .standard
    }

    // MARK: - Состояние

    var phase: SessionPhase? {
        guard let f = freeUntil, let b = blockUntil else { return nil }
        let now = Date()
        if now < f { return .free }
        if now < b { return .blocked }
        return nil
    }

    var isActive: Bool { phase != nil }

    // MARK: - Запуск / завершение

    /// Запустить сценарий для блока. Предыдущая сессия заменяется.
    func start(_ block: Block) {
        ShieldEnforcer.remove() // гарантируем чистое состояние

        let now = Date()
        let f = now.addingTimeInterval(block.freeTotal)
        let b = f.addingTimeInterval(block.blockTotal)

        blockId = block.id
        freeUntil = f
        blockUntil = b
        blockMinutes = block.blockMinutes
        persist()

        armTimers(for: block)
        ActivityScheduler.ensureMonitoring()
    }

    /// Блокировка закончилась штатно — снять щиты, записать статистику.
    func finish() {
        ShieldEnforcer.remove()
        StatsStore.shared.registerBlockedMinutes(blockMinutes)
        clear()
    }

    /// Досрочная отмена (кнопка в приложении или Shortcut «Остановить Brink»).
    /// Вызывается только если это разрешено настройками блока / пользователем.
    func cancel() {
        ShieldEnforcer.remove()
        clear()
    }

    /// Восстановление состояния при холодном старте / возврате в приложение.
    /// Если срок уже вышел — щиты снимаются и пишется статистика.
    func refresh() {
        guard let idString = d.string(forKey: SessionKeys.blockId),
              let id = UUID(uuidString: idString),
              let f = d.object(forKey: SessionKeys.freeUntil) as? Double,
              let b = d.object(forKey: SessionKeys.blockUntil) as? Double else {
            return
        }
        blockId = id
        freeUntil = Date(timeIntervalSince1970: f)
        blockUntil = Date(timeIntervalSince1970: b)
        blockMinutes = d.integer(forKey: SessionKeys.blockMinutes)

        let now = Date()
        if now >= blockUntil {
            // Сессия завершилась, пока приложения не было активно.
            ShieldEnforcer.remove()
            StatsStore.shared.registerBlockedMinutes(blockMinutes)
            clear()
        } else if now >= freeUntil {
            // Свободное время закончилось, блокировка ещё идёт —
            // наложение щитов гарантировано и приложением, и расширением.
            if let block = BlockStore.shared.block(id: id) {
                ShieldEnforcer.apply(block.selection)
                armTimers(for: block)
            }
        } else if let block = BlockStore.shared.block(id: id) {
            armTimers(for: block)
        }
    }

    // MARK: - Таймеры

    private func armTimers(for block: Block) {
        timers.forEach { $0.invalidate() }
        timers.removeAll()

        if let f = freeUntil {
            let t = Timer(fire: f, interval: 0, repeats: false) { [weak self] _ in
                guard let self else { return }
                // Свободное время закончилось — включаем системную блокировку.
                ShieldEnforcer.apply(block.selection)
                self.objectWillChange.send()
            }
            RunLoop.main.add(t, forMode: .common)
            timers.append(t)
        }

        if let b = blockUntil {
            let t = Timer(fire: b, interval: 0, repeats: false) { [weak self] _ in
                self?.finish()
            }
            RunLoop.main.add(t, forMode: .common)
            timers.append(t)
        }
    }

    // MARK: - Persist

    private func persist() {
        if let blockId { d.set(blockId.uuidString, forKey: SessionKeys.blockId) }
        if let freeUntil { d.set(freeUntil.timeIntervalSince1970, forKey: SessionKeys.freeUntil) }
        if let blockUntil { d.set(blockUntil.timeIntervalSince1970, forKey: SessionKeys.blockUntil) }
        d.set(blockMinutes, forKey: SessionKeys.blockMinutes)
    }

    private func clear() {
        timers.forEach { $0.invalidate() }
        timers.removeAll()
        blockId = nil
        freeUntil = nil
        blockUntil = nil
        blockMinutes = 0
        [SessionKeys.blockId, SessionKeys.freeUntil,
         SessionKeys.blockUntil, SessionKeys.blockMinutes].forEach {
            d.removeObject(forKey: $0)
        }
    }
}