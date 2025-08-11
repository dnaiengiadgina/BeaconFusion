import Foundation
import CoreBluetooth

// MARK: - Data Models

struct IBeaconPayload: Equatable {
    var uuid: UUID
    var major: UInt16
    var minor: UInt16
    var txPowerAt1m: Int8?
}

struct TlmPayload: Equatable {
    var batteryMillivolt: UInt16?
    var temperatureCelsius: Double?
    var advCount: UInt32?
    var secCount: UInt32?
}

struct Sample: Identifiable, Equatable {
    let id = UUID()
    let time: Date
    let rssi: Int
    let tlmTemp: Double?
}

struct BeaconDevice: Identifiable, Equatable {
    let id: UUID                // CBPeripheral.identifier
    var alias: String?
    var ibeacon: IBeaconPayload?
    var tlm: TlmPayload?
    var smoothedRSSI: Int?
    var lastSeenAt: Date
    var peripheralName: String?

    var displayName: String {
        if let a = alias, !a.isEmpty { return a }
        if let ibeacon = ibeacon {
            return "FLHD-\(ibeacon.major)-\(ibeacon.minor)"
        }
        return peripheralName ?? "Unknown"
    }

    var hasIBeacon: Bool { ibeacon != nil }
    var hasTLM: Bool { tlm != nil }
}
