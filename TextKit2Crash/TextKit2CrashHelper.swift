//
//  TextKit2CrashHelper.swift
//  TextKit2Crash
//
//  Created by Bruno Sylvain on 1/29/26.
//

import UIKit

/// Helper class for reproducing TextKit 2 crash in NSTextLineFragment.
/// This creates attributed strings that trigger crashes when rendered with TextKit 2.
///
/// The crash occurs with complex attributed strings containing mixed fonts, paragraph styles,
/// and tab stops. The specific trigger appears to be tab characters with list paragraph styles
/// combined with bullet characters.
///
/// Crash signature: NSMutableRLEArray objectAtIndex:effectiveRange:: Out of bounds
@MainActor
enum TextKit2CrashHelper {

    private static var updateTimer: Timer?
    private static var isRunning = false

    /// Rapidly updates all UITextView instances in the view hierarchy with random portions
    /// of the crash-inducing attributed string to trigger the NSTextLineFragment crash.
    ///
    /// - Parameters:
    ///   - view: The root view to search for text views
    ///   - iterations: Number of update cycles
    ///   - interval: Time between updates in seconds
    ///   - completion: Called when all iterations complete (true) or stopped early (false)
    static func rapidlyUpdateTextKitViews(
        in view: UIView,
        iterations: Int = 1000,
        interval: TimeInterval = 0.01,
        completion: (@MainActor (Bool) -> Void)? = nil
    ) {
        guard !isRunning else {
            print("[TextKit2Crash] Test already running")
            return
        }

        isRunning = true
        let textViews = findAllTextViews(in: view)

        guard !textViews.isEmpty else {
            print("[TextKit2Crash] No text views found")
            isRunning = false
            completion?(false)
            return
        }

        nonisolated(unsafe) let fullAttributedString = makeCrashingAttributedString()
        var currentIteration = 0

        print("[TextKit2Crash] Starting test with \(iterations) iterations, interval=\(interval)s")
        print("[TextKit2Crash] Found \(textViews.count) text views")
        print("[TextKit2Crash] Base attributed string length: \(fullAttributedString.length)")

        updateTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [textViews] _ in
            MainActor.assumeIsolated {
                currentIteration += 1

                if currentIteration > iterations {
                    updateTimer?.invalidate()
                    updateTimer = nil
                    isRunning = false
                    print("[TextKit2Crash] Completed \(iterations) iterations without crash")
                    completion?(true)
                    return
                }

                if currentIteration.isMultiple(of: 100) {
                    print("[TextKit2Crash] Progress: \(currentIteration)/\(iterations) iterations")
                }

                for (index, textView) in textViews.enumerated() {
                    let attributedString = randomAttributedSubstring(from: fullAttributedString)
                    let preview = attributedString.string.prefix(30).replacingOccurrences(of: "\n", with: "\\n")
                    print("[TextKit2Crash] Iteration \(currentIteration): UITextView[\(index)] length=\(attributedString.length) text=\"\(preview)...\"")

                    // Try multiple layout invalidation patterns to increase crash likelihood
                    textView.attributedText = attributedString

                    // Resize the text view to trigger re-layout (simulates cell reuse)
                    let originalFrame = textView.frame
                    textView.frame = CGRect(
                        x: originalFrame.origin.x,
                        y: originalFrame.origin.y,
                        width: originalFrame.width + CGFloat.random(in: -5...5),
                        height: originalFrame.height
                    )

                    textView.setNeedsLayout()
                    textView.layoutIfNeeded()

                    // Restore original frame
                    textView.frame = originalFrame
                    textView.setNeedsLayout()
                    textView.layoutIfNeeded()

                    // Force text layout manager to process if using TextKit 2
                    if let textLayoutManager = textView.textLayoutManager {
                        textLayoutManager.ensureLayout(for: textLayoutManager.documentRange)
                    }

                    textView.setNeedsDisplay()
                }
            }
        }
    }

    /// Stops the test if running.
    static func stopTest() {
        updateTimer?.invalidate()
        updateTimer = nil
        isRunning = false
    }

    // MARK: - Private Helpers

    private static func findAllTextViews(in view: UIView) -> [UITextView] {
        var result: [UITextView] = []

        if let textView = view as? UITextView {
            result.append(textView)
        }

        for subview in view.subviews {
            result.append(contentsOf: findAllTextViews(in: subview))
        }

        return result
    }

    private static func randomAttributedSubstring(from attributedString: NSAttributedString) -> NSAttributedString {
        let length = attributedString.length
        guard length > 0 else { return attributedString }

        // 30% chance to use full string
        if Int.random(in: 0..<10) < 3 {
            return attributedString
        }

        // Otherwise, use a random substring
        let startIndex = Int.random(in: 0..<length)
        let maxLength = length - startIndex
        let substringLength = Int.random(in: 1...max(1, maxLength))

        return attributedString.attributedSubstring(from: NSRange(location: startIndex, length: substringLength))
    }

    /// Creates a minimal attributed string to isolate the TextKit 2 crash trigger.
    private static func makeCrashingAttributedString() -> NSAttributedString {
        let result = NSMutableAttributedString()

        let regularFont = UIFont.systemFont(ofSize: 16)

        // List paragraph style with specific head indent and tab stops
        let listParagraphStyle = NSMutableParagraphStyle()
        listParagraphStyle.lineSpacing = 0
        listParagraphStyle.paragraphSpacing = 8
        listParagraphStyle.headIndent = 31
        listParagraphStyle.tabStops = [
            NSTextTab(textAlignment: .right, location: 23),
            NSTextTab(textAlignment: .left, location: 31)
        ]

        // Simple text
        result.append(NSAttributedString(
            string: "Hello",
            attributes: [.font: regularFont]
        ))

        // CRASH TRIGGER: Tab characters with list paragraph style
        result.append(NSAttributedString(
            string: "\t\t\t",
            attributes: [.font: regularFont, .paragraphStyle: listParagraphStyle]
        ))

        return result
    }
}
