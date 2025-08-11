import Foundation
import CoreBluetooth

final class AppState: ObservableObject, BluetoothScannerDelegate {
    @Published private(set) var devices: [BeaconDevice] = []
    @Published var isBluetoothOn: Bool = false
    @Published var debugLog: [String] = []
    @Published var selectedDeviceID: UUID?

    private let scanner = BluetoothScanner()
    private var samplesMap: [UUID: [Sample]] = [:]

    func start() {
        scanner.delegate = self
        scanner.setScanning(true)
    }

    func toggleBackground(_ on: Bool) {
        AppSettings.backgroundScanEnabled = on
    }

    func setEMAAlpha(_ alpha: Double) {
        AppSettings.emaAlpha = alpha
    }

    func samples(for id: UUID) -> [Sample] {
        samplesMap[id] ?? []
    }

    // MARK: - BluetoothScannerDelegate

    func scanner(didUpdate device: BeaconDevice, samples: [Sample]) {
        samplesMap[device.id] = samples
        var map = Dictionary(uniqueKeysWithValues: devices.map { ($0.id, $0) })
        map[device.id] = device
        let merged = Array(map.values)
        // sort by display name ascending
        devices = merged.sorted { $0.displayName.localizedStandardCompare($1.displayName) == .orderedAscending }
    }

    func scannerDidUpdateBluetoothState(_ state: CBManagerState) {
        isBluetoothOn = (state == .poweredOn)
    }
}
