import SwiftUI
import Charts

struct ContentView: View {
    @EnvironmentObject var app: AppState
    @State private var showSettings = false

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                if !app.isBluetoothOn {
                    Text("Bluetoothがオフです。設定アプリでBluetoothをオンにしてください。")
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .padding(8)
                        .background(Color.red.opacity(0.1))
                }
                List {
                    ForEach(app.devices) { dev in
                        NavigationLink(
                            destination: DetailView(device: dev)
                                .environmentObject(app)
                        ) {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(dev.displayName)
                                        .font(.headline)
                                    HStack(spacing: 8) {
                                        if let rssi = dev.smoothedRSSI {
                                            Text("RSSI \(rssi) dBm")
                                                .font(.caption)
                                        } else {
                                            Text("RSSI —").font(.caption)
                                        }
                                        if let b = dev.tlm?.batteryMillivolt {
                                            Text("電池 \(b) mV").font(.caption)
                                        }
                                        if let t = dev.tlm?.temperatureCelsius {
                                            Text(String(format: "温度 %.1f℃", t)).font(.caption)
                                        }
                                    }
                                }
                                Spacer()
                                HStack(spacing: 6) {
                                    badge(text: "iB", on: dev.hasIBeacon)
                                    badge(text: "TLM", on: dev.hasTLM)
                                }
                            }
                            .contentShape(Rectangle())
                            .opacity((Date().timeIntervalSince(dev.lastSeenAt) > 3) ? 0.5 : 1.0)
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
            .navigationTitle("BeaconFusion")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showSettings.toggle()
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
                    .environmentObject(app)
            }
        }
    }

    private func badge(text: String, on: Bool) -> some View {
        Text(text)
            .font(.caption2).bold()
            .padding(.vertical, 3).padding(.horizontal, 6)
            .background(on ? Color.green.opacity(0.2) : Color.gray.opacity(0.2))
            .foregroundStyle(on ? .green : .gray)
            .clipShape(Capsule())
    }
}
