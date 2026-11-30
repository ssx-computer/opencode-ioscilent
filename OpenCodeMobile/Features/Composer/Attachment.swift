//
//  Attachment.swift
//  OpenCodeMobile
//
//  图片走 UIImagePickerController，文件走 UIDocumentPickerViewController，
//  都编码成 data: URL 后作为 PromptInput.FileAttachment 发送（服务端上限 20MB）。
//

import SwiftUI
import UniformTypeIdentifiers

struct ComposerAttachment: Identifiable, Equatable {
    let id = UUID()
    let name: String
    let mime: String
    let data: Data
    let preview: UIImage?

    var isImage: Bool { mime.hasPrefix("image/") }

    var byteText: String {
        ByteCountFormatter.string(fromByteCount: Int64(data.count), countStyle: .file)
    }

    func promptInput() -> PromptFileInput {
        let base64 = data.base64EncodedString()
        return PromptFileInput(uri: "data:\(mime);base64,\(base64)", name: name, mime: mime)
    }

    static func == (lhs: ComposerAttachment, rhs: ComposerAttachment) -> Bool {
        lhs.id == rhs.id
    }
}

enum AttachmentBuilder {
    static let maxBytes = 18 * 1024 * 1024

    static func image(_ image: UIImage) -> ComposerAttachment? {
        let resized = downscale(image, maxDimension: 1600)
        guard let data = resized.jpegData(compressionQuality: 0.82) else { return nil }
        guard data.count <= maxBytes else { return nil }
        return ComposerAttachment(
            name: "photo-\(Int(Date().timeIntervalSince1970)).jpg",
            mime: "image/jpeg",
            data: data,
            preview: resized
        )
    }

    static func file(_ url: URL) -> ComposerAttachment? {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }

        guard let data = try? Data(contentsOf: url), data.count <= maxBytes else { return nil }
        let mime = UTType(filenameExtension: url.pathExtension)?.preferredMIMEType ?? "application/octet-stream"
        let preview = mime.hasPrefix("image/") ? UIImage(data: data) : nil
        return ComposerAttachment(name: url.lastPathComponent, mime: mime, data: data, preview: preview)
    }

    private static func downscale(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        let longest = max(size.width, size.height)
        guard longest > maxDimension, longest > 0 else { return image }
        let scale = maxDimension / longest
        let target = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: target)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
    }
}

// MARK: - 相册

struct PhotoPicker: UIViewControllerRepresentable {
    var onPicked: (UIImage) -> Void
    @Environment(\.presentationMode) private var presentationMode

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .photoLibrary
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        private let parent: PhotoPicker

        init(_ parent: PhotoPicker) {
            self.parent = parent
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            if let image = info[.originalImage] as? UIImage {
                parent.onPicked(image)
            }
            parent.presentationMode.wrappedValue.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.presentationMode.wrappedValue.dismiss()
        }
    }
}

// MARK: - 文件

struct FilePicker: UIViewControllerRepresentable {
    var onPicked: (URL) -> Void
    @Environment(\.presentationMode) private var presentationMode

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.item], asCopy: true)
        picker.delegate = context.coordinator
        picker.allowsMultipleSelection = false
        return picker
    }

    func updateUIViewController(_ controller: UIDocumentPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        private let parent: FilePicker

        init(_ parent: FilePicker) {
            self.parent = parent
        }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            if let url = urls.first { parent.onPicked(url) }
            parent.presentationMode.wrappedValue.dismiss()
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            parent.presentationMode.wrappedValue.dismiss()
        }
    }
}
