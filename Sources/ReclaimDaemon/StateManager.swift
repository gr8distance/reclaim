import Foundation
import ReclaimShared

final class StateManager {
    private let path: String
    private let dir: String

    init(
        path: String = ReclaimConstants.statePath,
        dir: String = ReclaimConstants.stateDir
    ) {
        self.path = path
        self.dir = dir
    }

    func ensureDirectory() {
        let fm = FileManager.default
        if !fm.fileExists(atPath: dir) {
            try? fm.createDirectory(atPath: dir, withIntermediateDirectories: true)
        }
        // root-only access
        try? fm.setAttributes(
            [.posixPermissions: 0o700, .ownerAccountID: 0],
            ofItemAtPath: dir
        )
    }

    func load() -> BlockState? {
        guard let data = FileManager.default.contents(atPath: path) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(BlockState.self, from: data)
    }

    func save(_ state: BlockState) throws {
        ensureDirectory()
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(state)
        try data.write(to: URL(fileURLWithPath: path), options: .atomic)
        // root-only read/write
        try FileManager.default.setAttributes(
            [.posixPermissions: 0o600, .ownerAccountID: 0],
            ofItemAtPath: path
        )
    }

    func clear() throws {
        let fm = FileManager.default
        if fm.fileExists(atPath: path) {
            try fm.removeItem(atPath: path)
        }
    }
}
