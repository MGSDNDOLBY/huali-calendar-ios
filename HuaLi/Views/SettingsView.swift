import SwiftUI
import UIKit
import UserNotifications

struct SettingsView: View {
    @EnvironmentObject var settings: SettingsStore
    @Environment(\.colorScheme) private var scheme
    @Environment(\.tintColor) private var tint
    @State private var notifStatus: UNAuthorizationStatus = .notDetermined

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

                settingsCard("记事提醒") {
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("通知权限")
                                .font(.subheadline)
                            Text(notificationStatusText)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if notifStatus == .notDetermined || notifStatus == .denied {
                            Button(notifStatus == .denied ? "去设置" : "开启") {
                                handleNotificationAction()
                            }
                            .buttonStyle(GlassCapsuleStyle(prominent: true))
                        }
                    }
                    Text("记事提醒仅在本机运行，到点通过系统通知提醒，不会写入或联动系统日历。")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 30)
        }
        .scrollIndicators(.hidden)
        .task {
            refreshNotificationStatus()
        }
    }

    private var notificationStatusText: String {
        switch notifStatus {
        case .authorized, .provisional, .ephemeral:
            return "已开启，记事会按时通知提醒"
        case .denied:
            return "已关闭，点击前往系统设置开启"
        case .notDetermined:
            return "尚未开启，点击授权后即可收到提醒"
        @unknown default:
            return "未知状态"
        }
    }

    private func refreshNotificationStatus() {
        NotificationManager.shared.authorizationStatus { status in
            notifStatus = status
        }
    }

    private func handleNotificationAction() {
        if notifStatus == .denied {
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
        } else {
            NotificationManager.shared.requestAuthorization { _ in
                refreshNotificationStatus()
            }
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
