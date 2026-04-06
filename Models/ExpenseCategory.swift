import Foundation

enum ExpenseCategory: String, CaseIterable, Identifiable {
    case gym         = "Gym"
    case supplements = "Supplements"
    case gear        = "Gear"
    case coaching    = "Coaching"
    case raceEntry   = "Race Entry"
    case other       = "Other"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .gym:         return "building.2.fill"
        case .supplements: return "pills.fill"
        case .gear:        return "tshirt.fill"
        case .coaching:    return "person.fill.checkmark"
        case .raceEntry:   return "flag.checkered"
        case .other:       return "square.grid.2x2.fill"
        }
    }
}
