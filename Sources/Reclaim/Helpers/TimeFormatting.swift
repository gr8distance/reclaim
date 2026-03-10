import Foundation

enum TimeFormatting {
    /// Format seconds into a human-readable duration string
    /// e.g. "2日 5時間 30分" or "45分"
    static func formatDuration(seconds: Int) -> String {
        guard seconds > 0 else { return "0分" }

        let days = seconds / 86400
        let hours = (seconds % 86400) / 3600
        let minutes = (seconds % 3600) / 60

        var parts = [String]()
        if days > 0 { parts.append("\(days)日") }
        if hours > 0 { parts.append("\(hours)時間") }
        if minutes > 0 || parts.isEmpty { parts.append("\(minutes)分") }

        return parts.joined(separator: " ")
    }

    /// Format seconds into a compact countdown with seconds
    /// e.g. "2d 05:30:15" or "1:23:45" or "05:30"
    static func formatCountdown(seconds: Int) -> String {
        guard seconds > 0 else { return "0:00" }

        let days = seconds / 86400
        let hours = (seconds % 86400) / 3600
        let minutes = (seconds % 3600) / 60
        let secs = seconds % 60

        if days > 0 {
            return String(format: "%dd %d:%02d:%02d", days, hours, minutes, secs)
        } else if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        } else {
            return String(format: "%d:%02d", minutes, secs)
        }
    }
}
