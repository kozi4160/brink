import SwiftUI
import FamilyControls
import UIKit

/// Корневой экран: онбординг (разрешение «Экранного времени») либо главный экран.
struct RootView: View {
    @EnvironmentObject private var store: BlockStore
    @EnvironmentObject private var session: SessionManager

    @State private var isAuthorized = false
    @State private var checked = false

    var body: some View {
        Group {
            if checked && !isAuthorized {
                OnboardingView {
                    isAuthorized = true
                }
            } else {
                MainView()
            }
        }
        .task {
            isAuthorized = AuthorizationCenter.shared.authorizationStatus == .approved
            checked = true
            ActivityScheduler.ensureMonitoring()
            session.refresh()
        }
    }
}

// MARK: - Онбординг

struct OnboardingView: View {
    let onDone: () -> Void

    @State private var requesting = false
    @State private var errorMessage: String?

    var body: some View {
        ZStack {
            BackgroundGradient()
            VStack(spacing: 28) {
                Spacer()
                Image(systemName: "sunrise.fill")
                    .font(.system(size: 72))
                    .foregroundStyle(Theme.accent)
                Text("Brink")
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                Text("Утром телефон превращается в будильник для тебя самого:\nсначала несколько минут свободы, потом выбранные приложения надёжно блокируются системой.")
                    .font(.callout)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 32)

                VStack(alignment: .leading, spacing: 12) {
                    bullet("shield.lefthalf.filled", "Настоящая блокировка через «Экранное время» (ManagedSettings)")
                    bullet("square.grid.2x2", "Ты сам выбираешь, какие приложения и категории недоступны")
                    bullet("alarm", "Запуск — автоматически по остановке будильника или вручную")
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .cardStyle()
                .padding(.horizontal, 24)

                Button {
                    requesting = true
                    Task {
                        do {
                            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
                            onDone()
                        } catch {
                            errorMessage = "Доступ не предоставлен. Включи его в Настройки → Экранное время → Apps и повтори."
                            requesting = false
                        }
                    }
                } label: {
                    if requesting {
                        ProgressView().frame(maxWidth: .infinity)
                    } else {
                        Text("Разрешить «Экранное время»")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.accent)
                .controlSize(.large)
                .disabled(requesting)
                .padding(.horizontal, 24)

                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(Theme.blocked)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }
                Spacer()
            }
        }
    }

    private func bullet(_ symbol: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .foregroundStyle(Theme.accent)
                .frame(width: 22)
            Text(text).font(.subheadline)
        }
    }
}

// MARK: - Главный экран

struct MainView: View {
    @EnvironmentObject private var store: BlockStore
    @EnvironmentObject private var session: SessionManager
    @EnvironmentObject private var stats: StatsStore

