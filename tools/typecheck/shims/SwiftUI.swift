//  SwiftUI stub — 仅用于在 Linux 上对 iOS 工程做类型检查。
//  目标：签名与真实 SwiftUI 保持一致（含 @MainActor 隔离），
//  不实现任何渲染逻辑；所有 view 的 body 都是 Never。

@_exported import Combine
@_exported import Foundation

// MARK: - 基础协议

@MainActor
public protocol View {
    associatedtype Body: View
    @ViewBuilder var body: Body { get }
}

@MainActor
public extension View where Body == Never {
    var body: Never { fatalError("primitive view") }
}

extension Never: View {
    public typealias Body = Never
}

@MainActor
public protocol Shape: View {}

@MainActor
public protocol InsettableShape: Shape {}

@MainActor
public protocol ShapeStyle {}

@MainActor
@resultBuilder
public enum ViewBuilder {
    public static func buildBlock() -> EmptyView { EmptyView() }
    public static func buildBlock<C: View>(_ c: C) -> C { c }
    public static func buildBlock<C0: View, C1: View>(_ c0: C0, _ c1: C1) -> TupleView<(C0, C1)> { TupleView(value: (c0, c1)) }
    public static func buildBlock<C0: View, C1: View, C2: View>(_ c0: C0, _ c1: C1, _ c2: C2) -> TupleView<(C0, C1, C2)> { TupleView(value: (c0, c1, c2)) }
    public static func buildBlock<C0: View, C1: View, C2: View, C3: View>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3) -> TupleView<(C0, C1, C2, C3)> { TupleView(value: (c0, c1, c2, c3)) }
    public static func buildBlock<C0: View, C1: View, C2: View, C3: View, C4: View>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4) -> TupleView<(C0, C1, C2, C3, C4)> { TupleView(value: (c0, c1, c2, c3, c4)) }
    public static func buildBlock<C0: View, C1: View, C2: View, C3: View, C4: View, C5: View>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5) -> TupleView<(C0, C1, C2, C3, C4, C5)> { TupleView(value: (c0, c1, c2, c3, c4, c5)) }
    public static func buildBlock<C0: View, C1: View, C2: View, C3: View, C4: View, C5: View, C6: View>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6) -> TupleView<(C0, C1, C2, C3, C4, C5, C6)> { TupleView(value: (c0, c1, c2, c3, c4, c5, c6)) }
    public static func buildBlock<C0: View, C1: View, C2: View, C3: View, C4: View, C5: View, C6: View, C7: View>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6, _ c7: C7) -> TupleView<(C0, C1, C2, C3, C4, C5, C6, C7)> { TupleView(value: (c0, c1, c2, c3, c4, c5, c6, c7)) }
    public static func buildBlock<C0: View, C1: View, C2: View, C3: View, C4: View, C5: View, C6: View, C7: View, C8: View>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6, _ c7: C7, _ c8: C8) -> TupleView<(C0, C1, C2, C3, C4, C5, C6, C7, C8)> { TupleView(value: (c0, c1, c2, c3, c4, c5, c6, c7, c8)) }
    public static func buildBlock<C0: View, C1: View, C2: View, C3: View, C4: View, C5: View, C6: View, C7: View, C8: View, C9: View>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6, _ c7: C7, _ c8: C8, _ c9: C9) -> TupleView<(C0, C1, C2, C3, C4, C5, C6, C7, C8, C9)> { TupleView(value: (c0, c1, c2, c3, c4, c5, c6, c7, c8, c9)) }
    public static func buildIf<C: View>(_ c: C?) -> C? { c }
    public static func buildEither<TrueContent: View, FalseContent: View>(first: TrueContent) -> _ConditionalContent<TrueContent, FalseContent> { _ConditionalContent() }
    public static func buildEither<TrueContent: View, FalseContent: View>(second: FalseContent) -> _ConditionalContent<TrueContent, FalseContent> { _ConditionalContent() }
    public static func buildLimitedAvailability<C: View>(_ c: C) -> AnyView { AnyView(c) }
    public static func buildArray<C: View>(_ components: [C]) -> _ArrayView<C> { _ArrayView() }
}

public struct _ArrayView<C: View>: View {
    public typealias Body = Never
    public init() {}
}

public struct TupleView<T>: View {
    public typealias Body = Never
    public var value: T
    public init(value: T) { self.value = value }
}

public struct _ConditionalContent<TrueContent: View, FalseContent: View>: View {
    public typealias Body = Never
    public init() {}
}

public struct AnyView: View {
    public typealias Body = Never
    public init<V: View>(_ view: V) {}
}

public struct EmptyView: View {
    public typealias Body = Never
    public init() {}
}

extension Optional: View where Wrapped: View {
    public typealias Body = Never
    @MainActor public var body: Never { fatalError() }
}

// MARK: - 包装器

@propertyWrapper
public struct State<Value> {
    final class Box { var value: Value; init(_ v: Value) { value = v } }
    private let box: Box
    public init(wrappedValue: Value) { box = Box(wrappedValue) }
    public init(initialValue: Value) { box = Box(initialValue) }
    public var wrappedValue: Value {
        get { box.value }
        nonmutating set { box.value = newValue }
    }
    public var projectedValue: Binding<Value> {
        Binding(get: { box.value }, set: { box.value = $0 })
    }
}

@propertyWrapper
public struct Binding<Value> {
    private let getter: () -> Value
    private let setter: (Value) -> Void

    public init(get: @escaping () -> Value, set: @escaping (Value) -> Void) {
        self.getter = get
        self.setter = set
    }

    public init(projectedValue: Binding<Value>) {
        self = projectedValue
    }

    public var wrappedValue: Value {
        get { getter() }
        nonmutating set { setter(newValue) }
    }

    public var projectedValue: Binding<Value> { self }

    public static func constant(_ value: Value) -> Binding<Value> {
        Binding(get: { value }, set: { _ in })
    }

    public subscript<Subject>(dynamicMember keyPath: WritableKeyPath<Value, Subject>) -> Binding<Subject> {
        Binding<Subject>(
            get: { getter()[keyPath: keyPath] },
            set: { newValue in
                var copy = getter()
                copy[keyPath: keyPath] = newValue
                setter(copy)
            }
        )
    }
}

