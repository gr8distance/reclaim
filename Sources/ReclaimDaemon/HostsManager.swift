import Foundation
import ReclaimShared

final class HostsManager {
    private let hostsPath: String

    init(hostsPath: String = ReclaimConstants.hostsPath) {
        self.hostsPath = hostsPath
    }

    /// Read /etc/hosts content excluding Reclaim-managed section
    func readOriginalContent() throws -> String {
        let content = try String(contentsOfFile: hostsPath, encoding: .utf8)
        return stripReclaimSection(from: content)
    }

    /// Apply block by writing domains into /etc/hosts between markers
    func applyBlock(domains: [String], originalContent: String) throws {
        var lines = [String]()

        // Original content (with any existing Reclaim section stripped)
        let clean = stripReclaimSection(from: originalContent)
        lines.append(clean.trimmingCharacters(in: .newlines))
        lines.append("")
        lines.append(ReclaimConstants.beginMarker)
        lines.append("# Do not edit this section - managed by Reclaim")

        for domain in domains {
            let d = domain.lowercased().trimmingCharacters(in: .whitespaces)
            guard !d.isEmpty else { continue }
            lines.append("127.0.0.1 \(d)")
            if !d.hasPrefix("www.") {
                lines.append("127.0.0.1 www.\(d)")
            }
        }

        lines.append(ReclaimConstants.endMarker)
        lines.append("")

        let output = lines.joined(separator: "\n")
        try output.write(toFile: hostsPath, atomically: true, encoding: .utf8)
        flushDNSCache()
    }

    /// Remove Reclaim section and restore original hosts
    func removeBlock(originalContent: String) throws {
        let clean = stripReclaimSection(from: originalContent)
        try clean.write(toFile: hostsPath, atomically: true, encoding: .utf8)
        flushDNSCache()
    }

    /// Check if current /etc/hosts contains all expected blocked domains
    func isIntact(expectedDomains: [String]) -> Bool {
        guard let content = try? String(contentsOfFile: hostsPath, encoding: .utf8) else {
            return false
        }
        guard content.contains(ReclaimConstants.beginMarker),
              content.contains(ReclaimConstants.endMarker) else {
            return false
        }
        for domain in expectedDomains {
            let d = domain.lowercased().trimmingCharacters(in: .whitespaces)
            if !content.contains("127.0.0.1 \(d)") {
                return false
            }
        }
        return true
    }

    func flushDNSCache() {
        let commands: [(String, [String])] = [
            ("/usr/bin/dscacheutil", ["-flushcache"]),
            ("/usr/bin/killall", ["-HUP", "mDNSResponder"]),
        ]
        for (path, args) in commands {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: path)
            process.arguments = args
            process.standardOutput = FileHandle.nullDevice
            process.standardError = FileHandle.nullDevice
            try? process.run()
            process.waitUntilExit()
        }
    }

    private func stripReclaimSection(from content: String) -> String {
        let lines = content.components(separatedBy: "\n")
        var result = [String]()
        var inSection = false
        for line in lines {
            if line.trimmingCharacters(in: .whitespaces) == ReclaimConstants.beginMarker {
                inSection = true
                continue
            }
            if line.trimmingCharacters(in: .whitespaces) == ReclaimConstants.endMarker {
                inSection = false
                continue
            }
            if !inSection {
                result.append(line)
            }
        }
        // Remove trailing empty lines that were around the section
        while result.last?.trimmingCharacters(in: .whitespaces).isEmpty == true, result.count > 1 {
            result.removeLast()
        }
        return result.joined(separator: "\n") + "\n"
    }
}
