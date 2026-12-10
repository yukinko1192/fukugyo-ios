import SwiftUI
import Charts

private let navy = Color(red: 0.06, green: 0.16, blue: 0.29)
private let accent = Color(red: 0.31, green: 0.66, blue: 0.84)

// MARK: - 記録

struct RecordView: View {
    @EnvironmentObject var store: IncomeStore
    @State private var date = Date()
    @State private var source = "note"
    @State private var amountText = ""
    @State private var memo = ""
    @State private var editing: IncomeRecord?

    var body: some View {
        List {
            Section("収入を記録") {
                DatePicker("日付", selection: $date, displayedComponents: .date)
                Picker("媒体", selection: $source) {
                    ForEach(store.settings.sources, id: \.self) { s in
                        Text(s).tag(s)
                    }
                }
                HStack {
                    Text("金額（手取り）")
                    Spacer()
                    TextField("0", text: $amountText)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: 120)
                    Text("円")
                }
                TextField("メモ（任意）", text: $memo)
                Button("記録する") { addRecord() }
                    .disabled((Int(amountText) ?? 0) <= 0)
            }
            Section("最近の記録") {
                if store.records.isEmpty {
                    Text("まだ記録がありません").foregroundStyle(.secondary)
                }
                ForEach(store.records.sorted { $0.date > $1.date }.prefix(30)) { r in
                    Button { editing = r } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(r.source).font(.subheadline.weight(.medium))
                                Text(r.date, format: .dateTime.year().month().day())
                                    .font(.caption).foregroundStyle(.secondary)
                                if !r.memo.isEmpty {
                                    Text(r.memo).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            Text(r.amount.yen).font(.subheadline.weight(.semibold))
                        }
                        .foregroundStyle(.primary)
                    }
                }
                .onDelete { offsets in
                    let sorted = store.records.sorted { $0.date > $1.date }
                    for i in offsets {
                        if let idx = store.records.firstIndex(where: { $0.id == sorted[i].id }) {
                            store.records.remove(at: idx)
                        }
                    }
                }
            }
        }
        .navigationTitle("副業支援帳")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { if !store.settings.sources.contains(source) { source = store.settings.sources.first ?? "その他" } }
        .sheet(item: $editing) { r in
            RecordEditView(record: r)
        }
    }

    private func addRecord() {
        guard let amount = Int(amountText), amount > 0 else { return }
        store.records.append(IncomeRecord(date: date, source: source, amount: amount, memo: memo))
        amountText = ""
        memo = ""
    }
}

struct RecordEditView: View {
    @EnvironmentObject var store: IncomeStore
    @Environment(\.dismiss) var dismiss
    let record: IncomeRecord
    @State private var date: Date
    @State private var source: String
    @State private var amountText: String
    @State private var memo: String

    init(record: IncomeRecord) {
        self.record = record
        _date = State(initialValue: record.date)
        _source = State(initialValue: record.source)
        _amountText = State(initialValue: String(record.amount))
        _memo = State(initialValue: record.memo)
    }

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("日付", selection: $date, displayedComponents: .date)
                Picker("媒体", selection: $source) {
                    ForEach(store.settings.sources, id: \.self) { s in
                        Text(s).tag(s)
                    }
                }
                HStack {
                    Text("金額（手取り）")
                    Spacer()
                    TextField("0", text: $amountText)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: 120)
                    Text("円")
                }
                TextField("メモ（任意）", text: $memo)
                Section {
                    Button("削除する", role: .destructive) {
                        store.records.removeAll { $0.id == record.id }
                        dismiss()
                    }
                }
            }
            .navigationTitle("記録の編集")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        if let i = store.records.firstIndex(where: { $0.id == record.id }) {
                            store.records[i].date = date
                            store.records[i].source = source
                            store.records[i].amount = Int(amountText) ?? record.amount
                            store.records[i].memo = memo
                        }
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - カレンダー

