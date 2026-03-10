import Foundation
import ReclaimShared
import SwiftUI

@MainActor
final class AppViewModel: ObservableObject {
    @Published var isDaemonConnected = false
    @Published var isBlocking = false
    @Published var status: DaemonStatus?
    @Published var domains: [String] = []
    @Published var errorMessage: String?

    private let client = DaemonClient()
    private var pollTask: Task<Void, Never>?

    func connect() {
        pollTask?.cancel()
        pollTask = Task {
            // Initial connection attempts
            for _ in 0..<5 {
                if Task.isCancelled { return }
                if tryConnect() {
                    startPolling()
                    return
                }
                try? await Task.sleep(for: .seconds(2))
            }
            isDaemonConnected = false
        }
    }

    func refreshStatus() {
        do {
            let response = try client.send(.getStatus)
            if case .status(let s) = response {
                self.status = s
                self.isBlocking = s.isBlocking
                if s.isBlocking {
                    self.domains = s.domains
                }
            }
        } catch {
            isDaemonConnected = false
        }
    }

    func startBlock(domains: [String], durationSeconds: Int) {
        do {
            let response = try client.send(.startBlock(
                domains: domains,
                durationSeconds: durationSeconds
            ))
            switch response {
            case .blockStarted:
                refreshStatus()
                self.errorMessage = nil
            case .error(let message):
                self.errorMessage = message
            default:
                break
            }
        } catch {
            self.errorMessage = "デーモンとの通信に失敗しました: \(error.localizedDescription)"
        }
    }

    func addDomains(_ newDomains: [String]) {
        do {
            let response = try client.send(.addDomains(domains: newDomains))
            switch response {
            case .domainsAdded:
                refreshStatus()
                self.errorMessage = nil
            case .error(let message):
                self.errorMessage = message
            default:
                break
            }
        } catch {
            self.errorMessage = "デーモンとの通信に失敗しました: \(error.localizedDescription)"
        }
    }

    func saveDomains(_ domains: [String]) {
        self.domains = domains
        // Persist domain list to UserDefaults for convenience
        UserDefaults.standard.set(domains, forKey: "reclaim.domains")
    }

    func loadSavedDomains() -> [String] {
        return UserDefaults.standard.stringArray(forKey: "reclaim.domains") ?? []
    }

    // MARK: - Private

    private func tryConnect() -> Bool {
        let available = client.isAvailable()
        isDaemonConnected = available
        if available { refreshStatus() }
        return available
    }

    private func startPolling() {
        pollTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(5))
                if Task.isCancelled { return }
                refreshStatus()
            }
        }
    }
}
