import Foundation
import ReclaimShared

final class CommandHandler: @unchecked Sendable {
    let hostsManager: HostsManager
    let stateManager: StateManager
    let timerEngine: TimerEngine
    private var currentState: BlockState?
    private let lock = NSLock()

    init(hostsManager: HostsManager, stateManager: StateManager, timerEngine: TimerEngine) {
        self.hostsManager = hostsManager
        self.stateManager = stateManager
        self.timerEngine = timerEngine

        // Load persisted state on init
        if let state = stateManager.load(), state.isActive {
            if timerEngine.isExpired(state: state) {
                // Block expired while daemon was down
                cleanupExpiredBlock(state: state)
            } else {
                currentState = state
                // Re-apply hosts in case they were modified during downtime
                try? hostsManager.applyBlock(
                    domains: state.domains,
                    originalContent: state.hostsSnapshot
                )
                log("Restored active block with \(timerEngine.remainingSeconds(state: state))s remaining")
            }
        }
    }

    func handle(_ request: DaemonRequest) -> DaemonResponse {
        lock.lock()
        defer { lock.unlock() }

        switch request {
        case .ping:
            return .pong

        case .getStatus:
            return getStatus()

        case .startBlock(let domains, let durationSeconds):
            return startBlock(domains: domains, durationSeconds: durationSeconds)

        case .addDomains(let domains):
            return addDomains(domains)
        }
    }

    /// Called periodically (every 60s) to maintain the block
    func tick() {
        lock.lock()
        defer { lock.unlock() }

        guard let state = currentState, state.isActive else { return }

        if timerEngine.isExpired(state: state) {
            cleanupExpiredBlock(state: state)
            return
        }

        // Check and restore /etc/hosts if tampered
        if !hostsManager.isIntact(expectedDomains: state.domains) {
            log("Hosts file tampered - restoring block")
            try? hostsManager.applyBlock(
                domains: state.domains,
                originalContent: state.hostsSnapshot
            )
        }
    }

    // MARK: - Domain Validation

    /// Sanitize a domain string for safe /etc/hosts insertion.
    /// Only allows alphanumerics, dots, and hyphens to prevent hosts file injection.
    private func sanitizeDomain(_ input: String) -> String? {
        let trimmed = input
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()

        guard !trimmed.isEmpty else { return nil }

        // Only allow valid domain characters: a-z, 0-9, dot, hyphen
        let allowed = CharacterSet.alphanumerics
            .union(CharacterSet(charactersIn: ".-"))
        guard trimmed.unicodeScalars.allSatisfy({ allowed.contains($0) }) else {
            return nil
        }

        // Must contain at least one dot
        guard trimmed.contains(".") else { return nil }

        // No leading/trailing dots or hyphens
        guard !trimmed.hasPrefix("."), !trimmed.hasSuffix("."),
              !trimmed.hasPrefix("-"), !trimmed.hasSuffix("-") else {
            return nil
        }

        return trimmed
    }

    private func sanitizeDomains(_ domains: [String]) -> [String] {
        domains.compactMap { sanitizeDomain($0) }
    }

    // MARK: - Command Handlers

    private func getStatus() -> DaemonResponse {
        guard let state = currentState, state.isActive else {
            return .status(DaemonStatus(
                isBlocking: false,
                domains: [],
                remainingSeconds: 0,
                endTime: nil
            ))
        }

        let remaining = timerEngine.remainingSeconds(state: state)
        return .status(DaemonStatus(
            isBlocking: true,
            domains: state.domains,
            remainingSeconds: remaining,
            endTime: state.endTime
        ))
    }

    private func startBlock(domains: [String], durationSeconds: Int) -> DaemonResponse {
        // Reject if already blocking
        if let state = currentState, state.isActive {
            return .error(message: "A block is already active")
        }

        // Sanitize domains
        let cleanDomains = sanitizeDomains(domains)
        guard !cleanDomains.isEmpty else {
            return .error(message: "No valid domains specified")
        }
        guard durationSeconds >= 3600, durationSeconds <= ReclaimConstants.maxTimerSeconds else {
            return .error(message: "Duration must be between 1 and \(ReclaimConstants.maxTimerHours) hours")
        }

        do {
            let originalHosts = try hostsManager.readOriginalContent()
            let endTime = Date().addingTimeInterval(TimeInterval(durationSeconds))

            let state = BlockState(
                isActive: true,
                domains: cleanDomains,
                endTime: endTime,
                originalDurationSeconds: durationSeconds,
                hostsSnapshot: originalHosts
            )

            try hostsManager.applyBlock(domains: cleanDomains, originalContent: originalHosts)
            try stateManager.save(state)
            currentState = state

            log("Block started: \(cleanDomains.count) domains for \(durationSeconds / 3600)h")
            return .blockStarted(endTime: endTime)
        } catch {
            return .error(message: "Failed to start block: \(error.localizedDescription)")
        }
    }

    private func addDomains(_ newDomains: [String]) -> DaemonResponse {
        guard var state = currentState, state.isActive else {
            return .error(message: "No active block")
        }

        let cleanDomains = sanitizeDomains(newDomains)
        let existing = Set(state.domains)
        let toAdd = cleanDomains.filter { !existing.contains($0) }
        guard !toAdd.isEmpty else {
            return .domainsAdded(newCount: 0)
        }

        state.domains.append(contentsOf: toAdd)

        do {
            try hostsManager.applyBlock(
                domains: state.domains,
                originalContent: state.hostsSnapshot
            )
            try stateManager.save(state)
            currentState = state
            log("Added \(toAdd.count) domains: \(toAdd.joined(separator: ", "))")
            return .domainsAdded(newCount: toAdd.count)
        } catch {
            return .error(message: "Failed to add domains: \(error.localizedDescription)")
        }
    }

    private func cleanupExpiredBlock(state: BlockState) {
        log("Block expired - cleaning up")
        do {
            try hostsManager.removeBlock(originalContent: state.hostsSnapshot)
            try stateManager.clear()
        } catch {
            log("Cleanup error: \(error)")
        }
        currentState = nil
    }

    private func log(_ message: String) {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        print("[\(formatter.string(from: Date()))] \(message)")
    }
}
