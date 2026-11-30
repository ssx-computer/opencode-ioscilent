//  UIKit 子集桩（并入 SwiftUI 桩模块；真实世界里 SwiftUI 依赖 UIKit）
import Foundation

// MARK: - 颜色 / 字体 / 图片

open class UIColor {
    public init() {}
    public init(white: CGFloat, alpha: CGFloat) {}
    public init(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) {}
    public init(_ color: Color) {}
    public init(cgColor: CGColor) {}

    public static let clear = UIColor()
    public static let label = UIColor()
    public static let secondaryLabel = UIColor()
    public static let systemBackground = UIColor()
    public static let secondarySystemBackground = UIColor()
    public static let separator = UIColor()
    public static let systemBlue = UIColor()
    public static let systemRed = UIColor()

    open var cgColor: CGColor { CGColor(red: 0, green: 0, blue: 0, alpha: 1) }
    open func withAlphaComponent(_ alpha: CGFloat) -> UIColor { self }
}

public struct CGColor {
    public init(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) {}
}

open class UIFont {
    public init() {}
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
    open class func systemFont(ofSize size: CGFloat) -> UIFont { UIFont() }
    open class func systemFont(ofSize size: CGFloat, weight: UIFont.Weight) -> UIFont { UIFont() }
    open class func boldSystemFont(ofSize size: CGFloat) -> UIFont { UIFont() }
    open class func monospacedSystemFont(ofSize size: CGFloat, weight: UIFont.Weight) -> UIFont { UIFont() }
    open class func monospacedDigitSystemFont(ofSize size: CGFloat, weight: UIFont.Weight) -> UIFont { UIFont() }
    open var pointSize: CGFloat { 0 }
}

open class UIImage {
    public init() {}
    public init?(data: Data) {}
    public init?(contentsOf url: URL) {}
    public var size: CGSize { .zero }
    public var cgImage: CGImage? { nil }
    open func jpegData(compressionQuality: CGFloat) -> Data? { nil }
    open func pngData() -> Data? { nil }
    open func draw(in rect: CGRect) {}
    open func withRenderingMode(_ mode: UIImage.RenderingMode) -> UIImage { self }
    public enum RenderingMode { case automatic, alwaysOriginal, alwaysTemplate }
}

public struct CGImage {}

// MARK: - 屏幕 / 应用

open class UIScreen {
    open var scale: CGFloat { 3 }
    open var bounds: CGRect { CGRect(x: 0, y: 0, width: 390, height: 844) }
    open class var main: UIScreen { UIScreen() }
}

open class UIEvent {}

open class UIResponder {
    public init() {}
    open func resignFirstResponder() -> Bool { true }
    open func becomeFirstResponder() -> Bool { true }
}

open class UIApplication {
    open class var shared: UIApplication { UIApplication() }
    @discardableResult
    open func sendAction(_ action: Any, to target: Any?, from sender: Any?, for event: UIEvent?) -> Bool { true }
}

open class UIPasteboard {
    open class var general: UIPasteboard { UIPasteboard() }
    open var string: String?
}

open class UIImpactFeedbackGenerator {
    public enum FeedbackStyle { case light, medium, heavy, soft, rigid }
    public init(style: FeedbackStyle) {}
    open func impactOccurred() {}
    open func prepare() {}
}

open class UINotificationFeedbackGenerator {
    public enum FeedbackType { case success, warning, error }
    public init() {}
    open func notificationOccurred(_ type: FeedbackType) {}
}

open class UISelectionFeedbackGenerator {
    public init() {}
    open func selectionChanged() {}
}

// MARK: - 视图

open class CALayer {
    open var cornerRadius: CGFloat = 0
    open var masksToBounds = false
}

open class UIView: UIResponder {
    public init(frame: CGRect) { super.init() }
    public override init() { super.init() }
    open var backgroundColor: UIColor?
    open var frame: CGRect = .zero
    open var bounds: CGRect = .zero
    open var alpha: CGFloat = 1
    open var isHidden = false
    open var tintColor: UIColor?
    open var layer = CALayer()
    open var translatesAutoresizingMaskIntoConstraints = false
    open func addSubview(_ view: UIView) {}
    open func layoutSubviews() {}
    open func setContentCompressionResistancePriority(_ priority: UILayoutPriority, for axis: NSLayoutConstraint.Axis) {}
}

