//
//  EventStream.swift
//  OpenCodeMobile
//
//  SSE 客户端。opencode 的事件流是「易失」的：慢消费者会溢出、
//  断线期间的事件会丢。因此本客户端只在流上做增量渲染，
//  所有持久化状态都以 REST 重新拉取为准（见 ChatStore.scheduleRefresh）。
//

import Foundation

enum StreamState: Equatable {
    case idle
    case connecting
    case connected
    case unauthorized
    case failed(String)
}

@MainActor
final class EventStream {
    private let client: APIClient
    private let session: URLSession
    private var task: Task<Void, Never>?
    private var attempt = 0

    var onEvent: ((ServerEvent) -> Void)?
    var onStateChange: ((StreamState) -> Void)?

    init(client: APIClient) {
        self.client = client
        self.session = client.streamingSession()
    }

    var isRunning: Bool { task != nil }

    func start() {
        guard task == nil else { return }
        attempt = 0
        task = Task { [weak self] in
            await self?.loop()
        }
    }

    func stop() {
        task?.cancel()
        task = nil
        onStateChange?(.idle)
    }

    private func loop() async {
        while !Task.isCancelled {
            onStateChange?(.connecting)
            do {
                try await connectOnce()
                // 正常结束（服务端关闭）也走重连。
            } catch let error as APIError {
                if error.isUnauthorized {
                    onStateChange?(.unauthorized)
                    task = nil
                    return
                }
                onStateChange?(.failed(error.localizedDescription))
            } catch is CancellationError {
                return
            } catch {
                if Task.isCancelled { return }
                onStateChange?(.failed(error.localizedDescription))
            }

            guard !Task.isCancelled else { return }
            attempt = min(attempt + 1, 5)
            let delay = min(pow(2.0, Double(attempt)) * 0.4, 8.0)
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
        }
    }

    private func connectOnce() async throws {
        let request = try client.eventRequest(types: EventType.subscribed)
        let (bytes, response) = try await session.bytes(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw APIError.transport("事件流无响应")
        }
        if http.statusCode == 401 { throw APIError.unauthorized }
        guard http.statusCode == 200 else {
            throw APIError.http(status: http.statusCode, message: "事件流连接失败")
        }

        var announced = false
        for try await line in bytes.lines {
            if Task.isCancelled { return }
            guard line.hasPrefix("data:") else { continue }
            let json = String(line.dropFirst(5)).trimmingCharacters(in: .whitespaces)
            guard !json.isEmpty, let data = json.data(using: .utf8) else { continue }
            guard let event = try? JSONDecoder().decode(ServerEvent.self, from: data) else { continue }

            if !announced {
                announced = true
                attempt = 0
                onStateChange?(.connected)
            }
            onEvent?(event)
        }
        if !announced { onStateChange?(.failed("事件流已关闭")) }
    }
}
