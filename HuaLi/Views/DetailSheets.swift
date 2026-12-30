import SwiftUI

// MARK: - 完整单日老黄历弹层

struct DayDetailSheet: View {
    let info: DayInfo
    @EnvironmentObject var eventStore: EventStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Environment(\.tintColor) private var tint
    @State private var showNewEvent = false
    @State private var editingEvent: CalendarEvent? = nil

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    headerCard
                    EventsSection(
                        ymd: info.ymd,
                        events: eventStore.events(on: info.ymd),
                        onAdd: { showNewEvent = true },
                        onEdit: { editingEvent = $0 }
                    )
                    AlmanacCard(info: info)
                    moreInfoCard
                }
                .padding(16)
            }
            .background(AmbientBackground())
            .navigationTitle("这一日")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
            .sheet(isPresented: $showNewEvent) {
                EventEditorSheet(ymd: info.ymd, existing: nil)
                    .environmentObject(eventStore)
            }
            .sheet(item: $editingEvent) { ev in
                EventEditorSheet(ymd: ev.ymd, existing: ev)
                    .environmentObject(eventStore)
            }
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text("\(info.year)年\(info.month)月\(info.day)日")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
                Text(info.weekdayChinese).font(.caption).foregroundStyle(.secondary)
            }
            Text(info.lunarMonthText + info.lunarDayText)
                .font(.hualiSerif(38, weight: .semibold))
                .foregroundStyle(tint)
            Text("\(info.yearGanZhi)年 \(info.monthGanZhi)月 \(info.dayGanZhi)日 · \(info.zodiac)年 · \(info.constellation)座")
                .font(.caption)
                .foregroundStyle(.secondary)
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
                    }
                }
            }
            if !info.solarTerm.isEmpty {
                Text("节气 · \(info.solarTerm)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(HualiPalette.jade)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .hualiGlass(.regular.tint(scheme == .dark ? .clear : .white, opacity: scheme == .dark ? 0 : 0.3), in: RoundedRectangle(cornerRadius: 24))
    }

    private var moreInfoCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("更多历法信息")
                .font(.subheadline.weight(.semibold))
            detailLine("黄道黑道", "\(info.tianShenType)（\(info.tianShen) · \(info.tianShenLuck)）")
            detailLine("建除十二神", info.zheng)
            detailLine("二十八宿", info.xiu)
            detailLine("星宿吉凶", info.xiuLuck)
            detailLine("日禄", info.dayLu)
            detailLine("物候", info.wuHou)
            detailLine("六曜", info.liuYao)
            if !info.shuJiu.isEmpty { detailLine("数九", info.shuJiu) }
            if !info.fu.isEmpty { detailLine("三伏", info.fu) }
            detailLine("公历", info.solar.fullString)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .hualiGlass(.regular.tint(scheme == .dark ? .clear : .white, opacity: scheme == .dark ? 0 : 0.26), in: RoundedRectangle(cornerRadius: 24))
    }

    private func detailLine(_ key: String, _ value: String) -> some View {
        HStack {
            Text(key).font(.caption).foregroundStyle(.secondary).frame(width: 88, alignment: .leading)
            Text(value.isEmpty ? "—" : value).font(.caption.weight(.medium))
            Spacer()
        }
        .padding(.vertical, 3)
    }
}

// MARK: - 记事编辑

struct ReminderAdvance: Identifiable, Hashable {
    let id: Int
    let title: String
}

struct EventEditorSheet: View {
    let ymd: String
    let existing: CalendarEvent?
    @EnvironmentObject var eventStore: EventStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Environment(\.tintColor) private var tint

    @State private var title: String
    @State private var note: String
    @State private var hasTime: Bool
    @State private var hour: Int
    @State private var minute: Int
    @State private var colorIndex: Int
    @State private var remind: Bool
    @State private var advance: Int
    @State private var permissionDenied = false