@propertyWrapper
public struct ObservedObject<ObjectType: ObservableObject> {
    @dynamicMemberLookup
    public struct Wrapper {
        private let root: ObjectType
        init(_ root: ObjectType) { self.root = root }
        public subscript<Subject>(dynamicMember keyPath: ReferenceWritableKeyPath<ObjectType, Subject>) -> Binding<Subject> {
            Binding(get: { root[keyPath: keyPath] }, set: { root[keyPath: keyPath] = $0 })
        }
    }

    private let object: ObjectType
    public init(wrappedValue: ObjectType) { object = wrappedValue }
    public var wrappedValue: ObjectType { object }
    public var projectedValue: Wrapper { Wrapper(object) }
}

@propertyWrapper
public struct StateObject<ObjectType: ObservableObject> {
    @dynamicMemberLookup
    public struct Wrapper {
        private let root: ObjectType
        init(_ root: ObjectType) { self.root = root }
        public subscript<Subject>(dynamicMember keyPath: ReferenceWritableKeyPath<ObjectType, Subject>) -> Binding<Subject> {
            Binding(get: { root[keyPath: keyPath] }, set: { root[keyPath: keyPath] = $0 })
        }
    }

    final class Box { var value: ObjectType? }

    private let box = Box()

    public init(wrappedValue thunk: @autoclosure @escaping () -> ObjectType) {
        box.value = thunk()
    }

    public var wrappedValue: ObjectType { box.value! }
    public var projectedValue: Wrapper { Wrapper(box.value!) }
}

@propertyWrapper
public struct EnvironmentObject<ObjectType: ObservableObject> {
    @dynamicMemberLookup
    public struct Wrapper {
        private let root: ObjectType
        init(_ root: ObjectType) { self.root = root }
        public subscript<Subject>(dynamicMember keyPath: ReferenceWritableKeyPath<ObjectType, Subject>) -> Binding<Subject> {
            Binding(get: { root[keyPath: keyPath] }, set: { root[keyPath: keyPath] = $0 })
        }
    }

    public init() {}
    public var wrappedValue: ObjectType { fatalError("missing environment object") }
    public var projectedValue: Wrapper { fatalError("missing environment object") }
}

@propertyWrapper
public struct Environment<Value> {
    private let keyPath: KeyPath<EnvironmentValues, Value>
    public init(_ keyPath: KeyPath<EnvironmentValues, Value>) { self.keyPath = keyPath }
    public var wrappedValue: Value { EnvironmentValues.current[keyPath: keyPath] }
}

// MARK: - 环境

public protocol EnvironmentKey {
    associatedtype Value
    static var defaultValue: Value { get }
}

public struct EnvironmentValues {
    private var storage: [ObjectIdentifier: Any] = [:]

    public init() {}

    public subscript<K: EnvironmentKey>(key: K.Type) -> K.Value {
        get { storage[ObjectIdentifier(key)] as? K.Value ?? K.defaultValue }
        set { storage[ObjectIdentifier(key)] = newValue }
    }

    public var colorScheme: ColorScheme { .dark }
    public var scenePhase: ScenePhase { .active }
    public var presentationMode: Binding<PresentationMode> {
        Binding(get: { PresentationMode() }, set: { _ in })
    }
}

public extension EnvironmentValues {
    static var current = EnvironmentValues()
}

public struct PresentationMode {
    public init() {}
    public func dismiss() {}
}

public enum ColorScheme: String, Hashable {
    case light, dark
}

public enum ScenePhase: Hashable {
    case active, inactive, background
}

// MARK: - 几何 / 布局基础

public struct EdgeInsets: Equatable {
    public var top: CGFloat
    public var leading: CGFloat
    public var bottom: CGFloat
    public var trailing: CGFloat
    public init(top: CGFloat = 0, leading: CGFloat = 0, bottom: CGFloat = 0, trailing: CGFloat = 0) {
        self.top = top; self.leading = leading; self.bottom = bottom; self.trailing = trailing
    }
    public init() { self.init(top: 0, leading: 0, bottom: 0, trailing: 0) }
}

public struct Edge: Hashable {
    public static let top = Edge()
    public static let bottom = Edge()
    public static let leading = Edge()
    public static let trailing = Edge()

    public struct Set: OptionSet {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static let top = Set(rawValue: 1)
        public static let bottom = Set(rawValue: 2)
        public static let leading = Set(rawValue: 4)
        public static let trailing = Set(rawValue: 8)
        public static let horizontal: Set = [.leading, .trailing]
        public static let vertical: Set = [.top, .bottom]
        public static let all: Set = [.top, .bottom, .leading, .trailing]
    }
}

public enum VerticalEdge: Hashable {
    case top, bottom
}

public enum HorizontalEdge: Hashable {
    case leading, trailing
}

public struct Alignment: Hashable {
    public static let center = Alignment()
    public static let leading = Alignment()
    public static let trailing = Alignment()
    public static let top = Alignment()
    public static let bottom = Alignment()
    public static let topLeading = Alignment()
    public static let topTrailing = Alignment()
    public static let bottomLeading = Alignment()
    public static let bottomTrailing = Alignment()
}

public struct HorizontalAlignment: Hashable {
    public static let leading = HorizontalAlignment()
    public static let center = HorizontalAlignment()
    public static let trailing = HorizontalAlignment()
}

public struct VerticalAlignment: Hashable {
    public static let top = VerticalAlignment()
    public static let center = VerticalAlignment()
    public static let bottom = VerticalAlignment()
    public static let firstTextBaseline = VerticalAlignment()
    public static let lastTextBaseline = VerticalAlignment()
}

public struct UnitPoint: Hashable {
    public var x: CGFloat
    public var y: CGFloat
    public static let center = UnitPoint(x: 0.5, y: 0.5)
    public static let top = UnitPoint(x: 0.5, y: 0)
    public static let bottom = UnitPoint(x: 0.5, y: 1)
    public static let leading = UnitPoint(x: 0, y: 0.5)
    public static let trailing = UnitPoint(x: 1, y: 0.5)
}

public struct Axis: OptionSet, Hashable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let horizontal = Axis(rawValue: 1)
    public static let vertical = Axis(rawValue: 2)

    public struct Set: OptionSet, Hashable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static let horizontal = Set(rawValue: 1)
        public static let vertical = Set(rawValue: 2)
    }
}

public enum ContentMode: Hashable {
    case fit, fill
}

public enum Visibility: Hashable {
    case automatic, visible, hidden
}

public enum TextAlignment: Hashable {
    case leading, center, trailing
}

public struct FillStyle: Equatable {
    public init(eoFill: Bool = false, antialiased: Bool = true) {}
}

