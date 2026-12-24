import Foundation

/// Общие константы приложения.
///
/// ВАЖНО: идентификатор App Group и bundle ID нужно заменить на свои
/// в трёх местах (см. README.md, шаг 2):
///   1. здесь — `AppGroup.id`
///   2. `project.yml` — `bundleIdPrefix` и entitlements обоих таргетов
///   3. подписать оба таргета своим Team в Xcode
enum AppGroup {
    /// Замените на собственный App Group, например group.<ваш-префикс>.brink
    static let id = "group.brink.shared"
}

/// Ключи состояния активной сессии в UserDefaults App Group.
/// Их читают и приложение, и DeviceActivity-расширение.
enum SessionKeys {
    static let blockId = "session.blockId"
    static let freeUntil = "session.freeUntil"
    static let blockUntil = "session.blockUntil"
    static let blockMinutes = "session.blockMinutes"
    static let blocks = "blocks.v1"
}