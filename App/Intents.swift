import AppIntents
import Foundation

/// Действие «Запустить Brink» для приложения «Команды».
/// Используется в автоматизации «Когда сработает будильник → Отключен»
/// (см. скриншоты задания): будильник остановлен → сценарий стартовал.
struct StartBrinkIntent: AppIntent {
    static var title: LocalizedStringResource = "Запустить Brink"
    static var description = IntentDescription(
        "Запускает сценарий: свободное использование, затем блокировка выбранных приложений. Добавь это действие в автоматизацию «Команды» по остановке будильника."
    )
    static var openAppWhenRun: Bool = true

    @Parameter(title: "Блок", description: "Имя блока. Если пусто — запустится первый блок.")
    var blockName: String?

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let store = BlockStore.shared
        store.load()

        let block: Block
        if let name = blockName?.trimmingCharacters(in: .whitespaces), !name.isEmpty,
           let found = store.blocks.first(where: {
               $0.name.compare(name, options: .caseInsensitive) == .orderedSame
           }) {
            block = found
        } else if let first = store.blocks.first {
            block = first
        } else {
            block = Block(name: "Утро")
            store.upsert(block)
        }

        SessionManager.shared.start(block)

        return .result(dialog: "Brink запущен: \(block.name), \(block.freeMinutes) мин свободы, затем \(block.blockMinutes) мин блокировки.")
    }
}

/// Действие «Остановить Brink» — снимает блокировку досрочно.
/// Доступно из «Команд» вручную (не является интерфейсом приложения,
/// поэтому работает и при выключенном «экстренном отключении»).
struct StopBrinkIntent: AppIntent {
    static var title: LocalizedStringResource = "Остановить Brink"
    static var description = IntentDescription("Снимает активную блокировку Brink досрочно.")
    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult & ProvidesDialog {
        SessionManager.shared.cancel()
        return .result(dialog: "Блокировка Brink снята.")
    }
}

/// Показ действий в списке команд и в поиске Shortcuts.
struct BrinkShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        [
            AppShortcut(
                intent: StartBrinkIntent(),
                phrases: [
                    "Запустить \(.applicationName)",
                    "\(.applicationName) старт",
                    "начать блокировку \(.applicationName)"
                ],
                shortTitle: "Запустить Brink",
                systemImageName: "play.circle.fill"
            ),
            AppShortcut(
                intent: StopBrinkIntent(),
                phrases: [
                    "Остановить \(.applicationName)",
                    "\(.applicationName) стоп",
                    "снять блокировку \(.applicationName)"
                ],
                shortTitle: "Остановить Brink",
                systemImageName: "stop.circle.fill"
            )
        ]
    }
}