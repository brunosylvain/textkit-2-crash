//
//  ViewController.swift
//  TextKit2Crash
//
//  Created by Bruno Sylvain on 1/29/26.
//

import UIKit

class ViewController: UIViewController {
    private let statusLabel = UILabel()
    private let scrollView = UIScrollView()
    private let stackView = UIStackView()
    private var textViews: [UITextView] = []

    override func viewDidLoad() {
        super.viewDidLoad()

        view.backgroundColor = .systemBackground

        setupStatusLabel()
        setupScrollView()
        setupTextViews()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)

        // Log TextKit configuration for each text view
        for (index, textView) in textViews.enumerated() {
            let usesTextKit2 = textView.textLayoutManager != nil
            print("[TextKit2Crash] UITextView[\(index)] uses TextKit 2: \(usesTextKit2)")
            print("[TextKit2Crash] UITextView[\(index)] frame: \(textView.frame)")
            print("[TextKit2Crash] UITextView[\(index)] maxLines: \(textView.textContainer.maximumNumberOfLines)")
        }

        // Start the crash reproduction test
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            guard let self else { return }

            self.statusLabel.text = "Running TextKit 2 crash test..."

            TextKit2CrashHelper.rapidlyUpdateTextKitViews(in: self.view) { [weak self] completed in
                self?.statusLabel.text = completed ? "Test completed without crash" : "Test stopped"
            }
        }
    }

    private func setupStatusLabel() {
        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        statusLabel.text = "TextKit 2 Crash Reproducer"
        statusLabel.textAlignment = .center
        statusLabel.font = .systemFont(ofSize: 14, weight: .medium)
        statusLabel.textColor = .secondaryLabel
        view.addSubview(statusLabel)

        NSLayoutConstraint.activate([
            statusLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            statusLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            statusLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16)
        ])
    }

    private func setupScrollView() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)

        stackView.translatesAutoresizingMaskIntoConstraints = false
        stackView.axis = .vertical
        stackView.spacing = 16
        stackView.alignment = .fill
        scrollView.addSubview(stackView)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: statusLabel.bottomAnchor, constant: 16),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),

            stackView.topAnchor.constraint(equalTo: scrollView.topAnchor, constant: 16),
            stackView.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor, constant: 16),
            stackView.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor, constant: -16),
            stackView.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: -16),
            stackView.widthAnchor.constraint(equalTo: scrollView.widthAnchor, constant: -32)
        ])
    }

    private func setupTextViews() {
        // Configuration 1: Snippet-like (3 lines max, truncating)
        let snippetTextView = createTextView(
            label: "Snippet-like (3 lines, truncating)",
            maxLines: 3,
            lineBreakMode: .byTruncatingTail,
            lineFragmentPadding: 0,
            height: 80
        )
        textViews.append(snippetTextView)

        // Configuration 2: Full text view (unlimited lines)
        let fullTextView = createTextView(
            label: "Full (unlimited lines)",
            maxLines: 0,
            lineBreakMode: .byWordWrapping,
            lineFragmentPadding: 5,
            height: 150
        )
        textViews.append(fullTextView)

        // Configuration 3: Single line
        let singleLineTextView = createTextView(
            label: "Single line",
            maxLines: 1,
            lineBreakMode: .byTruncatingTail,
            lineFragmentPadding: 0,
            height: 44
        )
        textViews.append(singleLineTextView)

        // Configuration 4: Narrow width (may trigger different layout paths)
        let narrowTextView = createTextView(
            label: "Narrow (200pt)",
            maxLines: 0,
            lineBreakMode: .byWordWrapping,
            lineFragmentPadding: 0,
            height: 100,
            width: 200
        )
        textViews.append(narrowTextView)

        // Configuration 5: Very narrow (may stress layout calculations)
        let veryNarrowTextView = createTextView(
            label: "Very narrow (100pt)",
            maxLines: 5,
            lineBreakMode: .byTruncatingTail,
            lineFragmentPadding: 0,
            height: 120,
            width: 100
        )
        textViews.append(veryNarrowTextView)
    }

    private func createTextView(
        label: String,
        maxLines: Int,
        lineBreakMode: NSLineBreakMode,
        lineFragmentPadding: CGFloat,
        height: CGFloat,
        width: CGFloat? = nil
    ) -> UITextView {
        let container = UIView()
        container.translatesAutoresizingMaskIntoConstraints = false

        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = label
        titleLabel.font = .systemFont(ofSize: 12, weight: .medium)
        titleLabel.textColor = .secondaryLabel
        container.addSubview(titleLabel)

        let textView = UITextView()
        textView.translatesAutoresizingMaskIntoConstraints = false
        textView.font = .systemFont(ofSize: 16)
        textView.isEditable = false
        textView.layer.borderColor = UIColor.separator.cgColor
        textView.layer.borderWidth = 1
        textView.layer.cornerRadius = 8

        textView.textContainer.maximumNumberOfLines = maxLines
        textView.textContainer.lineBreakMode = lineBreakMode
        textView.textContainer.lineFragmentPadding = lineFragmentPadding
        textView.textContainerInset = .zero
        
        // Uncomment to disable TextKit 2 and use TextKit 1 (this is a workaround for a TextKit 2 crash in NSTextLineFragment).
        //
        // From WWDC2022's [What's new in TextKit and text views](https://developer.apple.com/videos/play/wwdc2022/10090/?time=557):
        // "When you explicitly call an NSLayoutManager API, the text view replaces its NSTextLayoutManager with an NSLayoutManager and reconfigures itself to use TextKit 1."
        //_ = textView.layoutManager

        container.addSubview(textView)

        var constraints = [
            titleLabel.topAnchor.constraint(equalTo: container.topAnchor),
            titleLabel.leadingAnchor.constraint(equalTo: container.leadingAnchor),

            textView.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 4),
            textView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            textView.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            textView.heightAnchor.constraint(equalToConstant: height)
        ]

        if let width {
            constraints.append(textView.widthAnchor.constraint(equalToConstant: width))
        } else {
            constraints.append(textView.trailingAnchor.constraint(equalTo: container.trailingAnchor))
        }

        NSLayoutConstraint.activate(constraints)

        stackView.addArrangedSubview(container)

        return textView
    }
}
