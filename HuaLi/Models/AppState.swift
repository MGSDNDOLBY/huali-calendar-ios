import Foundation
import SwiftUI

// MARK: - 日程记事（纯本地，含本地通知提醒）

struct CalendarEvent: Codable, Identifiable, Equatable {
    var id: UUID
    var ymd: String
    var title: String
    var note: String
    var hour: Int?
    var minute: Int?
    var colorIndex: Int
    /// 是否到期提醒
    var remind: Bool
    /// 提前提醒分钟数（0 = 准点）
    var advanceMinutes: Int

    init(ymd: String, title: String) {
        self.id = UUID()
        self.ymd = ymd
        self.title = title
        self.note = ""
        self.hour = nil
        self.minute = nil
        self.colorIndex = 0
        self.remind = true
        self.advanceMinutes = 0
    }

    enum CodingKeys: String, CodingKey {
        case id, ymd, title, note, hour, minute, colorIndex, remind, advanceMinutes
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        ymd = try c.decode(String.self, forKey: .ymd)
        title = try c.decode(String.self, forKey: .title)
        note = try c.decodeIfPresent(String.self, forKey: .note) ?? ""
        hour = try c.decodeIfPresent(Int.self, forKey: .hour)
        minute = try c.decodeIfPresent(Int.self, forKey: .minute)
        colorIndex = try c.decodeIfPresent(Int.self, forKey: .colorIndex) ?? 0
        remind = try c.decodeIfPresent(Bool.self, forKey: .remind) ?? true
        advanceMinutes = try c.decodeIfPresent(Int.self, forKey: .advanceMinutes) ?? 0
    }

    var timeText: String {
        guard let h = hour, let m = minute else { return "全天" }
        return String(format: "%02d:%02d", h, m)
    }

    /// 触发提醒的绝对时间（未设时间默认当天 09:00，再减去提前量）
    var fireDate: Date? {
        let parts = ymd.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        let h = hour ?? 9
        let m = hour == nil ? 0 : (minute ?? 0)
        guard let base = CalClock.calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: h, minute: m)) else {
            return nil
        }
        return base.addingTimeInterval(-Double(max(0, advanceMinutes)) * 60)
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
        NotificationManager.shared.sync(events)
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

    /// 启动后按当前记事重排本地通知
    func rescheduleReminders() {
        NotificationManager.shared.sync(events)
    }
}

// MARK: - 节日数据仓库（后台算一次，界面直接取用）

final class FestivalStore: ObservableObject {
    @Published var upcoming: [FestivalItem] = []
    private var loadedBase: String = ""
    private var loading = false

    func ensureLoaded() {
        let base = CalClock.today()
        let key = CalClock.ymd(base)
        if loadedBase == key && !upcoming.isEmpty { return }
        if loading && loadedBase == key { return }
        loadedBase = key
        loading = true
        Task.detached(priority: .userInitiated) {
            // 预热前后一段时间的日摘要，供月历翻页与年览直接命中缓存
            DayCache.prewarm(from: CalClock.addDays(base, -45), days: 500)
            let items = CalendarCatalog.upcoming(from: base, spanDays: 400)
            await MainActor.run {
                self.upcoming = items
                self.loading = false
            }
        }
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
