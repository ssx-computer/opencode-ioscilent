//  Combine stub for Linux typechecking (subset used by the app).
import Foundation

public protocol ObservableObject: AnyObject {}

public protocol Cancellable { func cancel() }

public final class AnyCancellable: Cancellable, Hashable {
    public static func == (l: AnyCancellable, r: AnyCancellable) -> Bool { l === r }
    public func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
    private let onCancel: () -> Void
    public init(_ onCancel: @escaping () -> Void = {}) { self.onCancel = onCancel }
    public func cancel() { onCancel() }
}

@propertyWrapper
public struct Published<Value> {
    public struct Publisher {}
    public var wrappedValue: Value
    public init(initialValue: Value) { wrappedValue = initialValue }
    public init(wrappedValue: Value) { self.wrappedValue = wrappedValue }
    public var projectedValue: Publisher { Publisher() }
}

public struct PassthroughSubject<Output, Failure: Error> {
    public init() {}
    public func send(_ value: Output) {}
}
