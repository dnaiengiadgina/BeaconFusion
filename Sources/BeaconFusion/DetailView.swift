import SwiftUI
import Charts

struct DetailView: View {
    @EnvironmentObject var app: AppState
    let device: BeaconDevice
    @State private var aliasText: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            Divider()
            chart
            Divider()
            tlm
            Spacer()
        }
        .padding()
        .navigationTitle(device.displayName)
        .onAppear {
            aliasText = device.alias ?? ""
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let ib = device.ibeacon {
                Text("UUID: \(ib.uuid.uuidString)")
                    .font(.footnote).foregroundStyle(.secondary)
                Text("major: \(ib.major)  minor: \(ib.minor)")
                    .font(.footnote).foregroundStyle(.secondary)
                if let tx = ib.txPowerAt1m {
                    Text("TxPower@1m: \(tx) dBm")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            Text("Peripheral: \(device.id.uuidString)")
                .font(.footnote).foregroundStyle(.secondary)
            Text("最終受信: \(device.lastSeenAt.formatted(date: .omitted, time: .standard))")
                .font(.footnote).foregroundStyle(.secondary)

            HStack {
                TextField("エイリアスを入力", text: $aliasText)
                    .textFieldStyle(.roundedBorder)
                Button("保存") {
                    // 簡易保存：UserDefaultsに {deviceID: alias}
                    var dict = UserDefaults.standard.dictionary(forKey: "aliasMap") as? [String:String] ?? [:]
                    dict[device.id.uuidString] = aliasText
                    UserDefaults.standard.set(dict, forKey: "aliasMap")
                }
            }
        }
    }

    private var chart: some View {
        let samples = app.samples(for: device.id)
        return VStack(alignment: .leading) {
            Text("RSSI（直近60秒）").font(.headline)
            Chart(samples) { s in
                LineMark(
                    x: .value("t", s.time),
                    y: .value("rssi", s.rssi)
                )
            }
            .chartYScale(domain: -110 ... -20)
            .frame(height: 220)
        }
    }

    private var tlm: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("TLM").font(.headline)
            HStack {
                Text("電池: \(device.tlm?.batteryMillivolt.map { "\($0) mV" } ?? "—")")
                Text("温度: \(device.tlm?.temperatureCelsius.map { String(format: "%.1f℃", $0) } ?? "—")")
            }
            if let a = device.tlm?.advCount, let s = device.tlm?.secCount {
                Text("AdvCount: \(a) / SecCount: \(s)")
            }
        }
    }
}