public enum RoundedCornerStyle: Hashable {
    case circular, continuous
}

public struct PinnedScrollableViews: OptionSet {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let sectionHeaders = PinnedScrollableViews(rawValue: 1)
    public static let sectionFooters = PinnedScrollableViews(rawValue: 2)
}

public struct GeometryProxy {
    public var size: CGSize { .zero }
    public var safeAreaInsets: EdgeInsets { EdgeInsets() }
}

// MARK: - 文本与字体

public struct Font: Hashable {
    public struct Weight: Hashable {
        public static let ultraLight = Weight()
        public static let thin = Weight()
        public static let light = Weight()
        public static let regular = Weight()
        public static let medium = Weight()
        public static let semibold = Weight()
        public static let bold = Weight()
        public static let heavy = Weight()
        public static let black = Weight()
    }

    public enum Design: Hashable {
        case `default`, monospaced, rounded, serif
    }

    public enum TextStyle: Hashable {
        case largeTitle, title, title2, title3, headline, subheadline, body, callout, footnote, caption, caption2
    }

    public static func system(size: CGFloat, weight: Weight = .regular, design: Design = .default) -> Font { Font() }
    public static func system(_ style: TextStyle, design: Design = .default) -> Font { Font() }
    public static func custom(_ name: String, size: CGFloat) -> Font { Font() }
    public static func custom(_ name: String, fixedSize: CGFloat) -> Font { Font() }
    public func weight(_ weight: Weight) -> Font { self }
    public func bold() -> Font { self }
    public func italic() -> Font { self }
    public func monospacedDigit() -> Font { self }
    public func leading(_ leading: CGFloat) -> Font { self }
}

public enum TextTruncationMode: Hashable {
    case head, tail, middle
}

public enum TextCase: Hashable {
    case uppercase, lowercase
}

public struct TextSelection: Hashable {
    public static let enabled = TextSelection()
    public static let disabled = TextSelection()
}

public struct Text: View {
    public typealias Body = Never
    public enum TruncationMode: Hashable { case head, tail, middle }

    public init<S: StringProtocol>(_ content: S) {}
    public init(verbatim content: String) {}
    public init(_ attributedString: AttributedString) {}
    public init(_ image: Image) {}
}

public struct Label<Title: View, Icon: View>: View {
    public typealias Body = Never
    public init(@ViewBuilder title: () -> Title, @ViewBuilder icon: () -> Icon) {}
}

public extension Label where Title == Text, Icon == Image {
    init(_ title: String, systemImage: String) {}
    init(_ title: String, image: String) {}
}

public struct Image: View, Equatable {
    public typealias Body = Never
    public init(systemName: String) {}
    public init(_ name: String) {}
    public init(uiImage: UIImage) {}
    public func resizable(capInsets: EdgeInsets = EdgeInsets(), resizingMode: ResizingMode = .stretch) -> Image { self }
    public func interpolation(_ interpolation: Interpolation) -> Image { self }
    public enum ResizingMode: Hashable { case tile, stretch }
    public enum Interpolation: Hashable { case none, low, medium, high }
}

public struct Link<Label: View>: View {
    public typealias Body = Never
    public init(destination: URL, @ViewBuilder label: () -> Label) {}
}

public extension Link where Label == Text {
    init(_ title: String, destination: URL) { self.init(destination: destination, label: { Text(title) }) }
}

public struct Divider: View {
    public typealias Body = Never
    public init() {}
}

public struct Spacer: View {
    public typealias Body = Never
    public init(minLength: CGFloat? = nil) {}
}

public struct Color: Hashable, ShapeStyle {
    nonisolated public static var clear: Color { Color() }
    nonisolated public static var black: Color { Color() }
    nonisolated public static var white: Color { Color() }
    nonisolated public static var gray: Color { Color() }
    nonisolated public static var red: Color { Color() }
    nonisolated public static var green: Color { Color() }
    nonisolated public static var blue: Color { Color() }
    nonisolated public static var orange: Color { Color() }
    nonisolated public static var yellow: Color { Color() }
    nonisolated public static var pink: Color { Color() }
    nonisolated public static var purple: Color { Color() }
    nonisolated public static var primary: Color { Color() }
    nonisolated public static var secondary: Color { Color() }
    nonisolated public static var accentColor: Color { Color() }

    nonisolated public init() {}
    nonisolated public init(red: Double, green: Double, blue: Double, opacity: Double = 1) {}
    nonisolated public init(white: Double, opacity: Double = 1) {}
    nonisolated public init(hue: Double, saturation: Double, brightness: Double, opacity: Double = 1) {}
    nonisolated public init(uiColor: UIColor) {}
    nonisolated public init(_ color: UIColor) {}
    nonisolated public init(_ colorSpace: Color.RGBColorSpace = .sRGB, red: Double, green: Double, blue: Double, opacity: Double = 1) {}

    public enum RGBColorSpace: Hashable {
        case sRGB, sRGBLinear, displayP3
    }
    nonisolated public init(_ name: String, bundle: Bundle? = nil) {}

    nonisolated public func opacity(_ opacity: Double) -> Color { self }
}

public struct Material: ShapeStyle {
    public static let regular = Material()
    public static let thin = Material()
    public static let ultraThin = Material()
    public static let thick = Material()
}

// MARK: - 形状

public struct Circle: InsettableShape {
    public typealias Body = Never
    public init() {}
    public func fill<S: ShapeStyle>(_ content: S, style: FillStyle = FillStyle()) -> _Modified<Circle> { _Modified(self) }
    public func stroke<S: ShapeStyle>(_ content: S, lineWidth: CGFloat = 1) -> _Modified<Circle> { _Modified(self) }
    public func strokeBorder<S: ShapeStyle>(_ content: S, lineWidth: CGFloat = 1) -> _Modified<Circle> { _Modified(self) }
    public func trim(from: CGFloat = 0, to: CGFloat = 1) -> _Modified<Circle> { _Modified(self) }
    public func inset(by amount: CGFloat) -> Circle { self }
}

public struct Capsule: InsettableShape {
    public typealias Body = Never
    public init(style: RoundedCornerStyle = .circular) {}
    public func fill<S: ShapeStyle>(_ content: S, style: FillStyle = FillStyle()) -> _Modified<Capsule> { _Modified(self) }
    public func stroke<S: ShapeStyle>(_ content: S, lineWidth: CGFloat = 1) -> _Modified<Capsule> { _Modified(self) }
    public func strokeBorder<S: ShapeStyle>(_ content: S, lineWidth: CGFloat = 1) -> _Modified<Capsule> { _Modified(self) }
    public func inset(by amount: CGFloat) -> Capsule { self }
}

