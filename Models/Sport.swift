import Foundation

enum Sport: String, CaseIterable, Identifiable {
    case running  = "Running"
    case cycling  = "Cycling"
    case crossfit = "CrossFit"
    case gym      = "Gym"
    case swimming = "Swimming"
    case other    = "Other"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .running:  return "figure.run"
        case .cycling:  return "figure.outdoor.cycle"
        case .crossfit: return "figure.strengthtraining.traditional"
        case .gym:      return "dumbbell.fill"
        case .swimming: return "figure.pool.swim"
        case .other:    return "bolt.fill"
        }
    }

    /// Industry-estimated average annual fitness spend by sport (USD)
    var averageAnnualSpend: Double {
        switch self {
        case .running:  return 800
        case .cycling:  return 2_400
        case .crossfit: return 1_800
        case .gym:      return 720
        case .swimming: return 960
        case .other:    return 1_200
        }
    }
}
