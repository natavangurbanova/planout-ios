//
//  AuthLog.swift
//  Planout
//

import OSLog

enum AuthLog {
    static let logger = Logger(subsystem: "com.natavangurbanova.Planout", category: "auth")

    static func failure(_ context: String, _ error: some Error) {
        logger.error("\(context, privacy: .public): \(String(describing: error), privacy: .public)")
    }

    static func note(_ message: String) {
        logger.notice("\(message, privacy: .public)")
    }
}