public struct Rectangle: InsettableShape {
    public typealias Body = Never
    public init() {}
    public func fill<S: ShapeStyle>(_ content: S, style: FillStyle = FillStyle()) -> _Modified<Rectangle> { _Modified(self) }
    public func stroke<S: ShapeStyle>(_ content: S, lineWidth: CGFloat = 1) -> _Modified<Rectangle> { _Modified(self) }
    public func strokeBorder<S: ShapeStyle>(_ content: S, lineWidth: CGFloat = 1) -> _Modified<Rectangle> { _Modified(self) }
    public func inset(by amount: CGFloat) -> Rectangle { self }
}

public struct RoundedRectangle: InsettableShape {
    public typealias Body = Never
    public init(cornerRadius: CGFloat, style: RoundedCornerStyle = .circular) {}
    public init(cornerSize: CGSize, style: RoundedCornerStyle = .circular) {}
    public func fill<S: ShapeStyle>(_ content: S, style: FillStyle = FillStyle()) -> _Modified<RoundedRectangle> { _Modified(self) }
    public func stroke<S: ShapeStyle>(_ content: S, lineWidth: CGFloat = 1) -> _Modified<RoundedRectangle> { _Modified(self) }
    public func strokeBorder<S: ShapeStyle>(_ content: S, lineWidth: CGFloat = 1) -> _Modified<RoundedRectangle> { _Modified(self) }
    public func inset(by amount: CGFloat) -> RoundedRectangle { self }
}

// MARK: - 栈 / 容器

public struct HStack<Content: View>: View {
    public typealias Body = Never
    public init(alignment: VerticalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) {}
}

public struct VStack<Content: View>: View {
    public typealias Body = Never
    public init(alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) {}
}

public struct ZStack<Content: View>: View {
    public typealias Body = Never
    public init(alignment: Alignment = .center, @ViewBuilder content: () -> Content) {}
}

public struct LazyVStack<Content: View>: View {
    public typealias Body = Never
    public init(alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, pinnedViews: PinnedScrollableViews = [], @ViewBuilder content: () -> Content) {}
}

public struct LazyHStack<Content: View>: View {
    public typealias Body = Never
    public init(alignment: VerticalAlignment = .center, spacing: CGFloat? = nil, pinnedViews: PinnedScrollableViews = [], @ViewBuilder content: () -> Content) {}
}

public struct ScrollView<Content: View>: View {
    public typealias Body = Never
    public init(_ axes: Axis.Set = .vertical, showsIndicators: Bool = true, @ViewBuilder content: () -> Content) {}
}

public struct ScrollViewProxy {
    public func scrollTo<ID: Hashable>(_ id: ID, anchor: UnitPoint? = nil) {}
}

public struct ScrollViewReader<Content: View>: View {
    public typealias Body = Never
    public init(@ViewBuilder content: @escaping (ScrollViewProxy) -> Content) {}
}

public struct Group<Content: View>: View {
    public typealias Body = Never
    public init(@ViewBuilder content: () -> Content) {}
}

public struct Section<Parent: View, Header: View, Footer: View>: View {
    public typealias Body = Never
    public init(@ViewBuilder content: () -> Parent, @ViewBuilder header: () -> Header, @ViewBuilder footer: () -> Footer) {}
}

public extension Section where Footer == EmptyView {
    init(@ViewBuilder content: () -> Parent, @ViewBuilder header: () -> Header) {
        self.init(content: content, header: header, footer: { EmptyView() })
    }
}

public extension Section where Footer == EmptyView {
    init(header: Header, @ViewBuilder content: () -> Parent) {
        self.init(content: content, header: { header }, footer: { EmptyView() })
    }
}

public extension Section where Header == EmptyView, Footer == EmptyView {
    init(@ViewBuilder content: () -> Parent) {
        self.init(content: content, header: { EmptyView() }, footer: { EmptyView() })
    }
}

public extension Section where Header == EmptyView {
    init(@ViewBuilder content: () -> Parent, @ViewBuilder footer: () -> Footer) {
        self.init(content: content, header: { EmptyView() }, footer: footer)
    }
}

public struct List<Content: View>: View {
    public typealias Body = Never
    public init(@ViewBuilder content: () -> Content) {}
}

public struct DisclosureGroup<Label: View, Content: View>: View {
    public typealias Body = Never
    public init(@ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) {}
    public init(isExpanded: Binding<Bool>, @ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) {}
}

public struct AnyLayout: View {
    public typealias Body = Never
}

// MARK: - ForEach

public struct ForEach<Data: RandomAccessCollection, ID: Hashable, Content: View>: View {
    public typealias Body = Never
    public init(_ data: Data, id: KeyPath<Data.Element, ID>, @ViewBuilder content: @escaping (Data.Element) -> Content) {}
}

public extension ForEach where Data.Element: Identifiable, ID == Data.Element.ID {
    init(_ data: Data, @ViewBuilder content: @escaping (Data.Element) -> Content) {
        self.init(data, id: \Data.Element.id, content: content)
    }
}

public extension ForEach where Data == Range<Int>, ID == Int {
    init(_ data: Range<Int>, @ViewBuilder content: @escaping (Int) -> Content) {
        self.init(data, id: \.self, content: content)
    }
}

// MARK: - 控件

public enum ButtonRole: Hashable {
    case destructive, cancel
}

public struct Button<Label: View>: View {
    public typealias Body = Never
    public init(action: @escaping () -> Void, @ViewBuilder label: () -> Label) {}
    public init(role: ButtonRole?, action: @escaping () -> Void, @ViewBuilder label: () -> Label) {}
}

public extension Button where Label == Text {
    init<S: StringProtocol>(_ title: S, action: @escaping () -> Void) {
        self.init(action: action, label: { Text(String(title)) })
    }
    init<S: StringProtocol>(_ title: S, role: ButtonRole?, action: @escaping () -> Void) {
        self.init(role: role, action: action, label: { Text(String(title)) })
    }
}

public struct Menu<Label: View, Content: View>: View {
    public typealias Body = Never
    public init(@ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) {}
}

