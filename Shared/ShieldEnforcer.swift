import Foundation
import FamilyControls
import ManagedSettings

/// Налоение/снятие системных щитов через ManagedSettings (Screen Time).
/// Это настоящая системная блокировка, а не имитация таймером:
/// щиты продолжают действовать, даже если приложение убито из памяти.
///
/// Используем именованный стор "BrinkBlock", чтобы не мешать
/// лимитам "Экранного времени", настроенным самим пользователем.
enum ShieldEnforcer {
    private static var store: ManagedSettingsStore {
        ManagedSettingsStore(named: .init("BrinkBlock"))
    }

    /// Заблокировать всё, что выбрано в FamilyActivityPicker:
    /// отдельные приложения, целые категории и веб-домены — одновременно.
    static func apply(_ selection: FamilyActivitySelection) {
        let s = store
        s.application.shieldedApplications = selection.applicationTokens
        s.category.shieldedCategories = selection.activityCategories
        s.webDomain.shieldedWebDomains = selection.webDomains
    }

    static func remove() {
        store.clearAllSettings()
    }
}