import SwiftUI
import UIKit

struct YearOverviewView: View {
    @EnvironmentObject var state: AppState
    @Environment(\.colorScheme) private var scheme
    @Environment(\.tintColor) private var tint
    @State private var year: Int = CalClock.components(CalClock.today()).year ?? 2026
    @State private var showTerms = false

    private var ganZhiText: String {
        let info = DayCache.info(for: CalClock.date(year: year, month: 6, day: 1))
        return "\(info.yearGanZhi)年 · \(info.zodiac)年"
    }

    private var terms: [FestivalItem] {
        CalendarCatalog.solarTerms(year: year)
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

                if showTerms {
                    LazyVStack(spacing: 8) {
                        ForEach(terms) { term in
                            Button {
                                state.select(term.date)
                                state.tab = .calendar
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
                                .hualiGlass(.regular.tint(scheme == .dark ? .clear : .white, opacity: scheme == .dark ? 0 : 0.24), in: RoundedRectangle(cornerRadius: 16))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                } else {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        ForEach(1...12, id: \.self) { m in
                            miniMonthCard(year: year, month: m)
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 30)
        }
    }

    private func miniMonthCard(year: Int, month: Int) -> some View {
        let days = DayCache.monthDays(year: year, month: month)
        let weekdays = ["日", "一", "二", "三", "四", "五", "六"]
        let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)
        return Button {
            state.select(CalClock.date(year: year, month: month, day: 1))
            state.tab = .calendar
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } label: {
            VStack(spacing: 6) {
                HStack {
                    Text("\(month)月").font(.hualiSerif(17, weight: .semibold))
                    Spacer()
                    if let first = days.compactMap({ $0 }).first {
                        Text(first.lunarMonthText).font(.caption2).foregroundStyle(.secondary)
                    }
                }
                HStack(spacing: 0) {
                    ForEach(weekdays, id: \.self) { w in
                        Text(w).font(.system(size: 8)).foregroundStyle(.tertiary).frame(maxWidth: .infinity)
                    }
                }
                LazyVGrid(columns: columns, spacing: 2) {
                    ForEach(days.indices, id: \.self) { i in
                        Group {
                            if let d = days[i] {
                                Text("\(d.day)")
                                    .font(.system(size: 9, weight: d.specialText != nil ? .bold : .regular))
                                    .foregroundStyle(d.specialText != nil ? tint : (d.isWeekend ? Color.secondary : Color.primary))
                                    .frame(maxWidth: .infinity, height: 15)
                                    .background {
                                        if d.isToday { Circle().fill(tint).frame(width: 15, height: 15) }
                                    }
                            } else {
                                Text(" ").font(.system(size: 9)).frame(height: 15)
                            }
                        }
                    }
                }
            }
            .padding(12)
            .hualiGlass(.regular.tint(scheme == .dark ? .clear : .white, opacity: scheme == .dark ? 0 : 0.24), in: RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain)
    }
}
