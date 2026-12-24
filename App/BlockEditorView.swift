import SwiftUI
import FamilyControls

/// Редактор блока: название, цвет, свободное время, блокировка,
/// выбор приложений (FamilyActivityPicker), экстренное отключение.
struct BlockEditorView: View {
    @State var block: Block

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: BlockStore

    @State private var showPicker = false
    @State private var deleteConfirmed = false

    private let freePresets = [0, 5, 10, 15, 20, 30]
    private let blockPresets = [5, 10, 15, 30, 45, 60]

    private var isNew: Bool {
        !store.blocks.contains { $0.id == block.id }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                BackgroundGradient()
                ScrollView {
                    VStack(spacing: 20) {
                        nameSection
                        colorSection
                        minutesSection(
                            title: "Свободное использование",
                            symbol: "sun.max.fill",
                            color: Theme.free,
                            value: $block.freeMinutes,
                            presets: freePresets,
                            range: 0...120,
                            caption: "Столько минут после запуска можно пользоваться выбранными приложениями без ограничений."
                        )
                        minutesSection(
                            title: "Блокировка",
                            symbol: "lock.fill",
                            color: Theme.blocked,
                            value: $block.blockMinutes,
                            presets: blockPresets,
                            range: 1...240,
                            caption: "Столько минут приложения будут заблокированы системными щитами."
                        )
                        appsSection
                        emergencySection
                        Spacer(minLength: 20)
                    }
                    .padding(20)
                }
            }
            .navigationTitle(isNew ? "Новый блок" : "Настройки блока")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") {
                        store.upsert(block)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .tint(Theme.accent)
                    .disabled(block.name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                if !isNew {
                    ToolbarItem(placement: .destructiveAction) {
                        Button(role: .destructive) {
                            deleteConfirmed = true
                        } label: {
                            Image(systemName: "trash")
                        }
                    }
                }
            }
            .fullScreenCover(isPresented: $showPicker) {
                NavigationStack {
                    FamilyActivityPicker(selection: $block.selection)
                        .navigationTitle("Что блокировать")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button("Готово") { showPicker = false }
                            }
                        }
                }
            }
            .confirmationDialog(
                "Удалить блок «\(block.name)»?",
                isPresented: $deleteConfirmed,
                titleVisibility: .visible
            ) {
                Button("Удалить", role: .destructive) {
                    store.remove(id: block.id)
                    dismiss()
                }
                Button("Отмена", role: .cancel) {}
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Секции

    private var nameSection: some View {
        section("Название") {
            TextField("Например, «Утро»", text: $block.name)
                .font(.title3.weight(.medium))
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.08)))
        }
    }

    private var colorSection: some View {
        section("Цвет") {
            HStack(spacing: 14) {
                ForEach(Theme.palette, id: \.self) { hex in
                    Circle()
                        .fill(Theme.color(fromHex: hex))
                        .frame(width: 34, height: 34)
                        .overlay {
                            if block.colorHex == hex {
                                Image(systemName: "checkmark")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.black)
                            }
                        }
                        .onTapGesture { block.colorHex = hex }
                }
            }
        }
    }

    private func minutesSection(title: String, symbol: String, color: Color,
                                value: Binding<Int>, presets: [Int],
                                range: ClosedRange<Int>, caption: String) -> some View {
        section(title, symbol: symbol, color: color) {
            HStack(spacing: 8) {
                ForEach(presets, id: \.self) { preset in
                    Button {
                        value.wrappedValue = preset
                    } label: {
                        Text("\(preset)")
                            .font(.subheadline.weight(.semibold))
                            .frame(minWidth: 44)
                            .padding(.vertical, 10)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(value.wrappedValue == preset
                                          ? color
                                          : Color.white.opacity(0.08))
                            )
                            .foregroundStyle(value.wrappedValue == preset ? .black : .white)
                    }
                    .buttonStyle(.plain)
                }
            }
            Stepper(value: value, in: range) {
                HStack {
                    Text("Точно: \(value.wrappedValue) мин")
                        .font(.subheadline)
                    Spacer()
                }
            }
            .tint(color)
            Text(caption)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var appsSection: some View {
        section("Приложения и категории", symbol: "square.grid.2x2", color: Theme.accent) {
            Button {
                showPicker = true
            } label: {
                HStack {
                    Text(block.selection.applicationTokens.isEmpty &&
                         block.selection.activityCategories.isEmpty &&
                         block.selection.webDomains.isEmpty
                         ? "Выбрать приложения…"
                         : "Изменить выбор (\(block.selectionSummary))")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                .padding(14)
                .frame(maxWidth: .infinity)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.08)))
            }
            .buttonStyle(.plain)

            if block.selection.applicationTokens.isEmpty &&
               block.selection.activityCategories.isEmpty &&
               block.selection.webDomains.isEmpty {
                Label("Ничего не выбрано — блокировать будет нечего", systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(Theme.blocked)
            } else {
                Text("Можно выбрать отдельные приложения, целые категории и комбинировать. Выбор сохраняется целиком.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var emergencySection: some View {
        section("Экстренное отключение", symbol: "exclamationmark.shield", color: Theme.blocked) {
            Toggle(isOn: $block.allowEmergency) {
                Text("Разрешить экстренное отключение блокировки")
                    .font(.subheadline)
            }
            .tint(Theme.accent)
            Text(block.allowEmergency
                 ? "Во время блокировки в приложении появится кнопка «Удерживать, чтобы разблокировать»."
                 : "Во время блокировки в приложении НЕ будет кнопки отключения — снять её досрочно через интерфейс невозможно. Это режим максимальной строгости.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func section(_ title: String, symbol: String? = nil, color: Color? = nil,
                         @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                if let symbol {
                    Image(systemName: symbol).foregroundStyle(color ?? Theme.accent)
                }
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
            }
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .cardStyle()
    }
}