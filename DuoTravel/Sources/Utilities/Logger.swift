import os
import Foundation

enum LogCategory: String {
    case data = "Data"
    case ui = "UI"
    case auth = "Auth"
    case general = "General"
}

struct Logger {
    private static let subsystem = Bundle.main.bundleIdentifier ?? "com.antigravity.DuoTravel"

    static func log(_ message: String, category: LogCategory = .general, type: OSLogType = .default) {
        let logger = os.Logger(subsystem: subsystem, category: category.rawValue)
        logger.log(level: type, "\(message)")
    }
    
    static func debug(_ message: String, category: LogCategory = .general) {
        log(message, category: category, type: .debug)
    }
    
    static func info(_ message: String, category: LogCategory = .general) {
        log(message, category: category, type: .info)
    }
    
    static func error(_ message: String, category: LogCategory = .general) {
        log(message, category: category, type: .error)
    }
}
