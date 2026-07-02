enum CameraTimerOption: String, CaseIterable, Equatable, Hashable, Identifiable {
    case off
    case threeSeconds
    case tenSeconds

    var id: String {
        rawValue
    }

    var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .threeSeconds:
            return "3 seconds"
        case .tenSeconds:
            return "10 seconds"
        }
    }

    var shortDisplayName: String {
        switch self {
        case .off:
            return "Off"
        case .threeSeconds:
            return "3s"
        case .tenSeconds:
            return "10s"
        }
    }

    var countdownSeconds: Int? {
        switch self {
        case .off:
            return nil
        case .threeSeconds:
            return 3
        case .tenSeconds:
            return 10
        }
    }
}
