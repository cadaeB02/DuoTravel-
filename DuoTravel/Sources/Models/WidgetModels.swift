import SwiftUI

// 1. The Types of Widgets Available
enum WidgetType: String, Codable, CaseIterable, Identifiable {
    case weather = "Weather"
    case currency = "Currency"
    case time = "Local Time"
    case tickets = "Tickets"
    case packing = "Packing Status"
    case photo = "Featured Photo"
    
    var id: String { self.rawValue }
    
    var icon: String {
        switch self {
        case .weather: return "cloud.sun.fill"
        case .currency: return "banknote.fill"
        case .time: return "clock.fill"
        case .tickets: return "qrcode"
        case .packing: return "suitcase.fill"
        case .photo: return "photo.fill"
        }
    }
}

// 3. The Configuration for a specific Trip
struct WidgetConfig: Codable {
    // Start minimal as requested
    var activeWidgets: [WidgetType] = []
    var temperatureUnit: String = "F" // "C" or "F"
    var targetCurrency: String = "USD" // "EUR", "JPY", etc.
    
    // NEW: Time Widget Settings
    var timeOffset: Int = 0 // Hours +/- from current time
    
    // NEW: Featured Photo Data
    var featuredPhotoData: Data?
}
