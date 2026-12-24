import SwiftUI

/// Настройки: «утреннее окно» безопасности для DeviceActivity-расширения.
struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var startHour = ActivityScheduler.windowStartHour
    @State private var endHour = ActivityScheduler.windowEndHour

    var body: some View {
        NavigationStack {
            ZStack {
                BackgroundGradient()
                ScrollView {
                    VStack(spacing: 20) {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("Утреннее окно", systemImage: "alarm")
                                .font(.subheadline.weight(.semibold))
                            Text("В это время iPhone каждые минуту проверяет состояние блокировок и автоматически включает/выключает щиты, даже если приложение закрыто. Окно должно покрывать все твои блокировки (свободное время + блокировка).")
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            HStack(spacing: 16) {
                                hourPicker(title: "Начало", selection: $startHour)
                                hourPicker(title: "Конец", selection: $endHour)
                            }
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .cardStyle()

                        VStack(alignment: .leading, spacing: 12) {
                            Label("Как запускается сценарий", systemImage: "bolt.fill")
                                .font(.subheadline.weight(.semibold))
                            Text("Точный запуск — по будильнику: создай автоматизацию в «Командах» («Когда сработает будильник → Отключен»), которая выполняет действие «Запустить Brink». Пошаговая инструкция — в справке («?» в главном экране).")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .cardStyle()
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Настройки")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") {
                        ActivityScheduler.windowStartHour = startHour
                        ActivityScheduler.windowEndHour = endHour
                        dismiss()
                    }
                    .tint(Theme.accent)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func hourPicker(title: String, selection: Binding<Int>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Picker(title, selection: selection) {
                ForEach(0..<24, id: \.self) { h in
                    Text(String(format: "%02d:00", h)).tag(h)
                }
            }
            .pickerStyle(.menu)
            .tint(Theme.accent)
        }
    }
}

// MARK: - Справка по настройке будильника

struct SetupGuideView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                BackgroundGradient()
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        step("1", "Открой приложение «Команды» → вкладка «Автоматизации».")
                        step("2", "Создай новую автоматизацию: триггер «Будильник», условие «Отключен» (как на скриншоте задания). Выбери свой будильник или «Любой».")
                        step("3", "В действии добавь действие приложения Brink — «Запустить Brink». Можно указать имя блока или оставить пустым (тогда запустится первый блок).")
                        step("4", "Выключи «Спрашивать перед выполнением», чтобы сценарий стартовал сам.")
                        step("5", "Положи телефон и засни. После остановки будильника автоматически стартует свободное время, а затем — блокировка выбранных приложений.")

                        Divider().overlay(Color.white.opacity(0.1))

                        Text("Ручной запуск")
                            .font(.headline)
                        Text("Нажми «▶» на карточке блока — сценарий начнётся сразу, без будильника.")

                        Text("Альтернатива через URL")
                            .font(.headline)
                        Text("В «Командах» можно использовать действие «Открыть URL»:\nbrink://start?block=Утро — запустить блок;\nbrink://stop — снять блокировку.")

                        Divider().overlay(Color.white.opacity(0.1))

                        Text("Важно про ограничения iOS")
                            .font(.headline)
                        Text("• Блокировка — настоящая, через «Экранное время» (ManagedSettings): щиты продолжают действовать, даже если приложение выгрузить из памяти.\n• Звонки и SMS не блокируются — это ограничение самой iOS.\n• Точность старта по будильнику — доли секунды (приложение живо), а вот страховочная проверка расширения работает с шагом 1 минута внутри утреннего окна.\n• Приложение требует реальный iPhone: в симуляторе «Экранное время» не работает.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Как настроить")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func step(_ number: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(number)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.black)
                .frame(width: 28, height: 28)
                .background(Circle().fill(Theme.accent))
            Text(text)
                .font(.subheadline)
        }
    }
}