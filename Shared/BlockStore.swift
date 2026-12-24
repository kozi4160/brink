import Foundation
import Combine
import FamilyControls

/// Хранилище блоков. persistится в App Group UserDefaults,
/// чтобы DeviceActivity-расширение видело тот же список.
final class BlockStore: ObservableObject {
    static let shared = BlockStore()

    @Published private(set) var blocks: [Block] = []

    private var defaults: UserDefaults { UserDefaults(suiteName: AppGroup.id) ?? .standard }

    init() {
        load()
    }

    func load() {
        if let data = defaults.data(forKey: SessionKeys.blocks),
           let decoded = try? JSONDecoder().decode([Block].self, from: data) {
            blocks = decoded
        } else {
            // Первый запуск — создаём демонстрационный блок,
            // чтобы пользователь не стартовал с пустого экрана.
            blocks = [Block(name: "Утро")]
            save()
        }
    }

    func save() {
        if let data = try? JSONEncoder().encode(blocks) {
            defaults.set(data, forKey: SessionKeys.blocks)
        }
    }

    func block(id: UUID) -> Block? {
        blocks.first { $0.id == id }
    }

    func upsert(_ block: Block) {
        if let idx = blocks.firstIndex(where: { $0.id == block.id }) {
            blocks[idx] = block
        } else {
            blocks.append(block)
        }
        save()
    }

    func remove(id: UUID) {
        blocks.removeAll { $0.id == id }
        save()
    }

    func duplicate(_ block: Block) {
        var copy = block
        copy.id = UUID()
        copy.name = block.name + " (копия)"
        blocks.append(copy)
        save()
    }
}