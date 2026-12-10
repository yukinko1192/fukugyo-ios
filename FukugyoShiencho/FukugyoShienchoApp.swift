import SwiftUI
import UIKit

/// キーボード上の「完了」ボタンの受け手。対象を明示して確実にキーボードを閉じる。
final class KeyboardDoneTarget: NSObject {
    static let shared = KeyboardDoneTarget()
    @objc func dismissKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

@main
struct FukugyoShienchoApp: App {
    @StateObject private var store = IncomeStore()

    init() {
        // 全ての入力欄のキーボード上に「完了」バーを付ける（共通部品で統一）
        let bar = UIToolbar()
        let flex = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
        let done = UIBarButtonItem(title: "完了", style: .done, target: KeyboardDoneTarget.shared,
                                   action: #selector(KeyboardDoneTarget.dismissKeyboard))
        bar.items = [flex, done]
        bar.sizeToFit()
        UITextField.appearance().inputAccessoryView = bar
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
        }
    }
}
