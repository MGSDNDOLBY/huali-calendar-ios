import SwiftUI
import UIKit

struct FestivalsView: View {
    @EnvironmentObject var state: AppState
    @EnvironmentObject var festivalStore: FestivalStore
    @Environment(\.colorScheme) private var scheme
    @Environment(\.tintColor) private var tint
    @State private var filter: FestivalItem.Kind? = nil

    private var allItems: [FestivalItem] {
        festivalStore.upcoming
    }

    private var filtered: [FestivalItem] {
        let base = allItems
        guard let f = filter else { return base }
        return base.filter { $0.matches(f) }
    }

    private var nextFestival: FestivalItem? {
        allItems.first { $0.kind != .solarTerm }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let next = nextFestival {
                    heroCard(next)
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

                if allItems.isEmpty {
                    HStack(spacing: 8) {
                        ProgressView()
                        Text("正在整理节日与节气…")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 30)
                    .frame(maxWidth: .infinity)
                } else {
                    LazyVStack(spacing: 10) {
                        ForEach(filtered) { item in
                            festivalRow(item)
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 30)
        }
        .scrollIndicators(.hidden)
    }

    private func heroCard(_ next: FestivalItem) -> some View {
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

    private func festivalRow(_ item: FestivalItem) -> some View {
        let isTerm = item.kind == .solarTerm
        let accentColor = isTerm ? HualiPalette.jade : tint
        return Button {
            state.select(item.date)
            withAnimation(.easeInOut(duration: 0.22)) {
                state.tab = .calendar
            }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } label: {
            HStack(spacing: 14) {
                VStack(spacing: 2) {
                    Text("\(item.date.dateMonth)").font(.caption2).foregroundStyle(.secondary)
                    Text("\(item.date.dateDay)")
                        .font(.system(size: 24, weight: .semibold, design: .rounded))
                        .foregroundStyle(accentColor)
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
                        .foregroundStyle(accentColor)
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(accentColor.opacity(0.13), in: Capsule())
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .hualiGlass(.regular.tint(scheme == .dark ? .clear : .white, opacity: scheme == .dark ? 0 : 0.24), in: RoundedRectangle(cornerRadius: 18))
            .contentShape(RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain)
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
