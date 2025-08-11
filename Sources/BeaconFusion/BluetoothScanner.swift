import Foundation
import CoreBluetooth

protocol BluetoothScannerDelegate: AnyObject {
    func scanner(didUpdate device: BeaconDevice, samples: [Sample])
    func scannerDidUpdateBluetoothState(_ state: CBManagerState)
}

final class BluetoothScanner: NSObject, CBCentralManagerDelegate {
    private var central: CBCentralManager!
    private let queue = DispatchQueue(label: "ble.scanner.queue")
    private let fgScanInterval: TimeInterval = 2.5
    private let fgPauseInterval: TimeInterval = 0.5
    private let bgScanInterval: TimeInterval = 2.5
    private let bgPauseInterval: TimeInterval = 27.5

    private var scanning = false
    private var timer: DispatchSourceTimer?

    private var devices: [UUID: BeaconDevice] = [:]
    private var emaMap: [UUID: EMAFilter] = [:]
    private var histories: [UUID: [Sample]] = [:] // ring-like by trimming to 60s

    weak var delegate: BluetoothScannerDelegate?

    override init() {
        super.init()
        central = CBCentralManager(delegate: self, queue: queue)
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        DispatchQueue.main.async {
            self.delegate?.scannerDidUpdateBluetoothState(central.state)
        }
        if central.state == .poweredOn, scanning {
            // resume pattern timer if needed
            scheduleTimer()
        } else {
            stopScanning()
        }
    }

    func setScanning(_ on: Bool) {
        scanning = on
        if on, central.state == .poweredOn {
            scheduleTimer()
        } else {
            cancelTimer()
            stopScanning()
        }
    }

    private func scheduleTimer() {
        cancelTimer()
        let isBG = AppSettings.backgroundScanEnabled
        let scanT = isBG ? bgScanInterval : fgScanInterval
        let pauseT = isBG ? bgPauseInterval : fgPauseInterval

        let t = DispatchSource.makeTimerSource(queue: queue)
        t.schedule(deadline: .now(), repeating: scanT + pauseT)
        t.setEventHandler { [weak self] in
            guard let self else { return }
            self.startScan()
            self.queue.asyncAfter(deadline: .now() + scanT) { [weak self] in
                self?.stopScanning()
            }
        }
        t.resume()
        timer = t
    }

    private func cancelTimer() {
        timer?.cancel()
        timer = nil
    }

    private func startScan() {
        let opts: [String: Any] = [CBCentralManagerScanOptionAllowDuplicatesKey: true]
        central.scanForPeripherals(withServices: nil, options: opts)
    }

    private func stopScanning() {
        central.stopScan()
    }

    // MARK: - Discover

    func centralManager(_ central: CBCentralManager,
                        didDiscover peripheral: CBPeripheral,
                        advertisementData: [String : Any],
                        rssi RSSI: NSNumber) {
        let now = Date()
        let peripheralId = peripheral.identifier
        var device = devices[peripheralId] ?? BeaconDevice(
            id: peripheralId, alias: nil, ibeacon: nil, tlm: nil,
            smoothedRSSI: nil, lastSeenAt: now, peripheralName: peripheral.name
        )

        var updated = false

        // iBeacon via Manufacturer Data
        if let mData = advertisementData[CBAdvertisementDataManufacturerDataKey] as? Data,
           let ibeacon = FrameParsers.parseIBeacon(mData),
           ibeacon.uuid.uuidString.uppercased() == "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE" {
            device.ibeacon = ibeacon
            updated = true
        }

        // Eddystone-TLM via Service Data (0xFEAA)
        if let serviceData = advertisementData[CBAdvertisementDataServiceDataKey] as? [CBUUID: Data] {
            for (uuid, data) in serviceData {
                if uuid.uuidString.uppercased() == "FEAA",
                   let tlm = FrameParsers.parseTLM(data) {
                    device.tlm = tlm
                    updated = true
                }
            }
        }

        // Smooth RSSI (EMA)
        let ema = emaMap[peripheralId] ?? EMAFilter(alpha: AppSettings.emaAlpha)
        let smoothed = Int(round(ema.feed(RSSI.doubleValue)))
        emaMap[peripheralId] = ema
        device.smoothedRSSI = smoothed
        device.lastSeenAt = now
        device.peripheralName = peripheral.name ?? device.peripheralName

        if updated || devices[peripheralId] == nil || devices[peripheralId]?.smoothedRSSI != smoothed {
            devices[peripheralId] = device

            // history keep last 60s
            var arr = histories[peripheralId] ?? []
            arr.append(Sample(time: now, rssi: smoothed, tlmTemp: device.tlm?.temperatureCelsius))
            let cutoff = now.addingTimeInterval(-60)
            arr = arr.filter { $0.time >= cutoff }
            histories[peripheralId] = arr

            DispatchQueue.main.async {
                self.delegate?.scanner(didUpdate: device, samples: arr)
            }
        }
    }
}
