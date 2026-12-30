import SwiftUI
import UIKit

struct YearOverviewView: View {
    @EnvironmentObject var state: AppState
    @Environment(\.colorScheme) private var scheme
    @Environment(\.tintColor) private var tint
    @State private var year: Int = CalClock.components(CalClock.today()).year ?? 2026
    @State private var showTerms = false
    @State private var months: [Int: [DayBrief?]] = [:]
    @State private var terms: [FestivalItem] = []
    @State private var loading = true

    private var ganZhiText: String {
        let info = DayCache.brief(for: CalClock.date(year: year, month: 6, day: 1))
        return "\(info.yearGanZhi)年 · \(info.zodiac)年"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Button { year -= 1 } label: {
                        Image(systemName: "chevron.left").font(.system(size: 14, weight: .semibold)).frame(width: 34, height: 34)
                    }
                    .buttonStyle(GlassCapsuleStyle())
                    Spacer()
                    VStack(spacing: 2) {
                        Text("\(year)年").font(.hualiSerif(24, weight: .semibold))
                        Text(ganZhiText).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button { year += 1 } label: {
                        Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).frame(width: 34, height: 34)
                    }
                    .buttonStyle(GlassCapsuleStyle())
                }

                HStack(spacing: 8) {
                    Button {
                        withAnimation { showTerms = false }
                    } label: {
                        Text("十二月").font(.caption.weight(.semibold)).padding(.horizontal, 14).padding(.vertical, 7)
                    }
                    .buttonStyle(GlassCapsuleStyle(prominent: !showTerms))
                    Button {
                        withAnimation { showTerms = true }
                    } label: {
                        Text("二十四节气").font(.caption.weight(.semibold)).padding(.horizontal, 14).padding(.vertical, 7)
                    }
                    .buttonStyle(GlassCapsuleStyle(prominent: showTerms))
                    Spacer()
                }

                if loading {
                    HStack(spacing: 8) {
                        ProgressView()
                        Text("正在排版全年历法…")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 40)
                    .frame(maxWidth: .infinity)
                } else if showTerms {
                    LazyVStack(spacing: 8) {
                        ForEach(terms) { term in
                            solarTermRow(term)
                        }
                    }
                } else {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        ForEach(1...12, id: \.self) { m in
                            MiniMonthCard(year: year, month: m, days: months[m] ?? []) {
                                state.select(CalClock.date(year: year, month: m, day: 1))
                                withAnimation(.easeInOut(duration: 0.22)) {
                                    state.tab = .calendar
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 30)
        }
        .scrollIndicators(.hidden)
        .task(id: year) {
            await loadYear()
        }
    }

    private func loadYear() async {
        let y = year
        loading = true
        let result = await Task.detached(priority: .userInitiated) { () -> ([Int: [DayBrief?]], [FestivalItem]) in
            var m: [Int: [DayBrief?]] = [:]
            for month in 1...12 {
                m[month] = DayCache.monthDays(year: y, month: month)
            }
            let t = CalendarCatalog.solarTerms(year: y)
            return (m, t)
        }.value
        if y == year {
            months = result.0
            terms = result.1
            loading = false
        }
    }

    private func solarTermRow(_ term: FestivalItem) -> some View {
        Button {
            state.select(term.date)
            withAnimation(.easeInOut(duration: 0.22)) {
                state.tab = .calendar
            }
        } label: {
            HStack {
                Text(term.name)
                    .font(.hualiSerif(18, weight: .semibold))
                    .foregroundStyle(HualiPalette.jade)
                    .frame(width: 70, alignment: .leading)
                Text(term.ymd)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("农历\(term.lunarHint)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .padding(13)
            .glassPanel(scheme: scheme)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 迷你月历卡片

private struct MiniMonthCard: View {
    let year: Int
    let month: Int
    let days: [DayBrief?]
    let onTap: () -> Void
    @Environment(\.colorScheme) private var scheme
    @Environment(\.tintColor) private var tint

    private let weekdays = ["日", "一", "二", "三", "四", "五", "六"]
    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)
    }

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 6) {
                headerRow
                weekdayRow
                LazyVGrid(columns: columns, spacing: 2) {
                    ForEach(days.indices, id: \.self) { idx in
                        MiniDayCell(info: days[idx])
                    }
                }
            }
            .padding(12)
            .glassPanel(scheme: scheme)
        }
        .buttonStyle(.plain)
    }

    private var headerRow: some View {
        HStack {
            Text("\(month)月").font(.hualiSerif(17, weight: .semibold))
            Spacer()
            if let first = days.compactMap({ $0 }).first {
                Text(first.lunarMonthText).font(.caption2).foregroundStyle(.secondary)
            }
        }
    }

    private var weekdayRow: some View {
        HStack(spacing: 0) {
            ForEach(weekdays, id: \.self) { w in
                Text(w)
                    .font(.system(size: 8))
                    .foregroundStyle(.tertiary)
                    .frame(maxWidth: .infinity)
            }
        }
    }
}

private struct MiniDayCell: View {
    let info: DayBrief?
    @Environment(\.tintColor) private var tint

    var body: some View {
        if let d = info {
            Text("\(d.day)")
                .font(.system(size: 9, weight: d.specialText != nil ? .bold : .regular))
                .foregroundStyle(foregroundColor(d))
                .frame(height: 15)
                .frame(maxWidth: .infinity)
                .background {
                    if d.isToday {
                        Circle().fill(tint).frame(width: 15, height: 15)
                    }
                }
        } else {
            Text(" ")
                .font(.system(size: 9))
                .frame(height: 15)
                .frame(maxWidth: .infinity)
        }
    }

    private func foregroundColor(_ d: DayBrief) -> Color {
        if d.isToday { return .white }
        if d.specialText != nil { return tint }
        return d.isWeekend ? Color.secondary : Color.primary
    }
}
