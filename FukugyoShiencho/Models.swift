import Foundation

/// 収入の記録（金額は手取り）
struct IncomeRecord: Codable, Identifiable {
    var id: UUID = UUID()
    var date: Date
    var source: String
    var amount: Int
    var memo: String
}

/// アプリ設定（媒体リストと目標）
struct AppSettings: Codable {
    var sources: [String] = ["note", "YouTube", "アプリ", "その他"]
    var goalAmount: Int = 1_000_000
    var goalDeadline: Date? = nil
}

final class IncomeStore: ObservableObject {
    @Published var records: [IncomeRecord] = [] {
        didSet { saveRecords() }
    }
    @Published var settings: AppSettings = AppSettings() {
        didSet { saveSettings() }
    }

    private let recordsURL: URL
    private let settingsURL: URL

    init() {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        recordsURL = dir.appendingPathComponent("incomes.json")
        settingsURL = dir.appendingPathComponent("settings.json")
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        if let data = try? Data(contentsOf: recordsURL),
           let loaded = try? dec.decode([IncomeRecord].self, from: data) {
            records = loaded
        }
        if let data = try? Data(contentsOf: settingsURL),
           let loaded = try? dec.decode(AppSettings.self, from: data) {
            settings = loaded
        }
    }

    private func saveRecords() {
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        if let data = try? enc.encode(records) {
            try? data.write(to: recordsURL, options: .atomic)
        }
    }

    private func saveSettings() {
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        if let data = try? enc.encode(settings) {
            try? data.write(to: settingsURL, options: .atomic)
        }
    }

    // MARK: - 集計

    var total: Int { records.reduce(0) { $0 + $1.amount } }

    func total(inMonthOf date: Date, calendar: Calendar = .current) -> Int {
        records.filter { calendar.isDate($0.date, equalTo: date, toGranularity: .month) }
            .reduce(0) { $0 + $1.amount }
    }

    func total(onDay date: Date, calendar: Calendar = .current) -> Int {
        records.filter { calendar.isDate($0.date, inSameDayAs: date) }
            .reduce(0) { $0 + $1.amount }
    }

    func records(onDay date: Date, calendar: Calendar = .current) -> [IncomeRecord] {
        records.filter { calendar.isDate($0.date, inSameDayAs: date) }
            .sorted { $0.date > $1.date }
    }

    /// 媒体別の累計（金額の大きい順）
    var totalsBySource: [(source: String, total: Int)] {
        var map: [String: Int] = [:]
        for r in records { map[r.source, default: 0] += r.amount }
        return map.map { (source: $0.key, total: $0.value) }.sorted { $0.total > $1.total }
    }

    /// 月別の合計（古い順）。記録のある月のみ
    var monthlyTotals: [(month: Date, total: Int)] {
        let cal = Calendar(identifier: .gregorian)
        var map: [Date: Int] = [:]
        for r in records {
            let comps = cal.dateComponents([.year, .month], from: r.date)
            if let m = cal.date(from: comps) { map[m, default: 0] += r.amount }
        }
        return map.map { (month: $0.key, total: $0.value) }.sorted { $0.month < $1.month }
    }

    /// 累計の推移（日ごと）
    var cumulativeByDay: [(day: Date, cumulative: Int)] {
        let cal = Calendar(identifier: .gregorian)
        let sorted = records.sorted { $0.date < $1.date }
        var result: [(day: Date, cumulative: Int)] = []
        var sum = 0
        for r in sorted {
            sum += r.amount
            let day = cal.startOfDay(for: r.date)
            if let last = result.last, cal.isDate(last.day, inSameDayAs: day) {
                result[result.count - 1].cumulative = sum
            } else {
                result.append((day: day, cumulative: sum))
            }
        }
        return result
    }

    // MARK: - スクリーンショット用デモデータ

    func seedDemoIfEmpty() {
        guard records.isEmpty else { return }
        let cal = Calendar(identifier: .gregorian)
        let today = Date()
        func daysAgo(_ n: Int) -> Date { cal.date(byAdding: .day, value: -n, to: today) ?? today }
        records = [
            IncomeRecord(date: daysAgo(58), source: "note", amount: 425, memo: "職場メール記事"),
            IncomeRecord(date: daysAgo(44), source: "note", amount: 850, memo: "職場メール記事 2冊"),
            IncomeRecord(date: daysAgo(30), source: "アプリ", amount: 425, memo: "パチンコ収支帳"),
            IncomeRecord(date: daysAgo(15), source: "note", amount: 1275, memo: "薬事データ記事"),
            IncomeRecord(date: daysAgo(3), source: "note", amount: 425, memo: "職場メール記事"),
        ]
    }
}