struct CalendarView: View {
    @EnvironmentObject var store: IncomeStore
    @State private var month = Date()
    @State private var selectedDay = Date()
    private let cal = Calendar(identifier: .gregorian)

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Button { moveMonth(-1) } label: { Image(systemName: "chevron.left").font(.title3) }
                Spacer()
                Text(month, format: .dateTime.year().month()).font(.title2.bold())
                Spacer()
                Button { moveMonth(1) } label: { Image(systemName: "chevron.right").font(.title3) }
            }
            .padding(.horizontal)
            let days = daysInGrid()
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 6) {
                ForEach(["日", "月", "火", "水", "木", "金", "土"], id: \.self) { w in
                    Text(w).font(.subheadline).foregroundStyle(.secondary)
                }
                ForEach(days, id: \.self) { day in
                    let inMonth = cal.isDate(day, equalTo: month, toGranularity: .month)
                    let total = store.total(onDay: day, calendar: cal)
                    Button { selectedDay = day } label: {
                        VStack(spacing: 1) {
                            Text("\(cal.component(.day, from: day))")
                                .font(.title3)
                            Text(total > 0 ? "\(total)" : " ")
                                .font(.system(size: 10))
                                .foregroundStyle(accent)
                        }
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(cal.isDate(day, inSameDayAs: selectedDay) ? accent.opacity(0.25) : Color.clear)
                        )
                        .opacity(inMonth ? 1 : 0.3)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)
            Divider()
            List {
                Section {
                    let dayRecords = store.records(onDay: selectedDay, calendar: cal)
                    if dayRecords.isEmpty {
                        Text("記録なし").foregroundStyle(.secondary)
                    }
                    ForEach(dayRecords) { r in
                        HStack {
                            Text(r.source)
                            if !r.memo.isEmpty {
                                Text(r.memo).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(r.amount.yen)
                        }
                    }
                } header: {
                    Text(selectedDay, format: .dateTime.year().month().day())
                        .font(.headline)
                        .textCase(nil)
                }
            }
            .listStyle(.plain)
        }
        .padding(.top, 8)
    }

    private func moveMonth(_ delta: Int) {
        if let m = cal.date(byAdding: .month, value: delta, to: month) { month = m }
    }

    private func daysInGrid() -> [Date] {
        guard let first = cal.date(from: cal.dateComponents([.year, .month], from: month)),
              let range = cal.range(of: .day, in: .month, for: month) else { return [] }
        let weekday = cal.component(.weekday, from: first) // 1=日曜
        let start = cal.date(byAdding: .day, value: -(weekday - 1), to: first) ?? first
        return (0..<42).compactMap { cal.date(byAdding: .day, value: $0, to: start) }
            .filter { _ in true }
            .prefix(range.count + (weekday - 1) <= 35 ? 35 : 42).map { $0 }
    }
}

// MARK: - グラフ

struct GraphView: View {
    @EnvironmentObject var store: IncomeStore

