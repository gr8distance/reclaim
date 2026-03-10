import Foundation
#if canImport(Darwin)
import Darwin
#endif

public final class SocketListener: @unchecked Sendable {
    private let socketPath: String
    private var listenFd: Int32 = -1
    private var running = false
    private let queue = DispatchQueue(label: "com.reclaim.socket-server", attributes: .concurrent)

    public init(socketPath: String = ReclaimConstants.socketPath) {
        self.socketPath = socketPath
    }

    public func start(handler: @escaping @Sendable (DaemonRequest) -> DaemonResponse) throws {
        unlink(socketPath)

        listenFd = socket(AF_UNIX, SOCK_STREAM, 0)
        guard listenFd >= 0 else {
            throw SocketError.createFailed(errno: errno)
        }

        var addr = sockaddr_un()
        addr.sun_family = sa_family_t(AF_UNIX)
        let pathBytes = socketPath.utf8CString
        withUnsafeMutablePointer(to: &addr.sun_path) { ptr in
            ptr.withMemoryRebound(to: CChar.self, capacity: pathBytes.count) { dest in
                for i in 0..<pathBytes.count {
                    dest[i] = pathBytes[i]
                }
            }
        }

        let bindResult = withUnsafePointer(to: &addr) { ptr in
            ptr.withMemoryRebound(to: sockaddr.self, capacity: 1) { sockPtr in
                Darwin.bind(listenFd, sockPtr, socklen_t(MemoryLayout<sockaddr_un>.size))
            }
        }
        guard bindResult == 0 else {
            close(listenFd)
            throw SocketError.createFailed(errno: errno)
        }

        // Allow non-root apps to connect
        chmod(socketPath, 0o666)

        guard Darwin.listen(listenFd, 5) == 0 else {
            close(listenFd)
            throw SocketError.createFailed(errno: errno)
        }

        running = true

        queue.async { [weak self] in
            self?.acceptLoop(handler: handler)
        }
    }

    public func stop() {
        running = false
        if listenFd >= 0 {
            close(listenFd)
            listenFd = -1
        }
        unlink(socketPath)
    }

    private func acceptLoop(handler: @escaping @Sendable (DaemonRequest) -> DaemonResponse) {
        while running {
            let clientFd = Darwin.accept(listenFd, nil, nil)
            if clientFd < 0 {
                if !running { break }
                continue
            }
            queue.async {
                self.handleConnection(fd: clientFd, handler: handler)
            }
        }
    }

    private func handleConnection(fd: Int32, handler: (DaemonRequest) -> DaemonResponse) {
        defer { close(fd) }

        guard let requestData = readFrame(fd: fd) else { return }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let request = try? decoder.decode(DaemonRequest.self, from: requestData) else { return }

        let response = handler(request)

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let responseData = try? encoder.encode(response) else { return }

        writeFrame(fd: fd, data: responseData)
    }

    private func readFrame(fd: Int32) -> Data? {
        var lengthBuf = UInt32(0)
        let lengthRead = withUnsafeMutableBytes(of: &lengthBuf) { buf in
            readAll(fd: fd, buffer: buf.baseAddress!, count: 4)
        }
        guard lengthRead == 4 else { return nil }
        let length = Int(UInt32(bigEndian: lengthBuf))
        guard length > 0, length < 1_000_000 else { return nil }

        var data = Data(count: length)
        let dataRead = data.withUnsafeMutableBytes { buf in
            readAll(fd: fd, buffer: buf.baseAddress!, count: length)
        }
        guard dataRead == length else { return nil }
        return data
    }

    private func writeFrame(fd: Int32, data: Data) {
        var length = UInt32(data.count).bigEndian
        withUnsafeBytes(of: &length) { buf in
            _ = Darwin.write(fd, buf.baseAddress!, 4)
        }
        data.withUnsafeBytes { buf in
            _ = Darwin.write(fd, buf.baseAddress!, data.count)
        }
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
