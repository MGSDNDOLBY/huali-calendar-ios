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

// MARK: - 单日完整信息

struct DayInfo: Identifiable {
    let date: Date
    let ymd: String
    let year: Int
    let month: Int
    let day: Int
    let weekday: Int           // 0=周日
    let solar: Solar
    let lunar: Lunar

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
    var isToday: Bool { ymd == CalClock.ymd(CalClock.today()) }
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
        else if let h = holiday, !h.work, h.day == h.target && !h.name.isEmpty { special = h.name }

        let isAdjWork = holiday?.work ?? false
        let isRest = isAdjWork ? false : (holiday != nil ? true : (solar.week == 0 || solar.week == 6))

        return DayInfo(
            date: date,
            ymd: CalClock.ymd(date),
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

// MARK: - 缓存

final class DayCache {
    private static let shared = DayCache()
    private var storage: [String: DayInfo] = [:]
    private let lock = NSLock()

    static func info(for date: Date) -> DayInfo {
        let key = CalClock.ymd(date)
        shared.lock.lock()
        if let hit = shared.storage[key] {
            shared.lock.unlock()
            return hit
        }
        shared.lock.unlock()
        let computed = DayInfo.make(date)
        shared.lock.lock()
        shared.storage[key] = computed
        shared.lock.unlock()
        return computed
    }

    static func monthDays(year: Int, month: Int) -> [DayInfo?] {
        let count = CalClock.daysInMonth(year: year, month: month)
        let lead = CalClock.firstWeekdayOfMonth(year: year, month: month)
        var cells: [DayInfo?] = Array(repeating: nil, count: lead)
        for d in 1...count {
            cells.append(info(for: CalClock.date(year: year, month: month, day: d)))
        }
        while cells.count % 7 != 0 { cells.append(nil) }
        return cells
    }
}

// MARK: - 节日 / 节气聚合

struct FestivalItem: Identifiable, Sendable {
    let name: String
    let date: Date
    let ymd: String
    let kind: Kind
    let daysAway: Int
    let lunarHint: String

    enum Kind: String, Sendable {
        case traditional = "传统节日"
        case legal = "法定节日"
        case solarTerm = "节气"
    }

    var id: String { "\(kind.rawValue)-\(name)-\(ymd)" }
}

enum CalendarCatalog {
    /// 统计今天之后（含今天）指定天数内的传统节日、法定节日、节气
    static func upcoming(from base: Date = CalClock.today(), spanDays: Int = 400) -> [FestivalItem] {
        var items: [FestivalItem] = []
        var seen = Set<String>()
        for offset in 0...spanDays {
            let date = CalClock.addDays(base, offset)
            let info = DayCache.info(for: date)
            let hint = "\(info.lunarMonthText)\(info.lunarDayText)"

            if !info.solarTerm.isEmpty {
                let key = "节气-\(info.solarTerm)-\(info.ymd)"
                if seen.insert(key).inserted {
                    items.append(FestivalItem(name: info.solarTerm, date: date, ymd: info.ymd, kind: .solarTerm, daysAway: offset, lunarHint: hint))
                }
            }
            for f in info.lunarFestivals {
                let key = "传统-\(f)-\(info.ymd)"
                if seen.insert(key).inserted {
                    items.append(FestivalItem(name: f, date: date, ymd: info.ymd, kind: .traditional, daysAway: offset, lunarHint: hint))
                }
            }
            for f in info.solarFestivals {
                let key = "公历-\(f)-\(info.ymd)"
                if seen.insert(key).inserted {
                    items.append(FestivalItem(name: f, date: date, ymd: info.ymd, kind: .legal, daysAway: offset, lunarHint: hint))
                }
            }
            if let h = info.holiday, !h.work && h.day == h.target {
                let key = "法定-\(h.name)-\(info.ymd)"
                if seen.insert(key).inserted {
                    items.append(FestivalItem(name: h.name, date: date, ymd: info.ymd, kind: .legal, daysAway: offset, lunarHint: hint))
                }
            }
        }
        return items.sorted { $0.date < $1.date }
    }

    /// 某一年的全部二十四节气
    static func solarTerms(year: Int) -> [FestivalItem] {
        let start = CalClock.date(year: year, month: 1, day: 1)
        let days = CalClock.daysBetween(start, CalClock.date(year: year + 1, month: 1, day: 1))
        var out: [FestivalItem] = []
        for i in 0..<days {
            let date = CalClock.addDays(start, i)
            let info = DayCache.info(for: date)
            if !info.solarTerm.isEmpty {
                out.append(FestivalItem(name: info.solarTerm, date: date, ymd: info.ymd, kind: .solarTerm, daysAway: i, lunarHint: "\(info.lunarMonthText)\(info.lunarDayText)"))
            }
        }
        return out
    }

    /// 某一年内的重点节日（去重）
    static func festivals(inYear year: Int) -> [FestivalItem] {
        let start = CalClock.date(year: year, month: 1, day: 1)
        let days = CalClock.daysBetween(start, CalClock.date(year: year + 1, month: 1, day: 1))
        var out: [FestivalItem] = []
        var seen = Set<String>()
        for i in 0..<days {
            let date = CalClock.addDays(start, i)
            let info = DayCache.info(for: date)
            let hint = "\(info.lunarMonthText)\(info.lunarDayText)"
            for f in info.lunarFestivals {
                let key = "T\(f)-\(info.ymd)"
                if seen.insert(key).inserted {
                    out.append(FestivalItem(name: f, date: date, ymd: info.ymd, kind: .traditional, daysAway: i, lunarHint: hint))
                }
            }
            for f in info.solarFestivals {
                let key = "L\(f)-\(info.ymd)"
                if seen.insert(key).inserted {
                    out.append(FestivalItem(name: f, date: date, ymd: info.ymd, kind: .legal, daysAway: i, lunarHint: hint))
                }
            }
            if let h = info.holiday, !h.work && h.day == h.target {
                let key = "H\(h.name)-\(info.ymd)"
                if seen.insert(key).inserted {
                    out.append(FestivalItem(name: h.name, date: date, ymd: info.ymd, kind: .legal, daysAway: i, lunarHint: hint))
                }
            }
        }
        return out.sorted { $0.date < $1.date }
    }
}
