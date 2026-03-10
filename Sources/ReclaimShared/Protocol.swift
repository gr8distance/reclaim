import Foundation

public enum DaemonRequest: Codable, Sendable {
    case ping
    case getStatus
    case startBlock(domains: [String], durationSeconds: Int)
    case addDomains(domains: [String])
}

public enum DaemonResponse: Codable, Sendable {
    case pong
    case status(DaemonStatus)
    case blockStarted(endTime: Date)
    case domainsAdded(newCount: Int)
    case error(message: String)
}
