//
//  GrowingTextView.swift
//  OpenCodeMobile
//
//  iOS 15 没有可用的自适应高度文本输入，退回 UITextView 包装。
//

import SwiftUI
import UIKit

struct GrowingTextView: UIViewRepresentable {
    @Binding var text: String
    @Binding var height: CGFloat

    var minHeight: CGFloat = 40
    var maxHeight: CGFloat = 150
    var fontSize: CGFloat = 15.5
    var textColor: UIColor
    var tintColor: UIColor
    var onSubmit: (() -> Void)? = nil

    func makeUIView(context: Context) -> UITextView {
        let view = UITextView()
        view.delegate = context.coordinator
        view.backgroundColor = .clear
        view.font = UIFont.systemFont(ofSize: fontSize)
        view.textColor = textColor
        view.tintColor = tintColor
        view.textContainerInset = UIEdgeInsets(top: 9, left: 7, bottom: 9, right: 7)
        view.textContainer.lineFragmentPadding = 0
        view.isScrollEnabled = false
        view.keyboardDismissMode = .interactive
        view.autocorrectionType = .default
        view.autocapitalizationType = .sentences
        view.showsVerticalScrollIndicator = false
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return view
    }

    func updateUIView(_ view: UITextView, context: Context) {
        if view.text != text {
            view.text = text
        }
        view.font = UIFont.systemFont(ofSize: fontSize)
        view.textColor = textColor
        view.tintColor = tintColor
        context.coordinator.recalculate(view)
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        private var parent: GrowingTextView

        init(_ parent: GrowingTextView) {
            self.parent = parent
        }

        func textViewDidChange(_ textView: UITextView) {
            parent.text = textView.text
            recalculate(textView)
        }

        func textView(
            _ textView: UITextView,
            shouldChangeTextIn range: NSRange,
            replacementText text: String
        ) -> Bool {
            true
        }

        func recalculate(_ view: UITextView) {
            let width = view.bounds.width > 0 ? view.bounds.width : UIScreen.main.bounds.width - 80
            let fitting = view.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
            let clamped = min(max(fitting.height, parent.minHeight), parent.maxHeight)
            view.isScrollEnabled = fitting.height > parent.maxHeight
            if abs(parent.height - clamped) > 0.5 {
                let value = clamped
                DispatchQueue.main.async { [weak self] in
                    self?.parent.height = value
                }
            }
        }
    }
}
