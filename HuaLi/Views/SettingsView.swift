import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var settings: SettingsStore
    @EnvironmentObject var eventStore: EventStore
    @Environment(\.colorScheme) private var scheme
    @Environment(\.tintColor) private var tint

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("华历")
                        .font(.hualiSerif(28, weight: .semibold))
                    Text("中国人的日历 · 农历、节气、老黄历")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 4)

                settingsCard("显示") {
                    ToggleRow(title: "月历显示农历", subtitle: "初一显示月份，其余显示初一至三十", isOn: $settings.showLunar)
                    ToggleRow(title: "优先显示节日 / 节气", subtitle: "替代当日农历文案", isOn: $settings.showSpecial)
                    ToggleRow(title: "显示休 / 班标记", subtitle: "来自中国法定节假日与调休安排", isOn: $settings.showHolidayBadge)
                    ToggleRow(title: "周末柔和着色", subtitle: "周六、周日以主题色显示", isOn: $settings.showWeekendTint)
                    ToggleRow(title: "显示老黄历详情", subtitle: "宜忌、干支、冲煞、吉神方位", isOn: $settings.showAlmanac)
                }

                settingsCard("外观") {
                    HStack(spacing: 8) {
                        ForEach(AppearanceMode.allCases) { mode in
                            Button {
                                settings.appearance = mode
                            } label: {
                                Text(mode.rawValue)
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 12).padding(.vertical, 8)
                            }
                            .buttonStyle(GlassCapsuleStyle(prominent: settings.appearance == mode))
                        }
                    }
                }

                settingsCard("数据") {
                    HStack {
                        Text("本地记事数量")
                            .font(.subheadline)
                        Spacer()
                        Text("\(eventStore.events.count) 条")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("农历算法")
                            .font(.subheadline)
                        Spacer()
                        Text("LunarSwift")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Text("农历、二十四节气、干支生肖与法定节假日数据来自开源项目 6tail/lunar-swift（MIT License），完全离线计算，无需联网。")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Text("华历 1.0.0 · 未签名版，可自行签名安装")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 30)
        }
    }

    private func settingsCard<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .hualiGlass(.regular.tint(scheme == .dark ? .clear : .white, opacity: scheme == .dark ? 0 : 0.26), in: RoundedRectangle(cornerRadius: 22))
    }
}

private struct ToggleRow: View {
    let title: String
    let subtitle: String
    @Binding var isOn: Bool

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline)
                Text(subtitle).font(.caption2).foregroundStyle(.secondary)
            }
            Spacer()
            Toggle("", isOn: $isOn)
                .labelsHidden()
                .tint(.red)
        }
    }
}