    @State private var showSession = false
    @State private var showNewBlock = false
    @State private var showSettings = false
    @State private var showGuide = false

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            BackgroundGradient()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    header
                    if session.isActive {
                        sessionBanner
                    }
                    ForEach(store.blocks) { block in
                        BlockCard(block: block) {
                            start(block)
                        }
                    }
                    if store.blocks.isEmpty {
                        emptyState
                    }
                    Spacer(minLength: 90)
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
            }

            Button {
                showNewBlock = true
            } label: {
                Image(systemName: "plus")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(.black)
                    .frame(width: 60, height: 60)
                    .background(Circle().fill(Theme.accent))
                    .shadow(color: Theme.accent.opacity(0.4), radius: 14, y: 6)
            }
            .padding(24)
        }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showSession) {
            if let block = activeBlock {
                ActiveSessionView(block: block)
            }
        }
        .sheet(isPresented: $showNewBlock) {
            BlockEditorView(block: Block(name: "Новый блок"))
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
        .sheet(isPresented: $showGuide) {
            SetupGuideView()
        }
        .onChange(of: session.phase) { newPhase in
            // Как только началась блокировка — показываем экран сессии.
            if newPhase == .blocked {
                showSession = true
            }
        }
        .onChange(of: session.isActive) { active in
            if !active { showSession = false }
        }
    }

    private var activeBlock: Block? {
        guard let id = session.blockId else { return nil }
        return store.block(id: id)
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Brink")
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                HStack(spacing: 12) {
                    if stats.streak > 0 {
                        Label("\(stats.streak) дн. подряд", systemImage: "flame.fill")
                            .font(.footnote)
                            .foregroundStyle(Theme.accent)
                    }
                    Label("\(stats.todayMinutes) мин за сегодня", systemImage: "moon.zzz.fill")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Button { showGuide = true } label: {
                Image(systemName: "questionmark.circle")
                    .font(.title3)
            }
            Button { showSettings = true } label: {
                Image(systemName: "gearshape.fill")
                    .font(.title3)
            }
        }
        .foregroundStyle(.white)
    }

    private var sessionBanner: some View {
        Button {
            showSession = true
        } label: {
            HStack(spacing: 10) {
                Circle()
                    .fill(session.phase == .blocked ? Theme.blocked : Theme.free)
                    .frame(width: 10, height: 10)
                Text(session.phase == .blocked
                     ? "Идёт блокировка — встань и начни день!"
                     : "Свободное время…")
                    .font(.subheadline.weight(.medium))
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
            }
            .foregroundStyle(.white)
            .padding(14)
            .cardStyle()
        }
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "square.grid.2x2")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
            Text("Создай первый блок")
                .font(.headline)
            Text("Нажми «+», выбери приложения и продолжительность")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(32)
        .cardStyle()
        .padding(.top, 24)
    }

    private func start(_ block: Block) {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        session.start(block)
        showSession = true
    }
}

// MARK: - Карточка блока

struct BlockCard: View {
    let block: Block
    let onStart: () -> Void

    @EnvironmentObject private var store: BlockStore
    @State private var editing = false

    private var accent: Color { Theme.color(fromHex: block.colorHex) }

    var body: some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 3)
                .fill(accent)
                .frame(width: 5)
                .padding(.vertical, 4)

            VStack(alignment: .leading, spacing: 8) {
                Text(block.name)
                    .font(.headline)
                    .foregroundStyle(.white)

                HStack(spacing: 8) {
                    Label("\(block.freeMinutes) мин", systemImage: "sun.max.fill")
                        .foregroundStyle(Theme.free)
                    Image(systemName: "arrow.right")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                    Label("\(block.blockMinutes) мин", systemImage: "lock.fill")
                        .foregroundStyle(Theme.blocked)
                }
                .font(.caption.weight(.semibold))

                Text(block.selectionSummary)
                    .font(.caption2)
                    .foregroundStyle(.secondary)

                if !block.allowEmergency {
                    Label("Экстренное отключение выключено", systemImage: "exclamationmark.shield.fill")
                        .font(.caption2)
                        .foregroundStyle(Theme.accent.opacity(0.9))
                }
            }

            Spacer()

            Button(action: onStart) {
                Image(systemName: "play.fill")
                    .font(.body.weight(.bold))
                    .foregroundStyle(accent)
                    .frame(width: 48, height: 48)
                    .background(Circle().fill(accent.opacity(0.18)))
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .cardStyle()
        .contentShape(Rectangle())
        .onTapGesture { editing = true }
        .contextMenu {
            Button {
                editing = true
            } label: {
                Label("Настройки", systemImage: "slider.horizontal.3")
            }
            Button {
                store.duplicate(block)
            } label: {
                Label("Дублировать", systemImage: "plus.square.on.square")
            }
            Button(role: .destructive) {
                store.remove(id: block.id)
            } label: {
                Label("Удалить", systemImage: "trash")
            }
        }
        .sheet(isPresented: $editing) {
            BlockEditorView(block: block)
        }
    }
}