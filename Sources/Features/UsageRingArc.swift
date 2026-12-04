import SwiftUI

/// The clock-face sweep shared by the desktop notch and iPhone rings.
struct UsageRingArc: View {
    var fraction: CGFloat
    var inset: CGFloat
    var color: Color
    var style: StrokeStyle
    var rotation: Double = 0

    var body: some View {
        Circle()
            .inset(by: inset)
            .trim(from: 0, to: fraction)
            .stroke(color, style: style)
            .rotationEffect(.degrees(-90 + rotation))
    }
}