    private static let advanceOptions: [ReminderAdvance] = [
        ReminderAdvance(id: 0, title: "准点"),
        ReminderAdvance(id: 5, title: "提前 5 分钟"),
        ReminderAdvance(id: 15, title: "提前 15 分钟"),
        ReminderAdvance(id: 30, title: "提前 30 分钟"),
        ReminderAdvance(id: 60, title: "提前 1 小时"),
        ReminderAdvance(id: 180, title: "提前 3 小时"),
        ReminderAdvance(id: 1440, title: "提前 1 天")
    ]

    init(ymd: String, existing: CalendarEvent?) {
        self.ymd = ymd
        self.existing = existing
        _title = State(initialValue: existing?.title ?? "")
        _note = State(initialValue: existing?.note ?? "")
        _hasTime = State(initialValue: existing?.hour != nil)
        _hour = State(initialValue: existing?.hour ?? 12)
        _minute = State(initialValue: existing?.minute ?? 0)
        _colorIndex = State(initialValue: existing?.colorIndex ?? 0)
        _remind = State(initialValue: existing?.remind ?? true)
        _advance = State(initialValue: existing?.advanceMinutes ?? 0)
    }

    private var reminderSummary: String {
        let timeText: String
        if hasTime {
            timeText = String(format: "%02d:%02d", hour, minute)
        } else {
            timeText = "当天 09:00"
        }
        if advance == 0 {
            return "将在 \(timeText) 通过本地通知提醒你"
        }
        let label = Self.advanceOptions.first(where: { $0.id == advance })?.title ?? ""
        return "将在 \(timeText) 的\(label)提醒你"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("日期 · \(ymd)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        TextField("记事标题", text: $title)
                            .font(.hualiSerif(22, weight: .semibold))
                            .textFieldStyle(.plain)
                        Divider().opacity(0.3)
                        TextField("备注（可选）", text: $note, axis: .vertical)
                            .font(.subheadline)
                            .lineLimit(2...4)
                            .textFieldStyle(.plain)
                    }
                    .padding(16)
                    .hualiGlass(.regular.tint(scheme == .dark ? .clear : .white, opacity: scheme == .dark ? 0 : 0.28), in: RoundedRectangle(cornerRadius: 22))

                    VStack(alignment: .leading, spacing: 10) {
                        Toggle("设置具体时间", isOn: $hasTime)
                            .tint(tint)
                        if hasTime {
                            HStack {
                                Picker("时", selection: $hour) {
                                    ForEach(0..<24, id: \.self) { Text("\($0)时").tag($0) }
                                }
                                .pickerStyle(.wheel)
                                .frame(width: 110, height: 100)
                                Picker("分", selection: $minute) {
                                    ForEach(0..<12, id: \.self) { Text("\($0 * 5)分").tag($0 * 5) }
                                }
                                .pickerStyle(.wheel)
                                .frame(width: 110, height: 100)
                            }
                        }
                    }
                    .padding(16)
                    .hualiGlass(.regular.tint(scheme == .dark ? .clear : .white, opacity: scheme == .dark ? 0 : 0.28), in: RoundedRectangle(cornerRadius: 22))

                    VStack(alignment: .leading, spacing: 10) {
                        Toggle("到时间提醒我", isOn: $remind)
                            .tint(tint)
                        if remind {
                            HStack {
                                Text("提醒时间").font(.subheadline).foregroundStyle(.secondary)
                                Spacer()
                                Picker("提醒时间", selection: $advance) {
                                    ForEach(Self.advanceOptions) { opt in
                                        Text(opt.title).tag(opt.id)
                                    }
                                }
                                .pickerStyle(.menu)
                                .tint(tint)
                            }
                            Text(reminderSummary)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                            if permissionDenied {
                                Text("通知权限未开启，请到「系统设置 › 通知 › 华历」中允许通知，否则收不到提醒。")
                                    .font(.caption2)
                                    .foregroundStyle(tint)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    .padding(16)
                    .hualiGlass(.regular.tint(scheme == .dark ? .clear : .white, opacity: scheme == .dark ? 0 : 0.28), in: RoundedRectangle(cornerRadius: 22))

                    VStack(alignment: .leading, spacing: 10) {
                        Text("标记颜色").font(.subheadline.weight(.medium))
                        HStack(spacing: 14) {
                            ForEach(0..<5, id: \.self) { idx in
                                Button {
                                    colorIndex = idx
                                } label: {
                                    Circle()
                                        .fill(eventColor(idx))
                                        .frame(width: 28, height: 28)
                                        .overlay {
                                            if colorIndex == idx {
                                                Circle().stroke(.white, lineWidth: 2.5)
                                                    .shadow(radius: 2)
                                            }
                                        }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(16)
                    .hualiGlass(.regular.tint(scheme == .dark ? .clear : .white, opacity: scheme == .dark ? 0 : 0.28), in: RoundedRectangle(cornerRadius: 22))

                    if existing != nil {
                        Button(role: .destructive) {
                            if let e = existing { eventStore.delete(e.id) }
                            dismiss()
                        } label: {
                            Text("删除这条记事")
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                        }
                        .buttonStyle(GlassCapsuleStyle())
                    }
                }
                .padding(16)
            }
            .background(AmbientBackground())
            .navigationTitle(existing == nil ? "新建记事" : "编辑记事")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onChange(of: remind) { _, on in
                if on { requestNotificationPermission() }
            }
        }
    }

    private func requestNotificationPermission() {
        NotificationManager.shared.requestAuthorization { granted in
            permissionDenied = !granted
            if granted {
                eventStore.rescheduleReminders()
            }
        }
    }

    private func save() {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        var ev = existing ?? CalendarEvent(ymd: ymd, title: trimmed)
        ev.title = trimmed
        ev.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        ev.hour = hasTime ? hour : nil
        ev.minute = hasTime ? minute : nil
        ev.colorIndex = colorIndex
        ev.remind = remind
        ev.advanceMinutes = remind ? advance : 0
        eventStore.upsert(ev)
        if remind {
            NotificationManager.shared.requestAuthorization { granted in
                if granted {
                    eventStore.rescheduleReminders()
                }
            }
        }
        dismiss()
    }
}

// MARK: - 日期跳转 / 农历查公历

struct DateJumpSheet: View {
    @EnvironmentObject var state: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.tintColor) private var tint
    @Environment(\.colorScheme) private var scheme

    @State private var gregorianDate = CalClock.today()
    @State private var mode = 0 // 0=公历 1=农历
    @State private var lunarYear = CalClock.components(CalClock.today()).year ?? 2026
    @State private var lunarMonth = 1
    @State private var lunarDay = 1
    @State private var isLeapMonth = false

    private var gregorianInfo: DayInfo {
        DayCache.info(for: gregorianDate)
    }

    private var lunarMaxDay: Int {
        LunarDateConverter.dayCount(lunarYear: lunarYear, lunarMonth: lunarMonth, leap: isLeapMonth)
    }

    private var convertedLunarDate: Date? {
        LunarDateConverter.solarDate(lunarYear: lunarYear, lunarMonth: lunarMonth, lunarDay: lunarDay, leap: isLeapMonth)
    }

    private func clampLunarDay() {
        let limit = LunarDateConverter.dayCount(lunarYear: lunarYear, lunarMonth: lunarMonth, leap: isLeapMonth)
        if lunarDay > limit { lunarDay = limit }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 8) {
                        Button { mode = 0 } label: {
                            Text("公历转农历").font(.caption.weight(.semibold)).padding(.horizontal, 14).padding(.vertical, 8)
                        }
                        .buttonStyle(GlassCapsuleStyle(prominent: mode == 0))
                        Button { mode = 1 } label: {
                            Text("农历转公历").font(.caption.weight(.semibold)).padding(.horizontal, 14).padding(.vertical, 8)
                        }
                        .buttonStyle(GlassCapsuleStyle(prominent: mode == 1))
                    }

                    if mode == 0 {
                        VStack(alignment: .leading, spacing: 12) {
                            DatePicker("选择公历日期", selection: $gregorianDate,
                                       in: CalClock.date(year: 1900, month: 1, day: 1)...CalClock.date(year: 2100, month: 12, day: 31),
                                       displayedComponents: .date)
                                .datePickerStyle(.graphical)
                                .tint(tint)
                            Text("对应农历：\(gregorianInfo.lunarMonthText)\(gregorianInfo.lunarDayText) · \(gregorianInfo.yearGanZhi)年（\(gregorianInfo.zodiac)年）")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(tint)
                            Button("跳到这一天") {
                                state.select(gregorianDate)
                                dismiss()
                            }
                            .buttonStyle(GlassCapsuleStyle(prominent: true))
                        }
                        .padding(16)
                        .glassPanel(scheme: scheme)
                    } else {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("农历年份").font(.caption).foregroundStyle(.secondary)
                                Spacer()
                                Picker("年", selection: $lunarYear) {
                                    ForEach(1950...2050, id: \.self) { Text("\($0)年").tag($0) }
                                }
                                .pickerStyle(.menu)
                            }
                            HStack(spacing: 10) {
                                Picker("月", selection: $lunarMonth) {
                                    ForEach(1...12, id: \.self) { Text("\($0)月").tag($0) }
                                }
                                .pickerStyle(.menu)
                                Toggle("闰月", isOn: $isLeapMonth).tint(tint)
                            }
                            Picker("日", selection: $lunarDay) {
                                ForEach(1...lunarMaxDay, id: \.self) { Text("\($0)日").tag($0) }
                            }
                            .pickerStyle(.menu)

                            if let target = convertedLunarDate {
                                let info = DayCache.info(for: target)
                                Text("对应公历：\(info.year)年\(info.month)月\(info.day)日 · \(info.weekdayChinese)")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(tint)
                            } else {
                                Text("该农历日期不存在（当月无此闰月或只有廿九天）")
                                    .font(.caption)
                                    .foregroundStyle(tint)
                            }

                            Button("跳到这一天") {
                                if let target = convertedLunarDate {
                                    state.select(target)
                                    dismiss()
                                }
                            }
                            .buttonStyle(GlassCapsuleStyle(prominent: true))
                            .disabled(convertedLunarDate == nil)
                        }
                        .padding(16)
                        .glassPanel(scheme: scheme)
                        .onChange(of: lunarYear) { _, _ in clampLunarDay() }
                        .onChange(of: lunarMonth) { _, _ in clampLunarDay() }
                        .onChange(of: isLeapMonth) { _, _ in clampLunarDay() }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("快捷跳转").font(.subheadline.weight(.semibold))
                        HStack(spacing: 8) {
                            Button("今天") { state.goToday(); dismiss() }
                                .buttonStyle(GlassCapsuleStyle())
                            Button("今年春节") { jumpToLunarFestival("春节") }
                                .buttonStyle(GlassCapsuleStyle())
                            Button("今年中秋") { jumpToLunarFestival("中秋节") }
                                .buttonStyle(GlassCapsuleStyle())
                        }
                    }
                }
                .padding(16)
            }
            .background(AmbientBackground())
            .navigationTitle("日期查询")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    private func jumpToLunarFestival(_ name: String) {
        let y = CalClock.components(CalClock.today()).year ?? 2026
        let items = CalendarCatalog.festivals(inYear: y)
        if let hit = items.first(where: { $0.name == name }) {
            state.select(hit.date)
            dismiss()
        }
    }
}

extension View {
    func glassPanel(scheme: ColorScheme) -> some View {
        hualiGlass(.regular.tint(scheme == .dark ? .clear : .white, opacity: scheme == .dark ? 0 : 0.28), in: RoundedRectangle(cornerRadius: 22))
    }
}