public struct TextField<Label: View>: View {
    public typealias Body = Never
    public init(text: Binding<String>, onEditingChanged: @escaping (Bool) -> Void = { _ in }, onCommit: @escaping () -> Void = {}, @ViewBuilder label: () -> Label) {}
}

public extension TextField where Label == Text {
    init<S: StringProtocol>(_ title: S, text: Binding<String>, onEditingChanged: @escaping (Bool) -> Void = { _ in }, onCommit: @escaping () -> Void = {}) {
        self.init(text: text, onEditingChanged: onEditingChanged, onCommit: onCommit, label: { Text(String(title)) })
    }
    init<S: StringProtocol>(_ title: S, text: Binding<String>) {
        self.init(text: text, onEditingChanged: { _ in }, onCommit: {}, label: { Text(String(title)) })
    }
}

public struct SecureField<Label: View>: View {
    public typealias Body = Never
    public init(text: Binding<String>, onCommit: @escaping () -> Void = {}, @ViewBuilder label: () -> Label) {}
}

public extension SecureField where Label == Text {
    init<S: StringProtocol>(_ title: S, text: Binding<String>, onCommit: @escaping () -> Void = {}) {
        self.init(text: text, onCommit: onCommit, label: { Text(String(title)) })
    }
    init<S: StringProtocol>(_ title: S, text: Binding<String>) {
        self.init(text: text, onCommit: {}, label: { Text(String(title)) })
    }
}

public struct Toggle<Label: View>: View {
    public typealias Body = Never
    public init(isOn: Binding<Bool>, @ViewBuilder label: () -> Label) {}
}

public extension Toggle where Label == Text {
    init<S: StringProtocol>(_ title: S, isOn: Binding<Bool>) {
        self.init(isOn: isOn, label: { Text(String(title)) })
    }
}

public struct Picker<Label: View, SelectionValue: Hashable, Content: View>: View {
    public typealias Body = Never
    public init(selection: Binding<SelectionValue>, @ViewBuilder label: () -> Label, @ViewBuilder content: () -> Content) {}
}

public extension Picker where Label == Text {
    init<S: StringProtocol>(_ title: S, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content) {
        self.init(selection: selection, label: { Text(String(title)) }, content: content)
    }
}

public struct Slider: View {
    public typealias Body = Never
    public init(value: Binding<Double>, in bounds: ClosedRange<Double> = 0...1, onEditingChanged: @escaping (Bool) -> Void = { _ in }) {}
    public init(value: Binding<Double>, in bounds: ClosedRange<Double> = 0...1, step: Double, onEditingChanged: @escaping (Bool) -> Void = { _ in }) {}
}

public struct Stepper<Label: View>: View {
    public typealias Body = Never
    public init(value: Binding<Int>, in bounds: ClosedRange<Int>, @ViewBuilder label: () -> Label) {}
}

public struct ProgressView<Label: View, CurrentValueLabel: View>: View {
    public typealias Body = Never
    public init(@ViewBuilder label: () -> Label, @ViewBuilder currentValueLabel: () -> CurrentValueLabel) {}
}

public extension ProgressView where Label == EmptyView, CurrentValueLabel == EmptyView {
    init() { self.init(label: { EmptyView() }, currentValueLabel: { EmptyView() }) }
    init(value: Double, total: Double = 1.0) { self.init(label: { EmptyView() }, currentValueLabel: { EmptyView() }) }
}

public struct NavigationView<Content: View>: View {
    public typealias Body = Never
    public init(@ViewBuilder content: () -> Content) {}
}

public protocol NavigationViewStyle {}

public struct StackNavigationViewStyle: NavigationViewStyle {
    public init() {}
}

public struct DefaultNavigationViewStyle: NavigationViewStyle {
    public init() {}
}

public struct NavigationLink<Label: View, Destination: View>: View {
    public typealias Body = Never
    public init(@ViewBuilder destination: () -> Destination, @ViewBuilder label: () -> Label) {}
    public init(isActive: Binding<Bool>, @ViewBuilder destination: () -> Destination, @ViewBuilder label: () -> Label) {}
}

public struct ToolbarItemPlacement: Hashable {
    public static let automatic = ToolbarItemPlacement()
    public static let principal = ToolbarItemPlacement()
    public static let navigationBarLeading = ToolbarItemPlacement()
    public static let navigationBarTrailing = ToolbarItemPlacement()
    public static let bottomBar = ToolbarItemPlacement()
    public static let cancellationAction = ToolbarItemPlacement()
    public static let confirmationAction = ToolbarItemPlacement()
    public static let destructiveAction = ToolbarItemPlacement()
    public static let keyboard = ToolbarItemPlacement()
}

public struct ToolbarItem<Content: View>: View {
    public typealias Body = Never
    public init(placement: ToolbarItemPlacement = .automatic, @ViewBuilder content: () -> Content) {}
}

public struct ToolbarItemGroup<Content: View>: View {
    public typealias Body = Never
    public init(placement: ToolbarItemPlacement = .automatic, @ViewBuilder content: () -> Content) {}
}

public struct NavigationBarItem {
    public enum TitleDisplayMode: Hashable {
        case automatic, inline, large
    }
}

// MARK: - 样式 / 手势 / 动画

public struct ButtonStyleConfiguration {
    public struct Label: View {
        public typealias Body = Never
    }
    @MainActor public var label: Label { Label() }
    public var isPressed: Bool { false }
}

@MainActor
public protocol ButtonStyle {
    associatedtype Body: View
    typealias Configuration = ButtonStyleConfiguration
    func makeBody(configuration: ButtonStyleConfiguration) -> Body
}

public struct PlainButtonStyle: ButtonStyle {
    public init() {}
    public func makeBody(configuration: ButtonStyleConfiguration) -> some View { configuration.label }
}

public struct BorderlessButtonStyle: ButtonStyle {
    public init() {}
    public func makeBody(configuration: ButtonStyleConfiguration) -> some View { configuration.label }
}

public struct DefaultButtonStyle: ButtonStyle {
    public init() {}
    public func makeBody(configuration: ButtonStyleConfiguration) -> some View { configuration.label }
}

public protocol PrimitiveButtonStyle {}

public protocol ToggleStyle {}

public struct SwitchToggleStyle: ToggleStyle {
    public init(tint: Color? = nil) {}
}

@MainActor
public protocol ProgressViewStyle {
    associatedtype Body: View
    func makeBody(configuration: ProgressViewStyleConfiguration) -> Body
}

