import SwiftUI

/// Pieces side by side that go to the next line when they don't fit, like the words of a text.
struct WrapLayout: Layout {
    var spacing: CGFloat = 0
    var lineSpacing: CGFloat = 0

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(subviews, width: proposal.width ?? .infinity).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (subview, frame) in zip(subviews, arrange(subviews, width: bounds.width).frames) {
            subview.place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY), proposal: .init(frame.size))
        }
    }

    private func arrange(_ subviews: Subviews, width: CGFloat) -> (size: CGSize, frames: [CGRect]) {
        var frames: [CGRect] = []
        var lineStart = 0
        var x: CGFloat = 0, y: CGFloat = 0, lineHeight: CGFloat = 0, widest: CGFloat = 0

        func centerLine() {
            for index in lineStart..<frames.count {
                frames[index].origin.y = y + (lineHeight - frames[index].height) / 2
            }
        }

        for subview in subviews {
            // A piece wider than the line gets the whole line and wraps inside.
            let ideal = subview.sizeThatFits(.unspecified)
            let size = ideal.width > width ? subview.sizeThatFits(.init(width: width, height: nil)) : ideal
            if x > 0, x + size.width > width + 0.5 {
                centerLine()
                y += lineHeight + lineSpacing
                (x, lineHeight, lineStart) = (0, 0, frames.count)
            }
            frames.append(CGRect(origin: CGPoint(x: x, y: y), size: size))
            widest = max(widest, x + size.width)
            x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
        centerLine()
        return (CGSize(width: widest, height: y + lineHeight), frames)
    }
}
