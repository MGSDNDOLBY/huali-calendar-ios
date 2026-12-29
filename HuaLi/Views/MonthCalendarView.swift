import SwiftUI
import UIKit

// MARK: - 选中日主卡片（Awe 风格玻璃 Hero）

struct SelectedDayHeroCard: View {
    let info: DayInfo
    let events: [CalendarEvent]
    @Environment(\.colorScheme) private var scheme
    @Environment(\.tintColor) private var tint
    var onTapDetail: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text("\(info.year)年\(info.month)月\(info.day)日")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                        if let h = info.holidayName {
                            Text(info.isAdjustmentWorkday ? "调休上班" : "休 · \(h)")
                                .font(.caption2.weight(.semibold))
                                .padding(.horizontal, 7).padding(.vertical, 3)
                                .background(tint.opacity(0.16), in: Capsule())
                                .foregroundStyle(tint)
                        }
                    }
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text("\(info.day)")
                            .font(.system(size: 54, weight: .light, design: .rounded))
                            .foregroundStyle(.primary)
                            .minimumScaleFactor(0.7)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(info.lunarMonthText + info.lunarDayText)
                                .font(.hualiSerif(23, weight: .semibold))
                                .foregroundStyle(tint)
                            Text("\(info.yearGanZhi)年 · \(info.zodiac)年 · \(info.weekdayChinese)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                Spacer(minLength: 4)
                Button(action: onTapDetail) {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .frame(width: 30, height: 30)
                }
                .buttonStyle(GlassCapsuleStyle())
            }

            if !info.allFestivalLabels.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(info.allFestivalLabels, id: \.self) { label in
                            Text(label)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10).padding(.vertical, 5)
                                .background(tint, in: Capsule())
                        }
                        if !info.solarTerm.isEmpty && !info.allFestivalLabels.contains(info.solarTerm) {
                            Text(info.solarTerm)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(HualiPalette.jade)
                                .padding(.horizontal, 10).padding(.vertical, 5)
                                .background(HualiPalette.jade.opacity(0.15), in: Capsule())
                        }
                    }
                }
            }

            Divider().opacity(0.35)

            HStack(spacing: 10) {
                AlmanacPill(title: "宜", text: info.yi.prefix(3).joined(separator: " · ") , isGood: true)
                AlmanacPill(title: "忌", text: info.ji.prefix(3).joined(separator: " · "), isGood: false)
            }

            if !events.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(events.prefix(2)) { ev in
                        HStack(spacing: 7) {
                            Circle().fill(eventColor(ev.colorIndex)).frame(width: 6, height: 6)
                            Text(ev.timeText).font(.caption2).foregroundStyle(.secondary)
                            Text(ev.title).font(.caption.weight(.medium)).lineLimit(1)
                        }
                    }
                }
            }
        }
        .padding(16)
        .hualiGlass(.regular.tint(scheme == .dark ? .clear : .white, opacity: scheme == .dark ? 0 : 0.28), in: RoundedRectangle(cornerRadius: 24))
    }
}

private struct AlmanacPill: View {
    let title: String
    let text: String
    let isGood: Bool
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        HStack(spacing: 6) {
            Text(title)
                .font(.caption2.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 20, height: 20)
                .background(isGood ? HualiPalette.jade : HualiPalette.vermilion, in: Circle())
            Text(text.isEmpty ? "—" : text)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 5)
    }
}

// MARK: - 月历卡片

struct MonthCalendarCard: View {
    let year: Int
    let month: Int
    let selectedDate: Date
    let settings: SettingsStore
    let eventStore: EventStore
    var onSelect: (Date) -> Void
    var onShiftMonth: (Int) -> Void

    private let weekdays = ["日", "一", "二", "三", "四", "五", "六"]
    @Environment(\.colorScheme) private var scheme
    @Environment(\.tintColor) private var tint

    private var cells: [DayInfo?] {
        DayCache.monthDays(year: year, month: month)
    }

    private var monthLunarYear: DayInfo {
        DayCache.info(for: CalClock.date(year: year, month: month, day: 1))
    }

