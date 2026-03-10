import Foundation
#if canImport(Darwin)
import Darwin
#endif

public final class DaemonClient: Sendable {
    private let socketPath: String

    public init(socketPath: String = ReclaimConstants.socketPath) {
        self.socketPath = socketPath
    }

    public func send(_ request: DaemonRequest) throws -> DaemonResponse {
        let fd = socket(AF_UNIX, SOCK_STREAM, 0)
        guard fd >= 0 else {
            throw SocketError.createFailed(errno: errno)
        }
        defer { close(fd) }

        var addr = sockaddr_un()
        addr.sun_family = sa_family_t(AF_UNIX)
        let pathBytes = socketPath.utf8CString
        guard pathBytes.count <= MemoryLayout.size(ofValue: addr.sun_path) else {
            throw SocketError.pathTooLong
        }
        withUnsafeMutablePointer(to: &addr.sun_path) { ptr in
            ptr.withMemoryRebound(to: CChar.self, capacity: pathBytes.count) { dest in
                for i in 0..<pathBytes.count {
                    dest[i] = pathBytes[i]
                }
            }
        }

        let connectResult = withUnsafePointer(to: &addr) { ptr in
            ptr.withMemoryRebound(to: sockaddr.self, capacity: 1) { sockPtr in
                Darwin.connect(fd, sockPtr, socklen_t(MemoryLayout<sockaddr_un>.size))
            }
        }
        guard connectResult == 0 else {
            throw SocketError.connectFailed(errno: errno)
        }

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(request)
        try writeFrame(fd: fd, data: data)

        let responseData = try readFrame(fd: fd)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(DaemonResponse.self, from: responseData)
    }

    public func isAvailable() -> Bool {
        do {
            let response = try send(.ping)
            if case .pong = response { return true }
            return false
        } catch {
            return false
        }
    }

    private func writeFrame(fd: Int32, data: Data) throws {
        var length = UInt32(data.count).bigEndian
        let lengthWritten = withUnsafeBytes(of: &length) { buf in
            Darwin.write(fd, buf.baseAddress!, 4)
        }
        guard lengthWritten == 4 else {
            throw SocketError.writeFailed
        }
        let dataWritten = data.withUnsafeBytes { buf in
            Darwin.write(fd, buf.baseAddress!, data.count)
        }
        guard dataWritten == data.count else {
            throw SocketError.writeFailed
        }
    }

    private func readFrame(fd: Int32) throws -> Data {
        var lengthBuf = UInt32(0)
        let lengthRead = withUnsafeMutableBytes(of: &lengthBuf) { buf in
            readAll(fd: fd, buffer: buf.baseAddress!, count: 4)
        }
        guard lengthRead == 4 else {
            throw SocketError.readFailed
        }
        let length = Int(UInt32(bigEndian: lengthBuf))
        guard length > 0, length < 1_000_000 else {
            throw SocketError.invalidFrame
        }
        var data = Data(count: length)
        let dataRead = data.withUnsafeMutableBytes { buf in
            readAll(fd: fd, buffer: buf.baseAddress!, count: length)
        }
        guard dataRead == length else {
            throw SocketError.readFailed
        }
        return data
    }

    private func readAll(fd: Int32, buffer: UnsafeMutableRawPointer, count: Int) -> Int {
        var totalRead = 0
        while totalRead < count {
            let n = Darwin.read(fd, buffer + totalRead, count - totalRead)
            if n <= 0 { return totalRead }
            totalRead += n
        }
        return totalRead
    }
}

public enum SocketError: Error, LocalizedError {
    case createFailed(errno: Int32)
    case pathTooLong
    case connectFailed(errno: Int32)
    case writeFailed
    case readFailed
    case invalidFrame

    public var errorDescription: String? {
        switch self {
        case .createFailed(let e): return "Socket creation failed: \(String(cString: strerror(e)))"
        case .pathTooLong: return "Socket path too long"
        case .connectFailed(let e): return "Connection failed: \(String(cString: strerror(e)))"
        case .writeFailed: return "Write failed"
        case .readFailed: return "Read failed"
        case .invalidFrame: return "Invalid frame"
        }
    }
}
