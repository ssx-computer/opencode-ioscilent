// 仅用于 Linux 类型检查：corelibs-foundation 未提供 async data(for:)/bytes(for:)。
#if canImport(FoundationNetworking)
#if canImport(FoundationNetworking)
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import FoundationNetworking
#endif
import FoundationNetworking
#endif
import Foundation

extension URLSession {
    func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<(Data, URLResponse), Error>) in
            let task = dataTask(with: request) { data, response, error in
                if let error = error { continuation.resume(throwing: error); return }
                guard let data = data, let response = response else {
                    continuation.resume(throwing: URLError(.badServerResponse)); return
                }
                continuation.resume(returning: (data, response))
            }
            task.resume()
        }
    }

    func bytes(for request: URLRequest) async throws -> (FakeAsyncBytes, URLResponse) {
        let (data, response) = try await data(for: request)
        return (FakeAsyncBytes(data: data), response)
    }
}

struct FakeAsyncBytes {
    let data: Data
    var lines: AsyncLineSequence { AsyncLineSequence(data: data) }
}

struct AsyncLineSequence: AsyncSequence {
    typealias Element = String
    let data: Data

    struct AsyncIterator: AsyncIteratorProtocol {
        let lines: [String]
        var index = 0
        mutating func next() async throws -> String? {
            guard index < lines.count else { return nil }
            defer { index += 1 }
            return lines[index]
        }
    }

    func makeAsyncIterator() -> AsyncIterator {
        let text = String(data: data, encoding: .utf8) ?? ""
        return AsyncIterator(lines: text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init))
    }
}

extension URL {
    func startAccessingSecurityScopedResource() -> Bool { true }
    func stopAccessingSecurityScopedResource() {}
}
