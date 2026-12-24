import SwiftUI
import FamilyControls

@main
struct BrinkApp: App {
    init() {
        // Холодный старт: восстанавливаем таймеры/щиты и мониторинг окна.
        SessionManager.shared.refresh()
        ActivityScheduler.ensureMonitoring()
        _ = StatsStore.shared
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(BlockStore.shared)
                .environmentObject(SessionManager.shared)
                .environmentObject(StatsStore.shared)
                .preferredColorScheme(.dark)
                .onOpenURL { url in
                    URLHandler.handle(url)
                }
        }
    }
}

/// Поддержка URL-схемы brink:// (альтернатива App Intents для «Команд»):
///   brink://start?block=<имя>  — запустить блок (без имени — первый)
///   brink://stop               — снять блокировку
enum URLHandler {
    static func handle(_ url: URL) {
        guard url.scheme == "brink" else { return }
        let comps = URLComponents(url: url, resolvingAgainstBaseURL: false)
        switch comps?.host {
        case "start":
            let name = comps?.queryItems?.first(where: { $0.name == "block" })?.value
            let store = BlockStore.shared
            let block = name.flatMap { n in
                store.blocks.first { $0.name.compare(n, options: .caseInsensitive) == .orderedSame }
            } ?? store.blocks.first
            if let block {
                SessionManager.shared.start(block)
            }
        case "stop":
            SessionManager.shared.cancel()
        default:
            break
        }
    }
}