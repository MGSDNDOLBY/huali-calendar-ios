import Foundation
import SwiftUI

// MARK: - 日程记事

struct CalendarEvent: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var ymd: String
    var title: String
    var note: String = ""
    var hour: Int? = nil
    var minute: Int? = nil
    var colorIndex: Int = 0

    var timeText: String {
        guard let h = hour, let m = minute else { return "全天" }
        return String(format: "%02d:%02d", h, m)
    }
}

final class EventStore: ObservableObject {
    @Published private(set) var events: [CalendarEvent] = []
    private let key = "huali.events.v1"

    init() {
        load()
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: key),
              let decoded = try? JSONDecoder().decode([CalendarEvent].self, from: data) else { return }
        events = decoded
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(events) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }

    func events(on ymd: String) -> [CalendarEvent] {
        events.filter { $0.ymd == ymd }.sorted { ($0.hour ?? -1, $0.minute ?? -1) < ($1.hour ?? -1, $1.minute ?? -1) }
    }

    func hasEvents(on ymd: String) -> Bool {
        events.contains { $0.ymd == ymd }
    }

    func upsert(_ event: CalendarEvent) {
        if let idx = events.firstIndex(where: { $0.id == event.id }) {
            events[idx] = event
        } else {
            events.append(event)
        }
        save()
    }

    func delete(_ id: UUID) {
        events.removeAll { $0.id == id }
        save()
    }
}

// MARK: - 显示设置

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system = "跟随系统"
    case light = "浅色"
    case dark = "深色"
    var id: String { rawValue }
}

final class SettingsStore: ObservableObject {
    @Published var showLunar: Bool {
        didSet { save() }
    }
    @Published var showSpecial: Bool {
        didSet { save() }
    }
    @Published var showHolidayBadge: Bool {
        didSet { save() }
    }
    @Published var showWeekendTint: Bool {
        didSet { save() }
    }
    @Published var showAlmanac: Bool {
        didSet { save() }
    }
    @Published var appearance: AppearanceMode {
        didSet { save() }
    }

    private let key = "huali.settings.v1"

    init() {
        let d = UserDefaults.standard
        if let data = d.data(forKey: "huali.settings.v1"),
           let s = try? JSONDecoder().decode(Stored.self, from: data) {
            showLunar = s.showLunar
            showSpecial = s.showSpecial
            showHolidayBadge = s.showHolidayBadge
            showWeekendTint = s.showWeekendTint
            showAlmanac = s.showAlmanac
            appearance = AppearanceMode(rawValue: s.appearance) ?? .system
        } else {
            showLunar = true
            showSpecial = true
            showHolidayBadge = true
            showWeekendTint = true
            showAlmanac = true
            appearance = .system
        }
    }

    private struct Stored: Codable {
        var showLunar: Bool
        var showSpecial: Bool
        var showHolidayBadge: Bool
        var showWeekendTint: Bool
        var showAlmanac: Bool
        var appearance: String
    }

    private func save() {
        let s = Stored(showLunar: showLunar, showSpecial: showSpecial,
                       showHolidayBadge: showHolidayBadge, showWeekendTint: showWeekendTint,
                       showAlmanac: showAlmanac, appearance: appearance.rawValue)
        guard let data = try? JSONEncoder().encode(s) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }
}

// MARK: - 全局状态

enum MainTab: String, CaseIterable, Identifiable {
    case calendar = "日历"
    case festivals = "节日"
    case year = "年览"
    case settings = "设置"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .calendar: return "calendar"
        case .festivals: return "sparkles"
        case .year: return "square.grid.3x3"
        case .settings: return "slider.horizontal.3"
        }
    }
}

final class AppState: ObservableObject {
    @Published var tab: MainTab = .calendar
    @Published var selectedDate: Date = CalClock.today()
    @Published var displayedMonthStart: Date = CalClock.today()
    @Published var jumpToDateRequest: Date? = nil

    var selectedInfo: DayInfo { DayCache.info(for: selectedDate) }
    var displayedYear: Int { CalClock.components(displayedMonthStart).year ?? 2026 }
    var displayedMonth: Int { CalClock.components(displayedMonthStart).month ?? 1 }

    func select(_ date: Date, syncMonth: Bool = true) {
        let normalized = CalClock.date(
            year: CalClock.components(date).year ?? 2026,
            month: CalClock.components(date).month ?? 1,
            day: CalClock.components(date).day ?? 1
        )
        selectedDate = normalized
        if syncMonth {
            let c = CalClock.components(normalized)
            displayedMonthStart = CalClock.date(year: c.year ?? 2026, month: c.month ?? 1, day: 1)
        }
    }

    func shiftMonth(_ delta: Int) {
        let c = CalClock.components(displayedMonthStart)
        let first = CalClock.date(year: c.year ?? 2026, month: c.month ?? 1, day: 1)
        displayedMonthStart = CalClock.addMonths(first, delta)
    }

    func goToday() {
        select(CalClock.today())
    }
}
