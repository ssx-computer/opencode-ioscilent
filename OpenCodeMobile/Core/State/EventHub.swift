//
//  EventHub.swift
//  OpenCodeMobile
//
//  单一 SSE 连接，多个观察者（会话列表、当前会话、设置页）。
//

import Foundation

@MainActor
final class EventHub {
    private var handlers: [UUID: (ServerEvent) -> Void] = [:]

    func subscribe(_ handler: @escaping (ServerEvent) -> Void) -> UUID {
        let token = UUID()
        handlers[token] = handler
        return token
    }

    func unsubscribe(_ token: UUID?) {
        guard let token else { return }
        handlers.removeValue(forKey: token)
    }

    func publish(_ event: ServerEvent) {
        for handler in handlers.values {
            handler(event)
        }
    }
}
