import Foundation

public enum ReclaimConstants {
    public static let socketPath = "/var/run/com.reclaim.daemon.sock"
    public static let statePath = "/Library/Application Support/Reclaim/state.json"
    public static let stateDir = "/Library/Application Support/Reclaim"
    public static let hostsPath = "/etc/hosts"
    public static let beginMarker = "# Reclaim BEGIN"
    public static let endMarker = "# Reclaim END"
    public static let maxTimerHours = 240
    public static let maxTimerSeconds = 240 * 3600 // 864000
    public static let restoreIntervalSeconds: UInt64 = 60
    public static let daemonLabel = "com.reclaim.daemon"
}
