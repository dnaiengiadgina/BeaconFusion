import Foundation
import CoreBluetooth

enum FrameParsers {
    // iBeacon Manufacturer Data: Apple(0x004C), type 0x02, length 0x15
    static func parseIBeacon(_ data: Data) -> IBeaconPayload? {
        let bytes = [UInt8](data)
        guard bytes.count >= 25 else { return nil }
        let companyID = UInt16(bytes[1]) << 8 | UInt16(bytes[0]) // little endian in adv dict
        guard companyID == 0x004C else { return nil }
        let type = bytes[2]
        let length = bytes[3]
        guard type == 0x02, length == 0x15 else { return nil }
        let uuidData = Data(bytes[4...19])
        let major = UInt16(bytes[20]) << 8 | UInt16(bytes[21])
        let minor = UInt16(bytes[22]) << 8 | UInt16(bytes[23])
        let txPower = Int8(bitPattern: bytes[24])

        let uuid = uuidFromData(uuidData)
        return IBeaconPayload(uuid: uuid, major: major, minor: minor, txPowerAt1m: txPower)
    }

    // Eddystone-TLM Service Data (UUID 0xFEAA), FrameType 0x20
    static func parseTLM(_ data: Data) -> TlmPayload? {
        let bytes = [UInt8](data)
        guard bytes.count >= 14 else { return nil }
        let frameType = bytes[0]
        guard frameType == 0x20 else { return nil }
        // version = bytes[1]
        let vBatt = UInt16(bytes[2]) << 8 | UInt16(bytes[3])
        let tempRaw = Int16(Int8(bitPattern: bytes[4])) << 8 | Int16(bytes[5])
        let advCnt = UInt32(bytes[6]) << 24 | UInt32(bytes[7]) << 16 | UInt32(bytes[8]) << 8 | UInt32(bytes[9])
        let secCnt = UInt32(bytes[10]) << 24 | UInt32(bytes[11]) << 16 | UInt32(bytes[12]) << 8 | UInt32(bytes[13])

        var temperature: Double? = nil
        if tempRaw != Int16(bitPattern: 0x8000) {
            let intPart = Int(Int8(bitPattern: UInt8((tempRaw >> 8) & 0xFF)))
            let fracPart = Int(tempRaw & 0x00FF)
            temperature = Double(intPart) + Double(fracPart)/256.0
        }

        return TlmPayload(batteryMillivolt: vBatt, temperatureCelsius: temperature, advCount: advCnt, secCount: secCnt)
    }

    // Helper: UUID from 16 bytes (big endian presentation per spec)
    private static func uuidFromData(_ data: Data) -> UUID {
        // Data is already 16 bytes in canonical order for iBeacon
        // Construct string 8-4-4-4-12
        let b = [UInt8](data)
        func hex(_ slice: ArraySlice<UInt8>) -> String {
            slice.map { String(format: "%02x", $0) }.joined()
        }
        let s = "\(hex(b[0..<4]))-\(hex(b[4..<6]))-\(hex(b[6..<8]))-\(hex(b[8..<10]))-\(hex(b[10..<16]))"
        return UUID(uuidString: s.uppercased()) ?? UUID()
    }
}
