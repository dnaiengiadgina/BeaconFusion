import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var app: AppState
    @State private var bgOn: Bool = AppSettings.backgroundScanEnabled
    @State private var emaAlpha: Double = AppSettings.emaAlpha

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("スキャン")) {
                    Toggle("バックグラウンド走査", isOn: $bgOn)
                        .onChange(of: bgOn) { app.toggleBackground($0) }
                }
                Section(header: Text("RSSI 平滑化 (EMA α)")) {
                    Slider(value: $emaAlpha, in: 0.05...0.9, step: 0.05) {
                        Text("α")
                    } minimumValueLabel: { Text("0.05") } maximumValueLabel: { Text("0.9") }
                        .onChange(of: emaAlpha) { AppSettings.emaAlpha = $0 }
                    Text(String(format: "現在: %.2f", emaAlpha))
                        .font(.caption).foregroundStyle(.secondary)
                }
                Section(header: Text("情報")) {
                    Text("UUID固定：AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")
                    Text("iBeacon と Eddystone‑TLM をマージ表示")
                }
            }
            .navigationTitle("設定")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("閉じる") { UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil) }
                }
            }
        }
    }
}
