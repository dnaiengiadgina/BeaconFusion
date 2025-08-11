import Foundation

final class EMAFilter {
    private let alpha: Double
    private var value: Double?

    init(alpha: Double = 0.3) {
        self.alpha = max(0.0, min(alpha, 1.0))
    }

    func reset() { value = nil }

    func feed(_ x: Double) -> Double {
        if let v = value {
            let nv = alpha * x + (1 - alpha) * v
            value = nv
            return nv
        } else {
            value = x
            return x
        }
    }
}

struct AppSettings {
    static var backgroundScanEnabled: Bool {
        get { UserDefaults.standard.bool(forKey: "bgScanEnabled") }
        set { UserDefaults.standard.set(newValue, forKey: "bgScanEnabled") }
    }
    static var emaAlpha: Double {
        get {
            let v = UserDefaults.standard.double(forKey: "emaAlpha")
            return v == 0 ? 0.3 : v
        }
        set { UserDefaults.standard.set(newValue, forKey: "emaAlpha") }
    }
}
