// Linux 上 Foundation 的 AttributedString 没有 SwiftUI 的属性域，这里补上。
extension AttributedString {
    public var font: Font {
        get { fatalError("stub") }
        set {}
    }
    public var foregroundColor: Color {
        get { fatalError("stub") }
        set {}
    }
    public var backgroundColor: Color {
        get { fatalError("stub") }
        set {}
    }
    public var strikethroughStyle: Int {
        get { 0 }
        set {}
    }
    public var underlineStyle: Int {
        get { 0 }
        set {}
    }
    public var link: URL? {
        get { nil }
        set {}
    }
}
