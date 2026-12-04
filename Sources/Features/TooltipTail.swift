import SwiftUI

// Shared with the iPhone's usage card, which hangs from its notch the same way.

/// The speech-bubble tail, its point aimed at the hovered cell.
///
/// Its shoulders leave the card tangent to the card's edge. That continuous
/// tangent is what makes the two pieces read as one moulded silhouette rather
/// than a triangle pasted onto a rounded rectangle.
struct TooltipTail: Shape {
    /// Which way the card sits relative to the notch — the tip points back the
    /// other way, at the cell.
    let direction: NotchEdge.TooltipDirection

    func path(in rect: CGRect) -> Path {
        // The tip and the two ends of the base opposite it. Each curve starts
        // or finishes parallel to the card edge, rounding both joins while the
        // point stays crisp and continues to land on the hovered ring.
        let (tip, a, b, aShoulder, aTip, bTip, bShoulder):
            (CGPoint, CGPoint, CGPoint, CGPoint, CGPoint, CGPoint, CGPoint)
        switch direction {
        case .leading:   // card on the left, tip to the right
            tip = CGPoint(x: rect.maxX, y: rect.midY)
            (a, b) = (CGPoint(x: rect.minX, y: rect.minY), CGPoint(x: rect.minX, y: rect.maxY))
            aShoulder = CGPoint(x: rect.minX, y: rect.minY + rect.height * 0.25)
            aTip = CGPoint(x: rect.maxX - rect.width * 0.42, y: rect.midY - rect.height * 0.12)
            bTip = CGPoint(x: rect.maxX - rect.width * 0.42, y: rect.midY + rect.height * 0.12)
            bShoulder = CGPoint(x: rect.minX, y: rect.maxY - rect.height * 0.25)
        case .trailing:  // card on the right, tip to the left
            tip = CGPoint(x: rect.minX, y: rect.midY)
            (a, b) = (CGPoint(x: rect.maxX, y: rect.minY), CGPoint(x: rect.maxX, y: rect.maxY))
            aShoulder = CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.25)
            aTip = CGPoint(x: rect.minX + rect.width * 0.42, y: rect.midY - rect.height * 0.12)
            bTip = CGPoint(x: rect.minX + rect.width * 0.42, y: rect.midY + rect.height * 0.12)
            bShoulder = CGPoint(x: rect.maxX, y: rect.maxY - rect.height * 0.25)
        case .down:      // card below, tip upward
            tip = CGPoint(x: rect.midX, y: rect.minY)
            (a, b) = (CGPoint(x: rect.minX, y: rect.maxY), CGPoint(x: rect.maxX, y: rect.maxY))
            aShoulder = CGPoint(x: rect.minX + rect.width * 0.25, y: rect.maxY)
            aTip = CGPoint(x: rect.midX - rect.width * 0.12, y: rect.minY + rect.height * 0.42)
            bTip = CGPoint(x: rect.midX + rect.width * 0.12, y: rect.minY + rect.height * 0.42)
            bShoulder = CGPoint(x: rect.maxX - rect.width * 0.25, y: rect.maxY)
        case .up:        // card above, tip downward
            tip = CGPoint(x: rect.midX, y: rect.maxY)
            (a, b) = (CGPoint(x: rect.minX, y: rect.minY), CGPoint(x: rect.maxX, y: rect.minY))
            aShoulder = CGPoint(x: rect.minX + rect.width * 0.25, y: rect.minY)
            aTip = CGPoint(x: rect.midX - rect.width * 0.12, y: rect.maxY - rect.height * 0.42)
            bTip = CGPoint(x: rect.midX + rect.width * 0.12, y: rect.maxY - rect.height * 0.42)
            bShoulder = CGPoint(x: rect.maxX - rect.width * 0.25, y: rect.minY)
        }

        var path = Path()
        path.move(to: a)
        path.addCurve(to: tip, control1: aShoulder, control2: aTip)
        path.addCurve(to: b, control1: bTip, control2: bShoulder)
        path.closeSubpath()
        return path
    }

    /// Long in the direction it points, wide across it.
    static func size(for direction: NotchEdge.TooltipDirection) -> CGSize {
        switch direction {
        case .leading, .trailing:
            return CGSize(width: NotchLayout.tailLength, height: NotchLayout.tailHeight)
        case .up, .down:
            return CGSize(width: NotchLayout.tailHeight, height: NotchLayout.tailLength)
        }
    }
}

/// The card and its tail as a single outline.
///
/// One glass shape, not two: separate ones each grow their own rim highlight
/// and the seam shows where the tail leaves the card. Internal so the tests can
/// measure the outline.
struct TooltipSilhouette: Shape {
    /// Which side of the notch the card is on, so the tail goes on the other one.
    let direction: NotchEdge.TooltipDirection
    /// The same nudge `TooltipShell` applies to the tail view, along the card's
    /// own axis. The glass is masked by this outline, so a tail that has slid
    /// along the card to stay on its cell would otherwise be left unpainted.
    var tailOffset: CGFloat = 0
    /// The tail at a fraction of the Mac's size. The phone's card is short of
    /// height and hangs closer under its notch, so its tail is smaller.
    var tailScale: CGFloat = 1

    func path(in rect: CGRect) -> Path {
        // The two pieces are placed out of `rect` exactly the way
        // `TooltipShell.body` stacks them, so the outline keeps following the
        // card while its height animates.
        let full = TooltipTail.size(for: direction)
        let tail = CGSize(width: full.width * tailScale, height: full.height * tailScale)
        let cardRect: CGRect
        var tailRect: CGRect
        switch direction {
        case .leading:
            cardRect = CGRect(x: rect.minX, y: rect.minY,
                              width: rect.width - tail.width, height: rect.height)
            tailRect = CGRect(x: cardRect.maxX, y: rect.midY - tail.height / 2,
                              width: tail.width, height: tail.height)
        case .trailing:
            tailRect = CGRect(x: rect.minX, y: rect.midY - tail.height / 2,
                              width: tail.width, height: tail.height)
            cardRect = CGRect(x: rect.minX + tail.width, y: rect.minY,
                              width: rect.width - tail.width, height: rect.height)
        case .down:
            tailRect = CGRect(x: rect.midX - tail.width / 2, y: rect.minY,
                              width: tail.width, height: tail.height)
            cardRect = CGRect(x: rect.minX, y: rect.minY + tail.height,
                              width: rect.width, height: rect.height - tail.height)
        case .up:
            cardRect = CGRect(x: rect.minX, y: rect.minY,
                              width: rect.width, height: rect.height - tail.height)
            tailRect = CGRect(x: rect.midX - tail.width / 2, y: cardRect.maxY,
                              width: tail.width, height: tail.height)
        }
        var clampedTailOffset = tailOffset
        switch direction {
        case .leading, .trailing:
            let maxOffset = max(0, (cardRect.height / 2) - NotchLayout.cardCorner - (tail.height / 2))
            clampedTailOffset = min(max(tailOffset, -maxOffset), maxOffset)
            tailRect.origin.y += clampedTailOffset
        case .up, .down:
            let maxOffset = max(0, (cardRect.width / 2) - NotchLayout.cardCorner - (tail.width / 2))
            clampedTailOffset = min(max(tailOffset, -maxOffset), maxOffset)
            tailRect.origin.x += clampedTailOffset
        }

        return RoundedRectangle(cornerRadius: NotchLayout.cardCorner, style: .circular)
            .path(in: cardRect)
            .union(TooltipTail(direction: direction).path(in: tailRect))
    }
}