public struct ProgressViewStyleConfiguration {
    public struct Label: View {
        public typealias Body = Never
    }
    @MainActor public var label: Label { Label() }
}

public struct CircularProgressViewStyle: ProgressViewStyle {
    public init(tint: Color? = nil) {}
    public func makeBody(configuration: ProgressViewStyleConfiguration) -> some View { configuration.label }
}

public struct LinearProgressViewStyle: ProgressViewStyle {
    public init(tint: Color? = nil) {}
    public func makeBody(configuration: ProgressViewStyleConfiguration) -> some View { configuration.label }
}

public protocol ListStyle {}

public struct PlainListStyle: ListStyle { public init() {} }
public struct InsetGroupedListStyle: ListStyle { public init() {} }
public struct GroupedListStyle: ListStyle { public init() {} }
public struct SidebarListStyle: ListStyle { public init() {} }

public extension ListStyle where Self == PlainListStyle {
    static var plain: PlainListStyle { PlainListStyle() }
}

public extension ListStyle where Self == InsetGroupedListStyle {
    static var insetGrouped: InsetGroupedListStyle { InsetGroupedListStyle() }
}

public extension ListStyle where Self == GroupedListStyle {
    static var grouped: GroupedListStyle { GroupedListStyle() }
}

public extension ListStyle where Self == SidebarListStyle {
    static var sidebar: SidebarListStyle { SidebarListStyle() }
}

public protocol TextFieldStyle {}

public struct PlainTextFieldStyle: TextFieldStyle { public init() {} }
public struct RoundedBorderTextFieldStyle: TextFieldStyle { public init() {} }

public protocol PickerStyle {}

public struct SegmentedPickerStyle: PickerStyle { public init() {} }
public struct MenuPickerStyle: PickerStyle { public init() {} }
public struct WheelPickerStyle: PickerStyle { public init() {} }

public struct DragGesture {
    public struct Value {
        public var translation: CGSize { .zero }
        public var location: CGPoint { .zero }
        public var startLocation: CGPoint { .zero }
    }

    public init(minimumDistance: CGFloat = 10, coordinateSpace: CoordinateSpace = .local) {}

    public enum CoordinateSpace: Hashable {
        case local, global
    }

    public func onChanged(_ action: @escaping (Value) -> Void) -> _AnyGesture { _AnyGesture() }
    public func onEnded(_ action: @escaping (Value) -> Void) -> _AnyGesture { _AnyGesture() }
}

public protocol Gesture {}

public struct _AnyGesture: Gesture {
    public init() {}
}

public struct Animation: Equatable {
    public static func easeOut(duration: Double = 0.35) -> Animation { Animation() }
    public static func easeIn(duration: Double = 0.35) -> Animation { Animation() }
    public static func easeInOut(duration: Double = 0.35) -> Animation { Animation() }
    public static func linear(duration: Double = 0.35) -> Animation { Animation() }
    public static func spring(response: Double = 0.55, dampingFraction: Double = 0.825, blendDuration: Double = 0) -> Animation { Animation() }
    public static let `default` = Animation()
    public func repeatForever(autoreverses: Bool = true) -> Animation { self }
    public func delay(_ delay: Double) -> Animation { self }
    public func speed(_ speed: Double) -> Animation { self }
}

public func withAnimation<Result>(_ animation: Animation? = nil, _ body: () throws -> Result) rethrows -> Result {
    try body()
}

public struct AnyTransition {
    public static let opacity = AnyTransition()
    public static let identity = AnyTransition()
    public static let scale = AnyTransition()
    public static func move(edge: Edge) -> AnyTransition { AnyTransition() }
    public static func offset(_ offset: CGSize) -> AnyTransition { AnyTransition() }
    public static func scale(scale: CGFloat, anchor: UnitPoint = .center) -> AnyTransition { AnyTransition() }
    public func combined(with other: AnyTransition) -> AnyTransition { self }
    public func animation(_ animation: Animation?) -> AnyTransition { self }
}

// MARK: - ViewModifier

@MainActor
public protocol ViewModifier {
    associatedtype Body: View
    typealias Content = _ViewModifierContent<Self>
    func body(content: Content) -> Body
}

public struct _ViewModifierContent<M: ViewModifier>: View {
    public typealias Body = Never
}

// MARK: - 命令式容器

@MainActor
public protocol App {
    associatedtype Body: Scene
    @SceneBuilder var body: Body { get }
}

public extension App {
    static func main() {}
}

@resultBuilder
public enum SceneBuilder {
    public static func buildBlock<C: Scene>(_ c: C) -> C { c }
}

public protocol Scene {}

public struct WindowGroup<Content: View>: Scene {
    public init(@ViewBuilder content: () -> Content) {}
}

// MARK: - 修饰符

public struct _Modified<Content: View>: View {
    public typealias Body = Never
    public init(_ content: Content) {}
}

@MainActor
public extension View {
    // 布局
    func frame(width: CGFloat? = nil, height: CGFloat? = nil, alignment: Alignment = .center) -> _Modified<Self> { _Modified(self) }
    func frame(minWidth: CGFloat? = nil, idealWidth: CGFloat? = nil, maxWidth: CGFloat? = nil, minHeight: CGFloat? = nil, idealHeight: CGFloat? = nil, maxHeight: CGFloat? = nil, alignment: Alignment = .center) -> _Modified<Self> { _Modified(self) }
    func fixedSize(horizontal: Bool = true, vertical: Bool = true) -> _Modified<Self> { _Modified(self) }
    func padding(_ length: CGFloat) -> _Modified<Self> { _Modified(self) }
    func padding(_ edges: Edge.Set = .all, _ length: CGFloat? = nil) -> _Modified<Self> { _Modified(self) }
    func padding(_ insets: EdgeInsets) -> _Modified<Self> { _Modified(self) }
    func offset(x: CGFloat = 0, y: CGFloat = 0) -> _Modified<Self> { _Modified(self) }
    func offset(_ offset: CGSize) -> _Modified<Self> { _Modified(self) }
    func position(x: CGFloat = 0, y: CGFloat = 0) -> _Modified<Self> { _Modified(self) }
    func layoutPriority(_ value: Double) -> _Modified<Self> { _Modified(self) }
    func zIndex(_ value: Double) -> _Modified<Self> { _Modified(self) }
    func aspectRatio(_ aspectRatio: CGFloat? = nil, contentMode: ContentMode) -> _Modified<Self> { _Modified(self) }
    func scaledToFit() -> _Modified<Self> { _Modified(self) }
    func scaledToFill() -> _Modified<Self> { _Modified(self) }
    func clipped(antialiased: Bool = false) -> _Modified<Self> { _Modified(self) }
    func clipShape<S: Shape>(_ shape: S, style: FillStyle = FillStyle()) -> _Modified<Self> { _Modified(self) }
    func cornerRadius(_ radius: CGFloat, antialiased: Bool = true) -> _Modified<Self> { _Modified(self) }
    func ignoresSafeArea(_ regions: SafeAreaRegions = .all, edges: Edge.Set = .all) -> _Modified<Self> { _Modified(self) }
    func safeAreaInset<V: View>(edge: VerticalEdge, alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> V) -> _Modified<Self> { _Modified(self) }
    func safeAreaInset<V: View>(edge: HorizontalEdge, alignment: VerticalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> V) -> _Modified<Self> { _Modified(self) }