public struct UILayoutPriority: Hashable {
    public var rawValue: Float
    public init(_ rawValue: Float) { self.rawValue = rawValue }
    public static let required = UILayoutPriority(1000)
    public static let defaultHigh = UILayoutPriority(750)
    public static let defaultLow = UILayoutPriority(250)
    public static let fittingSizeLevel = UILayoutPriority(50)
}

open class NSLayoutConstraint {
    public enum Axis { case horizontal, vertical }
}

open class UIScrollView: UIView {
    open var isScrollEnabled = true
    open var showsVerticalScrollIndicator = true
    open var showsHorizontalScrollIndicator = true
    open var contentInset = UIEdgeInsets()
    open var keyboardDismissMode: UIScrollView.KeyboardDismissMode = .none
    public enum KeyboardDismissMode { case none, onDrag, interactive }
}

open class UITextView: UIScrollView {
    open var delegate: UITextViewDelegate?
    open var text: String!
    open var font: UIFont?
    open var textColor: UIColor?
    open var textContainerInset = UIEdgeInsets()
    open var textContainer: NSTextContainer = NSTextContainer()
    open var autocorrectionType: UITextAutocorrectionType = .default
    open var autocapitalizationType: UITextAutocapitalizationType = .sentences
    open var isEditable = true
    open var selectedRange = NSRange()
    open func sizeThatFits(_ size: CGSize) -> CGSize { .zero }
    open var intrinsicContentSize: CGSize { .zero }
    open func scrollRangeToVisible(_ range: NSRange) {}
}

open class NSTextContainer {
    open var lineFragmentPadding: CGFloat = 5
}

@MainActor
public protocol UITextViewDelegate: AnyObject {}

open class UITableView: UIScrollView {
    open class func appearance() -> UITableView { UITableView() }
    open var rowHeight: CGFloat = 44
    open var separatorStyle: UITableView.SeparatorStyle = .singleLine
    public enum SeparatorStyle { case none, singleLine }
}

open class UIViewController: UIResponder {
    public override init() { super.init() }
    public init(nibName: String?, bundle: Bundle?) { super.init() }
    open var view: UIView = UIView()
    open var navigationController: UINavigationController?
    open var title: String?
    open func dismiss(animated flag: Bool, completion: (() -> Void)? = nil) {}
    open func present(_ vc: UIViewController, animated flag: Bool, completion: (() -> Void)? = nil) {}
}

open class UINavigationController: UIViewController {}

open class UIActivityViewController: UIViewController {
    public init(activityItems: [Any], applicationActivities: [Any]?) { super.init() }
}

open class UIImagePickerController: UINavigationController {
    public enum SourceType { case photoLibrary, camera, savedPhotosAlbum }
    public struct InfoKey: Hashable {
        public static let originalImage = InfoKey()
        public static let editedImage = InfoKey()
        public static let mediaURL = InfoKey()
        public static let mediaType = InfoKey()
        public static let imageURL = InfoKey()
    }
    open var sourceType: SourceType = .photoLibrary
    open var delegate: (any UIImagePickerControllerDelegate & UINavigationControllerDelegate)?
    open var allowsEditing = false
    open class func isSourceTypeAvailable(_ type: SourceType) -> Bool { true }
}

@MainActor
public protocol UIImagePickerControllerDelegate: AnyObject {}
@MainActor
public protocol UINavigationControllerDelegate: AnyObject {}

open class UIDocumentPickerViewController: UIViewController {
    public init(forOpeningContentTypes types: [UTType], asCopy: Bool) { super.init() }
    open var delegate: UIDocumentPickerDelegate?
    open var allowsMultipleSelection = false
    open var shouldShowFileExtensions = false
}

@MainActor
public protocol UIDocumentPickerDelegate: AnyObject {}

// MARK: - 导航栏外观

open class UINavigationBarAppearance {
    public init() {}
    open var backgroundColor: UIColor?
    open var shadowColor: UIColor?
    open var titleTextAttributes: [NSAttributedString.Key: Any]?
    open var largeTitleTextAttributes: [NSAttributedString.Key: Any]?
    open func configureWithOpaqueBackground() {}
    open func configureWithTransparentBackground() {}
    open func configureWithDefaultBackground() {}
}

