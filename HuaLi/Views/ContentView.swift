import SwiftUI
import UIKit

struct ContentView: View {
    @EnvironmentObject var state: AppState
    @EnvironmentObject var settings: SettingsStore
    @EnvironmentObject var eventStore: EventStore
    @EnvironmentObject var festivalStore: FestivalStore
    @Environment(\.colorScheme) private var scheme

    @State private var showDetail = false
    @State private var showJump = false
    @State private var editingEvent: CalendarEvent? = nil
    @State private var showNewEvent = false
    @Namespace private var tabPillNamespace

    private var accent: Color { HualiPalette.accent(scheme) }

    var body: some View {
        NavigationStack {
            ZStack {
                AmbientBackground()

                VStack(spacing: 0) {
                    topToolbar
                    ZStack(alignment: .top) {
                        tabContent
                            .id(state.tab)
                            .transition(.asymmetric(
                                insertion: .opacity.combined(with: .offset(y: 10)),
                                removal: .opacity
                            ))
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    .clipped()
                    .animation(.easeInOut(duration: 0.22), value: state.tab)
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
            eventStore.rescheduleReminders()
            festivalStore.ensureLoaded()
        }
    }

    @ViewBuilder
    private var tabContent: some View {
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
                withAnimation(.easeInOut(duration: 0.22)) {
                    state.tab = .calendar
                }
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

    // MARK: - 日历主滚动页（仅保留选中日卡片 + 月历）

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
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
    }

    // MARK: - 底部悬浮玻璃胶囊 Tab 栏（选中态与底栏同心圆角）

    private var bottomGlassBar: some View {
        HStack(spacing: 4) {
            ForEach(MainTab.allCases) { tab in
                let isSelected = state.tab == tab
                Button {
                    guard state.tab != tab else { return }
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.84)) {
                        state.tab = tab
                    }
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                } label: {
                    VStack(spacing: 2) {
                        Image(systemName: tab.symbol)
                            .font(.system(size: 16, weight: isSelected ? .semibold : .regular))
                            .frame(height: 20)
                        Text(tab.rawValue)
                            .font(.system(size: 10, weight: isSelected ? .semibold : .regular))
                            .frame(height: 13)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                    .foregroundStyle(isSelected ? Color.white : Color.secondary)
                    .background {
                        if isSelected {
                            // 外框圆角 30、内边距 4 → 内胶囊圆角 26，严格同心
                            RoundedRectangle(cornerRadius: 26, style: .continuous)
                                .fill(accent)
                                .matchedGeometryEffect(id: "tabPill", in: tabPillNamespace)
                        }
                    }
                    .contentShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 30, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .stroke(
                    LinearGradient(colors: [.white.opacity(scheme == .dark ? 0.24 : 0.72), .white.opacity(0.08)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: 0.8
                )
        }
        .shadow(color: .black.opacity(scheme == .dark ? 0.32 : 0.12), radius: 12, y: 4)
    }
}
