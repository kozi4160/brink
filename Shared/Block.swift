import Foundation
import FamilyControls

/// Блок-сценарий: свободное использование → блокировка выбранных приложений.
struct Block: Identifiable, Codable {
    var id: UUID = UUID()
    var name: String
    /// Акцентный цвет карточки в hex ("#FF9F43")
    var colorHex: String = "#FF9F43"
    /// Минут свободного использования после запуска (0 = блокировать сразу)
    var freeMinutes: Int = 15
    /// Минут блокировки после свободного времени
    var blockMinutes: Int = 10
    /// Разрешить ли экстренное отключение блокировки из приложения
    var allowEmergency: Bool = true
    /// Выбор приложений/категорий/доменов через FamilyActivityPicker.
    /// FamilyActivitySelection conforms to Codable — сохраняется целиком.
    var selection: FamilyActivitySelection = FamilyActivitySelection()

    init(name: String) {
        self.name = name
    }

    var freeTotal: TimeInterval { TimeInterval(freeMinutes) * 60 }
    var blockTotal: TimeInterval { TimeInterval(blockMinutes) * 60 }

    var selectionSummary: String {
        var parts: [String] = []
        let apps = selection.applicationTokens.count
        let cats = selection.activityCategories.count
        let domains = selection.webDomains.count
        if apps > 0 { parts.append(plural(apps, "прил.", "прил.", "прил.")) }
        if cats > 0 { parts.append(plural(cats, "катег.", "катег.", "катег.")) }
        if domains > 0 { parts.append(plural(domains, "домен", "домена", "доменов")) }
        return parts.isEmpty ? "приложения не выбраны" : parts.joined(separator: " · ")
    }

    private func plural(_ n: Int, _ one: String, _ few: String, _ many: String) -> String {
        let mod10 = n % 10
        let mod100 = n % 100
        let word: String
        switch mod10 {
        case 1 where mod100 != 11: word = one
        case 2...4 where mod100 != 12...14: word = few
        default: word = many
        }
        return "\(n) \(word)"
    }
}