    // 绘制
    func foregroundColor(_ color: Color?) -> _Modified<Self> { _Modified(self) }
    func foregroundStyle<S: ShapeStyle>(_ style: S) -> _Modified<Self> { _Modified(self) }
    func background<V: View>(_ view: V, alignment: Alignment = .center) -> _Modified<Self> { _Modified(self) }
    func background<V: View>(alignment: Alignment = .center, @ViewBuilder content: () -> V) -> _Modified<Self> { _Modified(self) }
    func overlay<V: View>(_ view: V, alignment: Alignment = .center) -> _Modified<Self> { _Modified(self) }
    func overlay<V: View>(alignment: Alignment = .center, @ViewBuilder content: () -> V) -> _Modified<Self> { _Modified(self) }
    func border<S: ShapeStyle>(_ content: S, width: CGFloat = 1) -> _Modified<Self> { _Modified(self) }
    func opacity(_ opacity: Double) -> _Modified<Self> { _Modified(self) }
    func shadow(color: Color, radius: CGFloat, x: CGFloat = 0, y: CGFloat = 0) -> _Modified<Self> { _Modified(self) }
    func scaleEffect(_ scale: CGFloat, anchor: UnitPoint = .center) -> _Modified<Self> { _Modified(self) }
    func scaleEffect(x: CGFloat = 1, y: CGFloat = 1, anchor: UnitPoint = .center) -> _Modified<Self> { _Modified(self) }
    func rotationEffect(_ angle: Angle, anchor: UnitPoint = .center) -> _Modified<Self> { _Modified(self) }
    func blur(radius: CGFloat, opaque: Bool = false) -> _Modified<Self> { _Modified(self) }
    func tint(_ tint: Color?) -> _Modified<Self> { _Modified(self) }
    func accentColor(_ accentColor: Color?) -> _Modified<Self> { _Modified(self) }
    func mask<Mask: View>(@ViewBuilder _ mask: () -> Mask) -> _Modified<Self> { _Modified(self) }
    func colorScheme(_ colorScheme: ColorScheme) -> _Modified<Self> { _Modified(self) }
    func preferredColorScheme(_ colorScheme: ColorScheme?) -> _Modified<Self> { _Modified(self) }
    func contentShape<S: Shape>(_ shape: S, eoFill: Bool = false) -> _Modified<Self> { _Modified(self) }
    func allowsHitTesting(_ enabled: Bool) -> _Modified<Self> { _Modified(self) }
    func hidden() -> _Modified<Self> { _Modified(self) }
    func disabled(_ disabled: Bool) -> _Modified<Self> { _Modified(self) }
    func id<ID: Hashable>(_ id: ID) -> _Modified<Self> { _Modified(self) }
    func drawingGroup() -> _Modified<Self> { _Modified(self) }
    func compositingGroup() -> _Modified<Self> { _Modified(self) }

    // 文本
    func font(_ font: Font?) -> _Modified<Self> { _Modified(self) }
    func fontWeight(_ weight: Font.Weight?) -> _Modified<Self> { _Modified(self) }
    func lineLimit(_ number: Int?) -> _Modified<Self> { _Modified(self) }
    func lineSpacing(_ lineSpacing: CGFloat) -> _Modified<Self> { _Modified(self) }
    func multilineTextAlignment(_ alignment: TextAlignment) -> _Modified<Self> { _Modified(self) }
    func truncationMode(_ mode: Text.TruncationMode) -> _Modified<Self> { _Modified(self) }
    func minimumScaleFactor(_ factor: CGFloat) -> _Modified<Self> { _Modified(self) }
    func allowsTightening(_ flag: Bool) -> _Modified<Self> { _Modified(self) }
    func textCase(_ textCase: TextCase?) -> _Modified<Self> { _Modified(self) }
    func textSelection(_ selectability: TextSelection) -> _Modified<Self> { _Modified(self) }
    func textSelection(_ enabled: Bool) -> _Modified<Self> { _Modified(self) }
    func tracking(_ value: CGFloat) -> _Modified<Self> { _Modified(self) }
    func kerning(_ kerning: CGFloat) -> _Modified<Self> { _Modified(self) }
    func strikethrough(_ active: Bool = true, color: Color? = nil) -> _Modified<Self> { _Modified(self) }
    func underline(_ active: Bool = true, color: Color? = nil) -> _Modified<Self> { _Modified(self) }
    func italic() -> _Modified<Self> { _Modified(self) }
    func bold() -> _Modified<Self> { _Modified(self) }
    func monospacedDigit() -> _Modified<Self> { _Modified(self) }

