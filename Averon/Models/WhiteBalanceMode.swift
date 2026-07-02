enum WhiteBalanceMode: String, CaseIterable, Equatable, Hashable, Identifiable {
    case auto
    case daylight
    case cloudy
    case tungsten
    case fluorescent

    var id: String {
        rawValue
    }

    var displayName: String {
        switch self {
        case .auto:
            return "Auto"
        case .daylight:
            return "Daylight"
        case .cloudy:
            return "Cloudy"
        case .tungsten:
            return "Tungsten"
        case .fluorescent:
            return "Fluorescent"
        }
    }

    var shortDisplayName: String {
        switch self {
        case .auto:
            return "Auto"
        case .daylight:
            return "Day"
        case .cloudy:
            return "Cloudy"
        case .tungsten:
            return "Tungsten"
        case .fluorescent:
            return "Fluor"
        }
    }
}