    private var gridColumns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 2), count: 7)
    }

    var body: some View {
        VStack(spacing: 10) {
            // 月份导航
            HStack(spacing: 8) {
                Button {
                    onShiftMonth(-1)
                } label: {
                    Image(systemName: "chevron.left").font(.system(size: 14, weight: .semibold))
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(GlassCapsuleStyle())

                VStack(spacing: 1) {
                    Text("\(year)年 \(month)月")
                        .font(.hualiSerif(20, weight: .semibold))
                    Text("\(monthLunarYear.yearGanZhi)年 · \(monthLunarYear.zodiac)年")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)

                Button {
                    onShiftMonth(1)
                } label: {
                    Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold))
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(GlassCapsuleStyle())
            }

            HStack(spacing: 0) {
                ForEach(weekdays, id: \.self) { w in
                    Text(w)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(w == "日" || w == "六" ? tint : .secondary)
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: gridColumns, spacing: 4) {
                ForEach(cells.indices, id: \.self) { idx in
                    if let info = cells[idx] {
                        dayCell(info)
                    } else {
                        Color.clear.frame(height: 50)
                    }
                }
            }
        }
        .padding(14)
        .hualiGlass(.regular.tint(scheme == .dark ? .clear : .white, opacity: scheme == .dark ? 0 : 0.26), in: RoundedRectangle(cornerRadius: 24))
        .gesture(
            DragGesture(minimumDistance: 36)
                .onEnded { value in
                    if value.translation.width < -48 { onShiftMonth(1) }
                    else if value.translation.width > 48 { onShiftMonth(-1) }
                }
        )
    }

    @ViewBuilder
    private func dayCell(_ info: DayInfo) -> some View {
        let isSelected = CalClock.ymd(info.date) == CalClock.ymd(selectedDate)
        let isToday = info.isToday
        let weekendTint = settings.showWeekendTint && info.isWeekend

        Button {
            onSelect(info.date)
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } label: {
            ZStack(alignment: .topTrailing) {
                VStack(spacing: 2) {
                    Text("\(info.day)")
                        .font(.system(size: 17, weight: isSelected || isToday ? .bold : .regular, design: .rounded))
                        .foregroundStyle(isToday ? Color.white : (weekendTint ? tint : Color.primary))
                        .frame(width: 30, height: 30)
                        .background {
                            if isToday {
                                Circle().fill(tint)
                            } else if isSelected {
                                Circle().fill(tint.opacity(0.16))
                            }
                        }

                    if settings.showSpecial, let special = info.specialText {
                        Text(special)
                            .font(.system(size: 9, weight: .semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .foregroundStyle(specialColor(special))
                            .frame(maxWidth: .infinity)
                    } else if settings.showLunar {
                        Text(info.lunarCellText)
                            .font(.system(size: 10))
                            .lineLimit(1)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity)
                    } else {
                        Text(" ").font(.system(size: 10))
                    }

                    if eventStore.hasEvents(on: info.ymd) {
                        Circle().fill(tint).frame(width: 3, height: 3)
                    } else {
                        Text(" ").font(.system(size: 3))
                    }
                }
                .padding(.vertical, 4)
                .frame(maxWidth: .infinity, minHeight: 54)

                if settings.showHolidayBadge, let h = info.holidayName {
                    Text(info.isAdjustmentWorkday ? "班" : "休")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(info.isAdjustmentWorkday ? Color.secondary : Color.white)
                        .background(info.isAdjustmentWorkday ? Color.gray.opacity(0.22) : tint, in: Capsule())
                        .padding(.top, 1)
                }
            }
            .overlay {
                if isSelected && !isToday {
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(tint.opacity(0.5), lineWidth: 1)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func specialColor(_ text: String) -> Color {
        if ["春节", "除夕", "元宵", "国庆", "中秋节", "元旦"].contains(where: { text.contains($0) }) {
            return tint
        }
        return HualiPalette.jade
    }
}

// MARK: - Awe 风格横向卡片墙（即将到来的节气与节日）

struct UpcomingCardWall: View {
    let items: [FestivalItem]
    var onSelect: (FestivalItem) -> Void
    @Environment(\.colorScheme) private var scheme
    @Environment(\.tintColor) private var tint

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("将至")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text("节气与节日")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 4)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(items.prefix(12)) { item in
                        Button {
                            onSelect(item)
                        } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(item.kind.rawValue)
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(item.kind == .solarTerm ? HualiPalette.jade : tint)
                                    Spacer()
                                    if item.daysAway == 0 {
                                        Text("今天")
                                            .font(.caption2.weight(.bold))
                                            .foregroundStyle(.white)
                                            .padding(.horizontal, 7).padding(.vertical, 2)
                                            .background(tint, in: Capsule())
                                    } else {
                                        Text("\(item.daysAway)天后")
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                Text(item.name)
                                    .font(.hualiSerif(22, weight: .semibold))
                                    .foregroundStyle(.primary)
                                Text("\(item.ymd) · \(item.lunarHint)")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(14)
                            .frame(width: 172, alignment: .leading)
                            .hualiGlass(.regular.tint(scheme == .dark ? .clear : .white, opacity: scheme == .dark ? 0 : 0.26), in: RoundedRectangle(cornerRadius: 20))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 2)
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)
        }
    }
}

// MARK: - 老黄历详情卡片

struct AlmanacCard: View {
    let info: DayInfo
    @Environment(\.colorScheme) private var scheme
    @Environment(\.tintColor) private var tint

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("老黄历", systemImage: "scroll.text")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text("\(info.tianShenType) · \(info.tianShenLuck)")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(info.tianShenType == "黄道" ? HualiPalette.jade : tint)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background((info.tianShenType == "黄道" ? HualiPalette.jade : tint).opacity(0.14), in: Capsule())
            }

            YiJiRow(title: "宜", items: info.yi, good: true)
            YiJiRow(title: "忌", items: info.ji, good: false)

            Divider().opacity(0.3)

            let grid: [(String, String)] = [
                ("干支", "\(info.yearGanZhi)年 \(info.monthGanZhi)月 \(info.dayGanZhi)日"),
                ("纳音", info.naYin),
                ("冲煞", info.chongDesc),
                ("星宿", info.xiu),
                ("财神", info.positionCai),
                ("喜神", info.positionXi),
                ("福神", info.positionFu),
                ("胎神", info.positionTai),
                ("彭祖", [info.pengZuGan, info.pengZuZhi].filter { !$0.isEmpty }.joined(separator: "；")),
                ("物候", info.wuHou),
                ("六曜", info.liuYao),
                ("值神", info.tianShen)
            ]
            LazyVGrid(columns: [GridItem(.flexible(), alignment: .leading), GridItem(.flexible(), alignment: .leading)], spacing: 10) {
                ForEach(grid, id: \.0) { key, value in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(key).font(.caption2).foregroundStyle(.secondary)
                        Text(value.isEmpty ? "—" : value)
                            .font(.caption)
                            .fontWeight(.medium)
                            .lineLimit(2)
                    }
                }
            }

            if !info.jiShen.isEmpty || !info.xiongSha.isEmpty {
                Text("吉神：\(info.jiShen.joined(separator: " "))")
                    .font(.caption2).foregroundStyle(HualiPalette.jade)
                Text("凶煞：\(info.xiongSha.joined(separator: " "))")
                    .font(.caption2).foregroundStyle(tint)
            }
            if !info.shuJiu.isEmpty || !info.fu.isEmpty {
                Text([info.shuJiu, info.fu].filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .hualiGlass(.regular.tint(scheme == .dark ? .clear : .white, opacity: scheme == .dark ? 0 : 0.26), in: RoundedRectangle(cornerRadius: 24))
    }
}

private struct YiJiRow: View {
    let title: String
    let items: [String]
    let good: Bool
    @Environment(\.tintColor) private var tint

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Text(title)
                .font(.caption2.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 20, height: 20)
                .background(good ? HualiPalette.jade : tint, in: Circle())
            Text(items.isEmpty ? "无" : items.joined(separator: " · "))
                .font(.caption)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - 日程卡片与编辑

struct EventsSection: View {
    let ymd: String
    let events: [CalendarEvent]
    var onAdd: () -> Void
    var onEdit: (CalendarEvent) -> Void
    @Environment(\.colorScheme) private var scheme
    @Environment(\.tintColor) private var tint

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("这一天的记事", systemImage: "note.text")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Button(action: onAdd) {
                    Label("添加", systemImage: "plus")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10).padding(.vertical, 5)
                }
                .buttonStyle(GlassCapsuleStyle())
            }

            if events.isEmpty {
                Text("还没有记事，点右上角添加一条吧")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 6)
            } else {
                ForEach(events) { ev in
                    Button { onEdit(ev) } label: {
                        HStack(spacing: 10) {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(eventColor(ev.colorIndex))
                                .frame(width: 4, height: 28)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(ev.title).font(.subheadline.weight(.medium)).foregroundStyle(.primary)
                                if !ev.note.isEmpty {
                                    Text(ev.note).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                                }
                            }
                            Spacer()
                            Text(ev.timeText).font(.caption2).foregroundStyle(.secondary)
                            Image(systemName: "chevron.right").font(.caption2).foregroundStyle(.tertiary)
                        }
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .hualiGlass(.regular.tint(scheme == .dark ? .clear : .white, opacity: scheme == .dark ? 0 : 0.26), in: RoundedRectangle(cornerRadius: 24))
    }
}

func eventColor(_ index: Int) -> Color {
    let colors = [
        HualiPalette.vermilion, HualiPalette.jade, HualiPalette.gold,
        Color(red: 0.30, green: 0.48, blue: 0.78), Color(red: 0.62, green: 0.38, blue: 0.72)
    ]
    return colors[abs(index) % colors.count]
}

extension DayInfo {
    var weekdayChinese: String {
        ["星期日", "星期一", "星期二", "星期三", "星期四", "星期五", "星期六"][max(0, min(6, weekday))]
    }
}