    // 交互 / 呈现
    func buttonStyle<S: ButtonStyle>(_ style: S) -> _Modified<Self> { _Modified(self) }
    func toggleStyle<S: ToggleStyle>(_ style: S) -> _Modified<Self> { _Modified(self) }
    func progressViewStyle<S: ProgressViewStyle>(_ style: S) -> _Modified<Self> { _Modified(self) }
    func listStyle<S: ListStyle>(_ style: S) -> _Modified<Self> { _Modified(self) }
    func textFieldStyle<S: TextFieldStyle>(_ style: S) -> _Modified<Self> { _Modified(self) }
    func pickerStyle<S>(_ style: S) -> _Modified<Self> { _Modified(self) }
    func labelsHidden() -> _Modified<Self> { _Modified(self) }
    func tag<V: Hashable>(_ tag: V) -> _Modified<Self> { _Modified(self) }
    func listRowInsets(_ insets: EdgeInsets?) -> _Modified<Self> { _Modified(self) }
    func listRowBackground<V: View>(_ view: V?) -> _Modified<Self> { _Modified(self) }
    func listRowSeparator(_ visibility: Visibility, edges: Edge.Set = .all) -> _Modified<Self> { _Modified(self) }
    func listSectionSeparator(_ visibility: Visibility, edges: Edge.Set = .all) -> _Modified<Self> { _Modified(self) }
    func swipeActions<T: View>(edge: HorizontalEdge = .trailing, allowsFullSwipe: Bool = true, @ViewBuilder content: () -> T) -> _Modified<Self> { _Modified(self) }
    func contextMenu<MenuItems: View>(@ViewBuilder menuItems: () -> MenuItems) -> _Modified<Self> { _Modified(self) }
    func refreshable(action: @escaping () async -> Void) -> _Modified<Self> { _Modified(self) }
    func sheet<Content: View>(isPresented: Binding<Bool>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping () -> Content) -> _Modified<Self> { _Modified(self) }
    func sheet<Item: Identifiable, Content: View>(item: Binding<Item?>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping (Item) -> Content) -> _Modified<Self> { _Modified(self) }
    func confirmationDialog<A: View>(_ title: String, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: () -> A) -> _Modified<Self> { _Modified(self) }
    func confirmationDialog<A: View, M: View>(_ title: String, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: () -> A, @ViewBuilder message: () -> M) -> _Modified<Self> { _Modified(self) }
    func alert<A: View>(_ title: String, isPresented: Binding<Bool>, @ViewBuilder actions: () -> A) -> _Modified<Self> { _Modified(self) }
    func alert<A: View, M: View>(_ title: String, isPresented: Binding<Bool>, @ViewBuilder actions: () -> A, @ViewBuilder message: () -> M) -> _Modified<Self> { _Modified(self) }
    func popover<Content: View>(isPresented: Binding<Bool>, attachmentAnchor: UnitPoint = .center, arrowEdge: Edge = .top, @ViewBuilder content: @escaping () -> Content) -> _Modified<Self> { _Modified(self) }
    func fullScreenCover<Content: View>(isPresented: Binding<Bool>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping () -> Content) -> _Modified<Self> { _Modified(self) }
    func toolbar<C: View>(@ViewBuilder content: () -> C) -> _Modified<Self> { _Modified(self) }
    func navigationTitle(_ title: String) -> _Modified<Self> { _Modified(self) }
    func navigationTitle(_ title: Text) -> _Modified<Self> { _Modified(self) }
    func navigationBarTitle(_ title: String, displayMode: NavigationBarItem.TitleDisplayMode = .automatic) -> _Modified<Self> { _Modified(self) }
    func navigationBarTitleDisplayMode(_ displayMode: NavigationBarItem.TitleDisplayMode) -> _Modified<Self> { _Modified(self) }
    func navigationViewStyle<S: NavigationViewStyle>(_ style: S) -> _Modified<Self> { _Modified(self) }
    func navigationBarHidden(_ hidden: Bool) -> _Modified<Self> { _Modified(self) }

    // 输入
    func autocapitalization(_ style: UITextAutocapitalizationType) -> _Modified<Self> { _Modified(self) }
    func disableAutocorrection(_ disable: Bool?) -> _Modified<Self> { _Modified(self) }
    func keyboardType(_ type: UIKeyboardType) -> _Modified<Self> { _Modified(self) }
    func textContentType(_ textContentType: UITextContentType?) -> _Modified<Self> { _Modified(self) }
    func submitLabel(_ label: SubmitLabel) -> _Modified<Self> { _Modified(self) }
    func scrollDismissesKeyboard(_ mode: ScrollDismissesKeyboardMode) -> _Modified<Self> { _Modified(self) }

    // 生命周期 / 环境
    func onAppear(perform action: (() -> Void)? = nil) -> _Modified<Self> { _Modified(self) }
    func onDisappear(perform action: (() -> Void)? = nil) -> _Modified<Self> { _Modified(self) }
    func onChange<V: Equatable>(of value: V, perform action: @escaping (V) -> Void) -> _Modified<Self> { _Modified(self) }
    func task(priority: TaskPriority = .userInitiated, _ action: @escaping () async -> Void) -> _Modified<Self> { _Modified(self) }
    func environmentObject<T: ObservableObject>(_ object: T) -> _Modified<Self> { _Modified(self) }
    func environment<V>(_ keyPath: WritableKeyPath<EnvironmentValues, V>, _ value: V) -> _Modified<Self> { _Modified(self) }
    func transformEnvironment<V>(_ keyPath: WritableKeyPath<EnvironmentValues, V>, transform: @escaping (inout V) -> Void) -> _Modified<Self> { _Modified(self) }
    func modifier<T: ViewModifier>(_ modifier: T) -> _Modified<Self> { _Modified(self) }

    // 动画
    func animation<V: Equatable>(_ animation: Animation?, value: V) -> _Modified<Self> { _Modified(self) }
    func transition(_ t: AnyTransition) -> _Modified<Self> { _Modified(self) }
    func simultaneousGesture<G: Gesture>(_ gesture: G, including: GestureMask = .all) -> _Modified<Self> { _Modified(self) }
    func gesture<G: Gesture>(_ gesture: G, including: GestureMask = .all) -> _Modified<Self> { _Modified(self) }
}

public struct GestureMask: OptionSet {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let none: GestureMask = []
    public static let all = GestureMask(rawValue: 1)
    public static let gesture = GestureMask(rawValue: 2)
    public static let subviews = GestureMask(rawValue: 4)
}

public struct SafeAreaRegions: OptionSet {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let container = SafeAreaRegions(rawValue: 1)
    public static let keyboard = SafeAreaRegions(rawValue: 2)
    public static let all = SafeAreaRegions(rawValue: 3)
}

public struct Angle: Hashable {
    public var degrees: Double
    public init(degrees: Double) { self.degrees = degrees }
    public static func degrees(_ degrees: Double) -> Angle { Angle(degrees: degrees) }
    public static func radians(_ radians: Double) -> Angle { Angle(degrees: radians * 180 / .pi) }
}

public enum SubmitLabel: Hashable {
    case done, go, send, join, route, search, `return`, next, `continue`
}

public enum ScrollDismissesKeyboardMode: Hashable {
    case automatic, immediately, interactively, never
}

public struct SafeAreaInsets {
    public var top: CGFloat { 0 }
    public var bottom: CGFloat { 0 }
}
