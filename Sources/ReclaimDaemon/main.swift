import Foundation
import ReclaimShared

// MARK: - Daemon Entry Point

let hostsManager = HostsManager()
let stateManager = StateManager()
let timerEngine = TimerEngine()

stateManager.ensureDirectory()

let handler = CommandHandler(
    hostsManager: hostsManager,
    stateManager: stateManager,
    timerEngine: timerEngine
)

// MARK: - Socket Server

let server = SocketListener()

do {
    try server.start { request in
        handler.handle(request)
    }
    log("Daemon started, listening on \(ReclaimConstants.socketPath)")
} catch {
    log("Failed to start socket server: \(error)")
    exit(1)
}

// MARK: - Restore Timer (every 60 seconds)

let restoreTimer = DispatchSource.makeTimerSource(queue: DispatchQueue.global())
restoreTimer.schedule(
    deadline: .now() + .seconds(Int(ReclaimConstants.restoreIntervalSeconds)),
    repeating: .seconds(Int(ReclaimConstants.restoreIntervalSeconds))
)
restoreTimer.setEventHandler {
    handler.tick()
}
restoreTimer.resume()

// MARK: - Signal Handling

let sigterm = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
signal(SIGTERM, SIG_IGN)
sigterm.setEventHandler {
    log("Received SIGTERM, shutting down")
    server.stop()
    exit(0)
}
sigterm.resume()

let sigint = DispatchSource.makeSignalSource(signal: SIGINT, queue: .main)
signal(SIGINT, SIG_IGN)
sigint.setEventHandler {
    log("Received SIGINT, shutting down")
    server.stop()
    exit(0)
}
sigint.resume()

// MARK: - Run Loop

func log(_ message: String) {
    let formatter = DateFormatter()
    formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
    print("[\(formatter.string(from: Date()))] \(message)")
}

dispatchMain()
