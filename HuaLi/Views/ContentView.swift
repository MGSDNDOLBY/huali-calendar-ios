import SwiftUI
import UIKit

struct ContentView: View {
    @EnvironmentObject var state: AppState
    @EnvironmentObject var settings: SettingsStore
    @EnvironmentObject var eventStore: EventStore
    @Environment(\.colorScheme) private var scheme

    @State private var upcoming: [FestivalItem] = []
    @State private var showDetail = false
    @State private var showJump = false
    @State private var editingEvent: CalendarEvent? = nil
    @State private var showNewEvent = false

    private var accent: Color { HualiPalette.accent(scheme) }

    var body: some View {
        NavigationStack {
            ZStack {
                AmbientBackground()

                VStack(spacing: 0) {
                    topToolbar
                    switch state.tab {
                    case .calendar:
                        calendarScroll
                    case .festivals:
                        FestivalsView()
                    case .year:
                        YearOverviewView()
                    case .settings:
                        SettingsView()
                    }
                }
                .environment(\.tintColor, accent)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                bottomGlassBar
                    .padding(.horizontal, 18)
                    .padding(.bottom, 10)
                    .background(.clear)
            }
            .navigationBarHidden(true)
        }
        .environment(\.tintColor, accent)
        .preferredColorScheme(colorScheme)
        .sheet(isPresented: $showDetail) {
            DayDetailSheet(info: state.selectedInfo)
        }
        .sheet(isPresented: $showNewEvent) {
            EventEditorSheet(ymd: state.selectedInfo.ymd, existing: nil)
        }
        .sheet(item: $editingEvent) { ev in
            EventEditorSheet(ymd: ev.ymd, existing: ev)
        }
        .sheet(isPresented: $showJump) {
            DateJumpSheet()
        }
        .task {
            let items = await Task.detached(priority: .userInitiated) {
                CalendarCatalog.upcoming(spanDays: 400)
            }.value
            await MainActor.run { upcoming = items }
        }
    }

    private var colorScheme: ColorScheme? {
        switch settings.appearance {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    // MARK: - 顶部悬浮玻璃工具栏（Awe 风格）

    private var topToolbar: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 1) {
                Text("华历")
                    .font(.hualiSerif(24, weight: .semibold))
                Text("\(state.selectedInfo.yearGanZhi)年 · \(state.selectedInfo.zodiac)年")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            GlassIconButton(symbol: "calendar.badge.clock") {
                state.goToday()
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            }
            GlassIconButton(symbol: "magnifyingglass") {
                showJump = true
            }
            GlassIconButton(symbol: "plus") {
                showNewEvent = true
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
    }

    // MARK: - 日历主滚动页

    private var calendarScroll: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                SelectedDayHeroCard(info: state.selectedInfo, events: eventStore.events(on: state.selectedInfo.ymd)) {
                    showDetail = true
                }

                MonthCalendarCard(
                    year: state.displayedYear,
                    month: state.displayedMonth,
                    selectedDate: state.selectedDate,
                    settings: settings,
                    eventStore: eventStore,
                    onSelect: { state.select($0, syncMonth: false) },
                    onShiftMonth: { state.shiftMonth($0) }
                )

                HStack {
                    Spacer()
                    Button {
                        state.goToday()
                    } label: {
                        Text("回到今天")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 14).padding(.vertical, 7)
                    }
                    .buttonStyle(GlassCapsuleStyle())
                    Spacer()
                }

                if !upcoming.isEmpty {
                    UpcomingCardWall(items: upcoming) { item in
                        state.select(item.date)
                    }
                }

                if settings.showAlmanac {
                    AlmanacCard(info: state.selectedInfo)
                }

                EventsSection(
                    ymd: state.selectedInfo.ymd,
                    events: eventStore.events(on: state.selectedInfo.ymd),
                    onAdd: { showNewEvent = true },
                    onEdit: { editingEvent = $0 }
                )
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
    }

    // MARK: - 底部悬浮玻璃胶囊 Tab 栏

    private var bottomGlassBar: some View {
        HStack(spacing: 4) {
            ForEach(MainTab.allCases) { tab in
                Button {
                    state.tab = tab
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: tab.symbol)
                            .font(.system(size: 17, weight: state.tab == tab ? .semibold : .regular))
                        Text(tab.rawValue)
                            .font(.system(size: 10, weight: state.tab == tab ? .semibold : .regular))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .foregroundStyle(state.tab == tab ? .white : .secondary)
                    .background {
                        if state.tab == tab {
                            Capsule().fill(accent)
                        }
                    }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(5)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay {
            Capsule()
                .stroke(
                    LinearGradient(colors: [.white.opacity(scheme == .dark ? 0.24 : 0.72), .white.opacity(0.08)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: 0.8
                )
        }
        .shadow(color: .black.opacity(scheme == .dark ? 0.35 : 0.12), radius: 14, y: 5)
    }
}
