import Foundation

// MARK: - 中国时区日历工具

enum CalClock {
    static let china = TimeZone(identifier: "Asia/Shanghai")!

    static var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = china
        c.firstWeekday = 1
        return c
    }

    static func components(_ date: Date) -> DateComponents {
        calendar.dateComponents([.year, .month, .day, .hour, .minute, .weekday], from: date)
    }

    static func date(year: Int, month: Int, day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day)) ?? Date()
    }

    static func today() -> Date {
        let c = components(Date())
        return date(year: c.year ?? 2026, month: c.month ?? 1, day: c.day ?? 1)
    }

    static func todayYmd() -> String {
        ymd(Date())
    }

    static func ymd(_ date: Date) -> String {
        let c = components(date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    static func addDays(_ date: Date, _ days: Int) -> Date {
        calendar.date(byAdding: .day, value: days, to: date) ?? date
    }

    static func addMonths(_ date: Date, _ months: Int) -> Date {
        calendar.date(byAdding: .month, value: months, to: date) ?? date
    }

    static func addYears(_ date: Date, _ years: Int) -> Date {
        calendar.date(byAdding: .year, value: years, to: date) ?? date
    }

    static func daysInMonth(year: Int, month: Int) -> Int {
        calendar.range(of: .day, in: .month, for: date(year: year, month: month, day: 1))?.count ?? 30
    }

    /// 0 = 星期日 ... 6 = 星期六
    static func firstWeekdayOfMonth(year: Int, month: Int) -> Int {
        let c = components(date(year: year, month: month, day: 1))
        return max(0, (c.weekday ?? 1) - 1)
    }

    static func daysBetween(_ from: Date, _ to: Date) -> Int {
        calendar.dateComponents([.day], from: from, to: to).day ?? 0
    }
}

// MARK: - 轻量日摘要（月历格 / 年览 / 节日列表用，不含老黄历重字段）

struct DayBrief: Identifiable {
    let date: Date
    let ymd: String
    let year: Int
    let month: Int
    let day: Int
    let weekday: Int           // 0=周日
    let lunarMonthText: String // 如「腊月」「闰六月」
    let lunarDayText: String   // 如「初一」「廿三」
    let lunarCellText: String  // 月历格内农历短文案
    let specialText: String?   // 节日或节气（优先展示）
    let solarTerm: String
    let lunarFestivals: [String]
    let solarFestivals: [String]
    let holidayName: String?
    let holiday: Holiday?
    let isAdjustmentWorkday: Bool
    let isRest: Bool
    let yearGanZhi: String
    let zodiac: String

    var id: String { ymd }
    var isToday: Bool { ymd == CalClock.todayYmd() }
    var isWeekend: Bool { weekday == 0 || weekday == 6 }
}

enum DayBriefBuilder {
    static func make(_ date: Date) -> DayBrief {
        let c = CalClock.components(date)
        let y = c.year ?? 2026
        let m = c.month ?? 1
        let d = c.day ?? 1
        let solar = Solar.fromYmdHms(year: y, month: m, day: d)
        let lunar = Lunar.fromSolar(solar: solar)
        let holiday = HolidayUtil.getHolidayByYmd(year: y, month: m, day: d)
        let term = lunar.jieQi
        let lFest = lunar.festivals
        let sFest = solar.festivals
        let lunarDayText = lunar.dayInChinese
        let lunarMonthText = lunar.monthInChinese
        let cellLunar = lunar.day == 1 ? lunarMonthText : lunarDayText

        var special: String? = nil
        if !term.isEmpty { special = term }
        else if let first = lFest.first { special = first }
        else if let first = sFest.first { special = first }
        else if let h = holiday, !h.work, h.day == h.target, !h.name.isEmpty { special = h.name }

        let isAdjWork = holiday?.work ?? false
        let isRest = isAdjWork ? false : (holiday != nil ? true : (solar.week == 0 || solar.week == 6))

        return DayBrief(
            date: date,
            ymd: String(format: "%04d-%02d-%02d", y, m, d),
            year: y,
            month: m,
            day: d,
            weekday: solar.week,
            lunarMonthText: lunarMonthText,
            lunarDayText: lunarDayText,
            lunarCellText: cellLunar,
            specialText: special,
            solarTerm: term,
            lunarFestivals: lFest,
            solarFestivals: sFest,
            holidayName: holiday?.name,
            holiday: holiday,
            isAdjustmentWorkday: isAdjWork,
            isRest: isRest,
            yearGanZhi: lunar.yearInGanZhi,
            zodiac: lunar.yearShengXiao
        )
    }
}

// MARK: - 单日完整信息（选中日 / 详情页用）

struct DayInfo: Identifiable {
    let date: Date
    let ymd: String
    let year: Int
    let month: Int
    let day: Int
    let weekday: Int           // 0=周日
    let solar: Solar
    let lunar: Lunar

    let lunarMonthText: String
    let lunarDayText: String
    let lunarCellText: String
    let specialText: String?
    let solarTerm: String
    let lunarFestivals: [String]
    let solarFestivals: [String]
    let holidayName: String?
    let holiday: Holiday?
    let isAdjustmentWorkday: Bool
    let isRest: Bool

    let yearGanZhi: String
    let monthGanZhi: String
    let dayGanZhi: String
    let zodiac: String
    let constellation: String
    let naYin: String
    let chongDesc: String
    let pengZuGan: String
    let pengZuZhi: String
    let positionCai: String
    let positionXi: String
    let positionFu: String
    let positionTai: String
    let xiu: String
    let xiuLuck: String
    let zheng: String
    let yi: [String]
    let ji: [String]
    let jiShen: [String]
    let xiongSha: [String]
    let shuJiu: String
    let fu: String
    let wuHou: String
    let liuYao: String
    let dayLu: String
    let tianShen: String
    let tianShenType: String
    let tianShenLuck: String

    var id: String { ymd }
    var isToday: Bool { ymd == CalClock.todayYmd() }
    var isWeekend: Bool { weekday == 0 || weekday == 6 }

    var allFestivalLabels: [String] {
        var out: [String] = []
        for f in lunarFestivals where !out.contains(f) { out.append(f) }
        for f in solarFestivals where !out.contains(f) { out.append(f) }
        if let h = holidayName, !out.contains(h) { out.append(h) }
        return out
    }

    var lunarFullText: String {
        "\(lunar.yearInGanZhi)年 \(lunarMonthText)\(lunarDayText)"
    }

    static func make(_ date: Date) -> DayInfo {
        let c = CalClock.components(date)
        let y = c.year ?? 2026
        let m = c.month ?? 1
        let d = c.day ?? 1
        let solar = Solar.fromYmdHms(year: y, month: m, day: d)
        let lunar = Lunar.fromSolar(solar: solar)
        let holiday = HolidayUtil.getHolidayByYmd(year: y, month: m, day: d)
        let term = lunar.jieQi
        let lFest = lunar.festivals
        let sFest = solar.festivals
        let lunarDayText = lunar.dayInChinese
        let lunarMonthText = lunar.monthInChinese
        let cellLunar = lunar.day == 1 ? lunarMonthText : lunarDayText

        var special: String? = nil
        if !term.isEmpty { special = term }
        else if let first = lFest.first { special = first }
        else if let first = sFest.first { special = first }
        else if let h = holiday, !h.work, h.day == h.target, !h.name.isEmpty { special = h.name }

        let isAdjWork = holiday?.work ?? false
        let isRest = isAdjWork ? false : (holiday != nil ? true : (solar.week == 0 || solar.week == 6))

        return DayInfo(
            date: date,
            ymd: String(format: "%04d-%02d-%02d", y, m, d),
            year: y,
            month: m,
            day: d,
            weekday: solar.week,
            solar: solar,
            lunar: lunar,
            lunarMonthText: lunarMonthText,
            lunarDayText: lunarDayText,
            lunarCellText: cellLunar,
            specialText: special,
            solarTerm: term,
            lunarFestivals: lFest,
            solarFestivals: sFest,
            holidayName: holiday?.name,
            holiday: holiday,
            isAdjustmentWorkday: isAdjWork,
            isRest: isRest,
            yearGanZhi: lunar.yearInGanZhi,
            monthGanZhi: lunar.monthInGanZhi,
            dayGanZhi: lunar.dayInGanZhi,
            zodiac: lunar.yearShengXiao,
            constellation: solar.xingZuo,
            naYin: lunar.dayNaYin,
            chongDesc: lunar.dayChongDesc,
            pengZuGan: lunar.pengZuGan,
            pengZuZhi: lunar.pengZuZhi,
            positionCai: lunar.dayPositionCaiDesc,
            positionXi: lunar.dayPositionXiDesc,
            positionFu: lunar.dayPositionFuDesc,
            positionTai: lunar.dayPositionTai,
            xiu: "\(lunar.xiu)\(lunar.zheng)\(lunar.animal)",
            xiuLuck: lunar.xiuLuck,
            zheng: lunar.zheng,
            yi: Array(lunar.dayYi.prefix(10)),
            ji: Array(lunar.dayJi.prefix(10)),
            jiShen: lunar.dayJiShen,
            xiongSha: lunar.dayXiongSha,
            shuJiu: lunar.shuJiu?.fullString ?? "",
            fu: lunar.fu?.fullString ?? "",
            wuHou: lunar.wuHou,
            liuYao: lunar.liuYao,
            dayLu: lunar.dayLu,
            tianShen: lunar.dayTianShen,
            tianShenType: lunar.dayTianShenType,
            tianShenLuck: lunar.dayTianShenLuck
        )
    }
}

// MARK: - 农历日期安全转换（避免非法闰月/大小月导致崩溃）

enum LunarDateConverter {
    static func solarDate(lunarYear: Int, lunarMonth: Int, lunarDay: Int, leap: Bool) -> Date? {
        let signedMonth = leap ? -abs(lunarMonth) : abs(lunarMonth)
        guard let month = LunarYear.fromYear(lunarYear: lunarYear).getMonth(lunarMonth: signedMonth),
              lunarDay >= 1, lunarDay <= month.dayCount else { return nil }
        let solar = Lunar.fromYmdHms(lunarYear: lunarYear, lunarMonth: signedMonth, lunarDay: lunarDay).solar
        return CalClock.date(year: solar.year, month: solar.month, day: solar.day)
    }

    static func dayCount(lunarYear: Int, lunarMonth: Int, leap: Bool) -> Int {
        let signedMonth = leap ? -abs(lunarMonth) : abs(lunarMonth)
        return LunarYear.fromYear(lunarYear: lunarYear).getMonth(lunarMonth: signedMonth)?.dayCount ?? 29
    }
}

// MARK: - 缓存（轻量摘要与完整黄历分开，避免一次性计算大量重字段）

final class DayCache {
    private static let shared = DayCache()
    private var briefs: [String: DayBrief] = [:]
    private var infos: [String: DayInfo] = [:]
    private let lock = NSLock()

    private func cachedBrief(_ key: String) -> DayBrief? {
        lock.lock(); defer { lock.unlock() }
        return briefs[key]
    }

    private func storeBrief(_ key: String, _ value: DayBrief) {
        lock.lock(); defer { lock.unlock() }
        briefs[key] = value
    }

    static func brief(for date: Date) -> DayBrief {
        let key = CalClock.ymd(date)
        if let hit = shared.cachedBrief(key) { return hit }
        let computed = DayBriefBuilder.make(date)
        shared.storeBrief(key, computed)
        return computed
    }

    static func info(for date: Date) -> DayInfo {
        let key = CalClock.ymd(date)
        shared.lock.lock()
        if let hit = shared.infos[key] {
            shared.lock.unlock()
            return hit
        }
        shared.lock.unlock()
        let computed = DayInfo.make(date)
        shared.lock.lock()
        shared.infos[key] = computed
        shared.lock.unlock()
        return computed
    }

    static func monthDays(year: Int, month: Int) -> [DayBrief?] {
        let count = CalClock.daysInMonth(year: year, month: month)
        let lead = CalClock.firstWeekdayOfMonth(year: year, month: month)
        var cells: [DayBrief?] = Array(repeating: nil, count: lead)
        for d in 1...count {
            cells.append(brief(for: CalClock.date(year: year, month: month, day: d)))
        }
        while cells.count % 7 != 0 { cells.append(nil) }
        return cells
    }

    /// 在后台线程预热一段时间范围内的日摘要，避免首次进入页面时主线程集中计算
    static func prewarm(from start: Date, days: Int) {
        var cursor = start
        for _ in 0..<max(0, days) {
            _ = brief(for: cursor)
            cursor = CalClock.addDays(cursor, 1)
        }
    }
}

// MARK: - 节日 / 节气聚合

struct FestivalItem: Identifiable, Sendable {
    let name: String
    let date: Date
    let ymd: String
    let kind: Kind
    /// 是否属于国务院放假安排的法定节假日（传统节日如春节、清明节同时具备两种属性）
    let isLegalHoliday: Bool
    let daysAway: Int
    let lunarHint: String

    enum Kind: String, Sendable {
        case traditional = "传统节日"
        case legal = "法定节日"
        case solarTerm = "节气"
    }

    /// 唯一标识：同一天同一名称只保留一条，避免列表重复 id 造成空白
    var id: String { "\(ymd)-\(name)" }

    func matches(_ filter: Kind) -> Bool {
        if filter == .legal { return kind == .legal || isLegalHoliday }
        return kind == filter
    }
}

enum CalendarCatalog {
    /// 国务院放假安排中属于公历固定日期的法定节假日（用于假期数据未覆盖年份的兜底）
    private static let statutoryFixedNames: [String] = ["元旦节", "劳动节", "国庆节", "国庆中秋", "抗战胜利日"]
    private static let statutoryLunarNames: Set<String> = ["春节", "端午节", "中秋节"]

    private static func fallbackStatutoryName(_ b: DayBrief) -> String? {
        if b.month == 1 && b.day == 1 { return "元旦节" }
        if b.month == 5 && b.day == 1 { return "劳动节" }
        if b.month == 10 && b.day == 1 { return "国庆节" }
        return nil
    }

    private static func dayItems(for b: DayBrief, daysAway: Int) -> [FestivalItem] {
        let hint = b.lunarMonthText + b.lunarDayText
        let holiday = b.holiday
        let isLegalDay = holiday != nil && !b.isAdjustmentWorkday && (holiday?.day == holiday?.target) && !(holiday?.name.isEmpty ?? true)
        let legalName: String? = isLegalDay ? holiday?.name : nil
        let hasHolidayData = holiday != nil

        var out: [FestivalItem] = []
        func push(_ name: String, kind: FestivalItem.Kind, legal: Bool) {
            guard !name.isEmpty, !out.contains(where: { $0.name == name }) else { return }
            out.append(FestivalItem(name: name, date: b.date, ymd: b.ymd, kind: kind, isLegalHoliday: legal, daysAway: daysAway, lunarHint: hint))
        }

        // 传统节日（农历）
        for f in b.lunarFestivals {
            let legal = (legalName == f) || (isLegalDay && statutoryLunarNames.contains(f)) || (!hasHolidayData && statutoryLunarNames.contains(f))
            push(f, kind: .traditional, legal: legal)
        }
        // 清明节：既是二十四节气之一，也是传统节日与法定节假日
        if b.solarTerm == "清明" {
            push("清明节", kind: .traditional, legal: legalName == "清明节" || !hasHolidayData)
        }
        // 二十四节气
        if !b.solarTerm.isEmpty {
            push(b.solarTerm, kind: .solarTerm, legal: false)
        }
        // 公历法定节假日（元旦、劳动节、国庆节等）：仅使用放假安排数据，避免与公历节日表重复
        if let ln = legalName, statutoryFixedNames.contains(ln) {
            push(ln, kind: .legal, legal: true)
        } else if !hasHolidayData, let fb = fallbackStatutoryName(b) {
            push(fb, kind: .legal, legal: true)
        }
        return out
    }

    /// 统计今天之后（含今天）指定天数内的传统节日、法定节假日、二十四节气
    static func upcoming(from base: Date = CalClock.today(), spanDays: Int = 400) -> [FestivalItem] {
        var out: [FestivalItem] = []
        out.reserveCapacity(160)
        for offset in 0...spanDays {
            let date = CalClock.addDays(base, offset)
            let brief = DayCache.brief(for: date)
            out.append(contentsOf: dayItems(for: brief, daysAway: offset))
        }
        return out
    }

    private static var termCache: [Int: [FestivalItem]] = [:]
    private static let termLock = NSLock()

    /// 某一年的全部二十四节气
    static func solarTerms(year: Int) -> [FestivalItem] {
        termLock.lock()
        if let hit = termCache[year] {
            termLock.unlock()
            return hit
        }
        termLock.unlock()
        let start = CalClock.date(year: year, month: 1, day: 1)
        let days = CalClock.daysBetween(start, CalClock.date(year: year + 1, month: 1, day: 1))
        var out: [FestivalItem] = []
        out.reserveCapacity(24)
        for i in 0..<days {
            let date = CalClock.addDays(start, i)
            let b = DayCache.brief(for: date)
            if !b.solarTerm.isEmpty {
                out.append(FestivalItem(name: b.solarTerm, date: date, ymd: b.ymd, kind: .solarTerm, isLegalHoliday: false, daysAway: i, lunarHint: b.lunarMonthText + b.lunarDayText))
            }
        }
        termLock.lock()
        termCache[year] = out
        termLock.unlock()
        return out
    }

    /// 某一年的全部节日（去重、按日期排序）
    static func festivals(inYear year: Int) -> [FestivalItem] {
        let start = CalClock.date(year: year, month: 1, day: 1)
        let days = CalClock.daysBetween(start, CalClock.date(year: year + 1, month: 1, day: 1))
        var out: [FestivalItem] = []
        for i in 0..<days {
            let date = CalClock.addDays(start, i)
            let b = DayCache.brief(for: date)
            out.append(contentsOf: dayItems(for: b, daysAway: i))
        }
        return out.sorted { $0.date < $1.date }
    }
}