    var body: some View {
        List {
            Section("累計の推移") {
                let data = store.cumulativeByDay
                if data.count >= 2 {
                    Chart {
                        ForEach(data, id: \.day) { p in
                            LineMark(x: .value("日", p.day), y: .value("累計", p.cumulative))
                                .foregroundStyle(accent)
                            AreaMark(x: .value("日", p.day), y: .value("累計", p.cumulative))
                                .foregroundStyle(accent.opacity(0.15))
                        }
                        if store.settings.goalAmount > 0 {
                            RuleMark(y: .value("目標", store.settings.goalAmount))
                                .foregroundStyle(.orange)
                                .lineStyle(StrokeStyle(dash: [6, 4]))
                                .annotation(position: .top, alignment: .trailing) {
                                    Text("目標 \(store.settings.goalAmount.yen)")
                                        .font(.caption2).foregroundStyle(.orange)
                                }
                        }
                    }
                    .frame(height: 200)
                } else {
                    Text("記録が2日分たまると表示されます").foregroundStyle(.secondary)
                }
            }
            Section("月別の収入") {
                let monthly = store.monthlyTotals
                if !monthly.isEmpty {
                    Chart(monthly, id: \.month) { m in
                        BarMark(x: .value("月", m.month, unit: .month), y: .value("金額", m.total))
                            .foregroundStyle(navy)
                    }
                    .frame(height: 180)
                } else {
                    Text("まだ記録がありません").foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("グラフ")
    }
}

// MARK: - 集計

struct SummaryView: View {
    @EnvironmentObject var store: IncomeStore

    var body: some View {
        List {
            Section("合計") {
                HStack { Text("累計（手取り）"); Spacer(); Text(store.total.yen).bold() }
                HStack { Text("今月"); Spacer(); Text(store.total(inMonthOf: Date()).yen) }
                HStack { Text("記録の件数"); Spacer(); Text("\(store.records.count)件") }
            }
            Section("媒体別") {
                if store.totalsBySource.isEmpty {
                    Text("まだ記録がありません").foregroundStyle(.secondary)
                }
                ForEach(store.totalsBySource, id: \.source) { item in
                    HStack {
                        Text(item.source)
                        Spacer()
                        Text(item.total.yen)
                    }
                }
            }
            Section("月別") {
                ForEach(store.monthlyTotals.reversed(), id: \.month) { m in
                    HStack {
                        Text(m.month, format: .dateTime.year().month())
                        Spacer()
                        Text(m.total.yen)
                    }
                }
            }
        }
        .navigationTitle("集計")
    }
}

// MARK: - 目標

struct GoalView: View {
    @EnvironmentObject var store: IncomeStore
    @State private var goalText = ""
    @State private var useDeadline = false
    @State private var deadline = Date()
    @State private var newSource = ""

    var body: some View {
        Form {
            Section("目標") {
                HStack {
                    Text("目標金額")
                    Spacer()
                    TextField("0", text: $goalText)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: 120)
                    Text("円")
                }
                .onChange(of: goalText) { _, v in
                    if let n = Int(v) { store.settings.goalAmount = n }
                }
                Toggle("期限を決める", isOn: $useDeadline)
                    .onChange(of: useDeadline) { _, v in
                        store.settings.goalDeadline = v ? deadline : nil
                    }
                if useDeadline {
                    DatePicker("期限", selection: $deadline, displayedComponents: .date)
                        .onChange(of: deadline) { _, v in
                            if useDeadline { store.settings.goalDeadline = v }
                        }
                }
            }
            Section("進み具合") {
                let goal = store.settings.goalAmount
                let total = store.total
                if goal > 0 {
                    ProgressView(value: min(Double(total) / Double(goal), 1.0))
                        .tint(accent)
                    HStack { Text("達成率"); Spacer(); Text(String(format: "%.1f%%", Double(total) / Double(goal) * 100)) }
                    HStack { Text("あと"); Spacer(); Text(max(goal - total, 0).yen) }
                    if let pace = monthlyPaceText() {
                        HStack { Text("月平均ペース"); Spacer(); Text(pace) }
                    }
                    if let eta = etaText() {
                        HStack { Text("このペースだと"); Spacer(); Text(eta) }
                    }
                } else {
                    Text("目標金額を入れると進み具合が出ます").foregroundStyle(.secondary)
                }
            }
            Section {
                ForEach(store.settings.sources, id: \.self) { s in
                    Text(s)
                }
                .onDelete { offsets in
                    store.settings.sources.remove(atOffsets: offsets)
                }
                .onMove { offsets, destination in
                    store.settings.sources.move(fromOffsets: offsets, toOffset: destination)
                }
                HStack {
                    TextField("新しい媒体（例：ブログ）", text: $newSource)
                    Button("追加") {
                        let t = newSource.trimmingCharacters(in: .whitespaces)
                        if !t.isEmpty && !store.settings.sources.contains(t) {
                            store.settings.sources.append(t)
                        }
                        newSource = ""
                    }
                }
            } header: {
                HStack {
                    Text("媒体の管理")
                    Spacer()
                    EditButton()
                }
            } footer: {
                Text("「編集」を押すと、ドラッグで並び替え、スワイプで削除できます。並び順は媒体の選択肢にも反映されます。")
            }
        }
        .navigationTitle("目標")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            goalText = String(store.settings.goalAmount)
            if let d = store.settings.goalDeadline {
                useDeadline = true
                deadline = d
            }
        }
    }

    /// 記録のある月の数で割った月平均
    private func monthlyAverage() -> Double? {
        let months = store.monthlyTotals
        guard !months.isEmpty else { return nil }
        return Double(store.total) / Double(months.count)
    }

    private func monthlyPaceText() -> String? {
        guard let avg = monthlyAverage() else { return nil }
        return Int(avg.rounded()).yen + "／月"
    }

    private func etaText() -> String? {
        guard let avg = monthlyAverage(), avg > 0 else { return nil }
        let remain = Double(store.settings.goalAmount - store.total)
        if remain <= 0 { return "達成済みです" }
        let monthsNeeded = Int((remain / avg).rounded(.up))
        let cal = Calendar(identifier: .gregorian)
        guard let eta = cal.date(byAdding: .month, value: monthsNeeded, to: Date()) else { return nil }
        let f = DateFormatter()
        f.locale = Locale(identifier: "ja_JP")
        f.dateFormat = "yyyy年M月ごろ達成"
        return f.string(from: eta)
    }
}