open class UINavigationBar: UIView {
    open var standardAppearance = UINavigationBarAppearance()
    open var compactAppearance: UINavigationBarAppearance?
    open var scrollEdgeAppearance: UINavigationBarAppearance?
    open class func appearance() -> UINavigationBar { UINavigationBar() }
}

open class UITabBarAppearance: UINavigationBarAppearance {}

// MARK: - 绘制

open class UIGraphicsImageRendererContext {
    open var cgContext: CGContext = CGContext()
}

open class CGContext {}

open class UIGraphicsImageRenderer {
    public init(size: CGSize) {}
    public init(size: CGSize, format: UIGraphicsImageRendererFormat) {}
    open func image(actions: (UIGraphicsImageRendererContext) -> Void) -> UIImage { UIImage() }
}

open class UIGraphicsImageRendererFormat {
    public init() {}
    open var scale: CGFloat = 3
    open var opaque = false
}

// MARK: - 边距

public struct UIEdgeInsets: Equatable {
    public var top: CGFloat
    public var left: CGFloat
    public var bottom: CGFloat
    public var right: CGFloat
    public init(top: CGFloat = 0, left: CGFloat = 0, bottom: CGFloat = 0, right: CGFloat = 0) {
        self.top = top; self.left = left; self.bottom = bottom; self.right = right
    }
}

// MARK: - 输入类型

public enum UIKeyboardType {
    case `default`, asciiCapable, numbersAndPunctuation, URL, numberPad, phonePad
    case namePhonePad, emailAddress, decimalPad, twitter, webSearch, asciiCapableNumberPad
}

public enum UITextAutocapitalizationType {
    case none, words, sentences, allCharacters
}

public enum UITextAutocorrectionType {
    case `default`, no, yes
}

public enum UITextContentType {
    case name, emailAddress, password, URL, telephoneNumber
}

// MARK: - Representable

@MainActor
public protocol UIViewControllerRepresentable: View where Body == Never {
    associatedtype UIViewControllerType: UIViewController
    associatedtype Coordinator = Void
    func makeUIViewController(context: Context) -> UIViewControllerType
    func updateUIViewController(_ uiViewController: UIViewControllerType, context: Context)
    func makeCoordinator() -> Coordinator
    typealias Context = UIViewControllerRepresentableContext<Self>
}

public extension UIViewControllerRepresentable where Coordinator == Void {
    func makeCoordinator() -> Void {}
}

@MainActor
public struct UIViewControllerRepresentableContext<Representable> where Representable: UIViewControllerRepresentable {
    public var coordinator: Representable.Coordinator { fatalError() }
    public var environment: EnvironmentValues { EnvironmentValues.current }
}

@MainActor
public protocol UIViewRepresentable: View where Body == Never {
    associatedtype UIViewType: UIView
    associatedtype Coordinator = Void
    func makeUIView(context: Context) -> UIViewType
    func updateUIView(_ uiView: UIViewType, context: Context)
    func makeCoordinator() -> Coordinator
    typealias Context = UIViewRepresentableContext<Self>
}

public extension UIViewRepresentable where Coordinator == Void {
    func makeCoordinator() -> Void {}
}

@MainActor
public struct UIViewRepresentableContext<Representable> where Representable: UIViewRepresentable {
    public var coordinator: Representable.Coordinator { fatalError() }
    public var environment: EnvironmentValues { EnvironmentValues.current }
}


// MARK: - UTType 子集

public struct UTType: Hashable {
    public let identifier: String
    public var preferredMIMEType: String?
    public var preferredFilenameExtension: String?
    public init?(filenameExtension: String) { self.identifier = filenameExtension; self.preferredMIMEType = nil }
    public init?(mimeType: String) { self.identifier = mimeType; self.preferredMIMEType = mimeType }
    public init(identifier: String) { self.identifier = identifier }
    public static let item = UTType(identifier: "public.item")
    public static let image = UTType(identifier: "public.image")
    public static let data = UTType(identifier: "public.data")
    public static let plainText = UTType(identifier: "public.plain-text")
}


extension NSAttributedString.Key {
    public static let foregroundColor = NSAttributedString.Key("NSColor")
    public static let font = NSAttributedString.Key("NSFont")
    public static let paragraphStyle = NSAttributedString.Key("NSParagraphStyle")
}
