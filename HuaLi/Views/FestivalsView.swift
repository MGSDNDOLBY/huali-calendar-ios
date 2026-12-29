import SwiftUI
import UIKit

struct FestivalsView: View {
    @EnvironmentObject var state: AppState
    @Environment(\.colorScheme) private var scheme
    @Environment(\.tintColor) private var tint
    @State private var filter: FestivalItem.Kind? = nil

    private var allItems: [FestivalItem] {
        CalendarCatalog.upcoming(spanDays: 400)
    }

    private var filtered: [FestivalItem] {
        let base = allItems
        if let f = filter { return base.filter { $0.kind == f } }
        return base
    }

    private var nextFestival: FestivalItem? {
        allItems.first { $0.kind != .solarTerm }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let next = nextFestival {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("距离 \(next.name)")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(next.daysAway == 0 ? "就是今天" : "\(next.daysAway)")
                                .font(.system(size: 48, weight: .light, design: .rounded))
                                .foregroundStyle(tint)
                            if next.daysAway != 0 {
                                Text("天").font(.hualiSerif(20)).foregroundStyle(.secondary)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text(next.ymd).font(.subheadline.weight(.medium))
                                Text("农历\(next.lunarHint) · \(next.date.weekdayText)")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(18)
                    .hualiGlass(.regular.tint(scheme == .dark ? .clear : .white, opacity: scheme == .dark ? 0 : 0.3), in: RoundedRectangle(cornerRadius: 24))
                }

                // Awe 风格顶部分段胶囊
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        filterChip("全部", isSelected: filter == nil) { filter = nil }
                        filterChip("传统节日", isSelected: filter == .traditional) { filter = .traditional }
                        filterChip("法定节日", isSelected: filter == .legal) { filter = .legal }
                        filterChip("二十四节气", isSelected: filter == .solarTerm) { filter = .solarTerm }
                    }
                }

                LazyVStack(spacing: 10) {
                    ForEach(filtered) { item in
                        Button {
                            state.select(item.date)
                            state.tab = .calendar
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        } label: {
                            HStack(spacing: 14) {
                                VStack(spacing: 2) {
                                    Text("\(item.date.dateMonth)").font(.caption2).foregroundStyle(.secondary)
                                    Text("\(item.date.dateDay)")
                                        .font(.system(size: 24, weight: .semibold, design: .rounded))
                                        .foregroundStyle(item.kind == .solarTerm ? HualiPalette.jade : tint)
                                }
                                .frame(width: 50)

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(item.name)
                                        .font(.hualiSerif(19, weight: .semibold))
                                    Text("\(item.ymd) · 农历\(item.lunarHint)")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 4) {
                                    Text(item.kind.rawValue)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                    Text(item.daysAway == 0 ? "今天" : "\(item.daysAway)天后")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(item.kind == .solarTerm ? HualiPalette.jade : tint)
                                        .padding(.horizontal, 8).padding(.vertical, 3)
                                        .background((item.kind == .solarTerm ? HualiPalette.jade : tint).opacity(0.13), in: Capsule())
                                }
                            }
                            .padding(14)
                            .hualiGlass(.regular.tint(scheme == .dark ? .clear : .white, opacity: scheme == .dark ? 0 : 0.24), in: RoundedRectangle(cornerRadius: 18))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 30)
        }
    }

    private func filterChip(_ title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 14).padding(.vertical, 8)
        }
        .buttonStyle(GlassCapsuleStyle(prominent: isSelected))
    }
}

extension Date {
    var weekdayText: String {
        ["周日", "周一", "周二", "周三", "周四", "周五", "周六"][max(0, min(6, (CalClock.components(self).weekday ?? 1) - 1))]
    }
    var dateMonth: Int { CalClock.components(self).month ?? 1 }
    var dateDay: Int { CalClock.components(self).day ?? 1 }
}
