import Foundation

public struct BlockState: Codable, Sendable {
    public var isActive: Bool
    public var domains: [String]
    public var endTime: Date
    public var originalDurationSeconds: Int
    public var hostsSnapshot: String

    public init(
        isActive: Bool,
        domains: [String],
        endTime: Date,
        originalDurationSeconds: Int,
        hostsSnapshot: String
    ) {
        self.isActive = isActive
        self.domains = domains
        self.endTime = endTime
        self.originalDurationSeconds = originalDurationSeconds
        self.hostsSnapshot = hostsSnapshot
    }
}

public struct DaemonStatus: Codable, Sendable {
    public var isBlocking: Bool
    public var domains: [String]
    public var remainingSeconds: Int
    public var endTime: Date?

    public init(isBlocking: Bool, domains: [String], remainingSeconds: Int, endTime: Date?) {
        self.isBlocking = isBlocking
        self.domains = domains
        self.remainingSeconds = remainingSeconds
        self.endTime = endTime
    }
}

public struct DomainPreset: Codable, Sendable {
    public var name: String
    public var domains: [String]

    public init(name: String, domains: [String]) {
        self.name = name
        self.domains = domains
    }

    public static let builtIn: [DomainPreset] = [
        DomainPreset(name: "SNS", domains: [
            "twitter.com", "x.com", "facebook.com", "instagram.com",
            "threads.net", "tiktok.com",
        ]),
        DomainPreset(name: "動画", domains: [
            "youtube.com", "netflix.com", "twitch.tv",
            "nicovideo.jp", "live.nicovideo.jp", "abema.tv",
            "tver.jp", "disneyplus.com", "hulu.com",
        ]),
        DomainPreset(name: "ニュース", domains: [
            "news.ycombinator.com", "cnn.com", "bbc.com",
            "nytimes.com", "yahoo.co.jp",
        ]),
        DomainPreset(name: "ゲーム", domains: [
            "store.steampowered.com", "epicgames.com",
            "twitch.tv",
        ]),
    ]
}
