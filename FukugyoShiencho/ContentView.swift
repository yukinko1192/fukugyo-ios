import SwiftUI

enum AppTab: String, CaseIterable {
    case record, calendar, graph, summary, goal
    var label: String {
        switch self {
        case .record: return "記録"
        case .calendar: return "カレンダー"
        case .graph: return "グラフ"
        case .summary: return "集計"
        case .goal: return "目標"
        }
    }
    var icon: String {
        switch self {
        case .record: return "square.and.pencil"
        case .calendar: return "calendar"
        case .graph: return "chart.line.uptrend.xyaxis"
        case .summary: return "list.bullet.rectangle"
        case .goal: return "target"
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var store: IncomeStore
    @State private var tab: AppTab = .record

    init() {
        // スクリーンショット撮影用：起動引数で開始タブを指定できる（通常利用では使われない）
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-SCREENSHOT_TAB"), i + 1 < args.count,
           let t = AppTab(rawValue: args[i + 1]) {
            _tab = State(initialValue: t)
        }
    }

    /// iPhone Duo（iPhone19,4）かどうか。Duoはステータス表示が右端に出るため、
    /// アイコンも右端の縦レールに置く。通常のiPhoneではアイコンを下部バーに置く。
    private var isDuo: Bool {
        var info = utsname()
        uname(&info)
        let machine = withUnsafePointer(to: &info.machine) {
            $0.withMemoryRebound(to: CChar.self, capacity: 256) { ptr in
                String(cString: ptr)
            }
        }
        if machine == "iPhone19,4" { return true }
        return ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] == "iPhone19,4"
    }

    var body: some View {
        GeometryReader { geo in
            if isDuo || geo.size.width >= 600 {
                HStack(spacing: 0) {
                    tabContent
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    rightRail(topPadding: railTopPadding(height: geo.size.height))
                }
                .ignoresSafeArea(.container, edges: .trailing)
            } else {
                VStack(spacing: 0) {
                    tabContent
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    bottomBar(safeBottom: geo.safeAreaInsets.bottom)
                }
            }
        }
        .background(Color(red: 0.96, green: 0.98, blue: 0.99))
        // 日付表示は端末設定に左右されず、日本仕様（西暦・和暦なし）に統一する
        .environment(\.locale, Locale(identifier: "ja_JP"))
        .environment(\.calendar, Calendar(identifier: .gregorian))
        .onAppear {
            if ProcessInfo.processInfo.arguments.contains("-SEED_DEMO") {
                store.seedDemoIfEmpty()
            }
        }
    }

    private func bottomBar(safeBottom: CGFloat) -> some View {
        HStack {
            ForEach(AppTab.allCases, id: \.self) { t in
                Button {
                    tab = t
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: t.icon).font(.system(size: 19))
                        Text(t.label).font(.caption2)
                    }
                    .frame(maxWidth: .infinity)
                    .foregroundStyle(tab == t ? Color(red: 0.31, green: 0.66, blue: 0.84) : .white)
                }
            }
        }
        .padding(.top, 8)
        // キーボード表示時は safeAreaInsets.bottom がキーボードの高さになり、
        // そのまま余白に使うとバーが巨大化して入力欄が潰れてしまうため、
        // ホームインジケータ分（最大34pt）までに制限する
        .padding(.bottom, max(min(safeBottom, 34), 6))
        .background(Color(red: 0.06, green: 0.16, blue: 0.29))
    }

    @ViewBuilder
    private var tabContent: some View {
        switch tab {
        case .record: NavigationStack { RecordView() }
        case .calendar: CalendarView()
        case .graph: GraphView()
        case .summary: SummaryView()
        case .goal: NavigationStack { GoalView() }
        }
    }

    private func railTopPadding(height: CGFloat) -> CGFloat {
        guard isDuo else { return 32 }
        return height < 750 ? 200 : 170
    }

    private func rightRail(topPadding: CGFloat) -> some View {
        VStack(spacing: 24) {
            ForEach(AppTab.allCases, id: \.self) { t in
                Button {
                    tab = t
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: t.icon).font(.system(size: 20))
                        Text(t.label).font(.caption2)
                    }
                    .foregroundStyle(tab == t ? Color(red: 0.31, green: 0.66, blue: 0.84) : .white)
                }
            }
            Spacer()
        }
        .padding(.top, topPadding)
        .padding(.bottom, 32)
        .frame(width: 76)
        .background(Color(red: 0.06, green: 0.16, blue: 0.29))
    }
}

extension Int {
    var yen: String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        return (f.string(from: NSNumber(value: self)) ?? "\(self)") + "円"
    }
}
