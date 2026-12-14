import SwiftUI

/// A label on the left and a quieter value on the right — the row shape the
/// design frame uses throughout.
struct SplitRow<Accessory: View>: View {
    let leading: String
    let trailing: String
    var leadingColor: Color = Palette.textPrimary
    var trailingColor: Color? = nil
    /// Sits immediately before the trailing text, inside the same group, so it
    /// travels with the word instead of drifting to the middle of the row.
    @ViewBuilder var accessory: () -> Accessory
    @Environment(\.tooltipSecondaryInk) private var secondaryInk
    @Environment(\.typographyScale) private var typographyScale

    var body: some View {
        HStack(spacing: NotchLayout.splitRowGap) {
            Text(leading).foregroundStyle(leadingColor)
            Spacer(minLength: 0)
            HStack(spacing: NotchLayout.statusDotGap) {
                accessory()
                Text(trailing).foregroundStyle(trailingColor ?? secondaryInk)
            }
        }
        .font(Typography.cardBody(scale: typographyScale))
        .lineLimit(1)
    }
}

extension SplitRow where Accessory == EmptyView {
    init(leading: String,
         trailing: String,
         leadingColor: Color = Palette.textPrimary,
         trailingColor: Color? = nil) {
        self.init(leading: leading, trailing: trailing,
                  leadingColor: leadingColor, trailingColor: trailingColor,
                  accessory: { EmptyView() })
    }
}

/// The tick's leading edge for a 0...1 position along a track, kept on the
/// track: at either end the tick stops against the edge instead of hanging
/// halfway off it. Internal so the tests can pin the ends.
func paceMarkerX(position: Double, trackWidth: CGFloat, markerWidth: CGFloat) -> CGFloat {
    min(max(CGFloat(position) * trackWidth - markerWidth / 2, 0),
        max(trackWidth - markerWidth, 0))
}

/// The tick on a window's bar marking the share of the cycle elapsed — where
/// the fill *should* be, so a glance says whether the burn is ahead of the
/// clock or behind it. Taller than the bar, so its ends land on the card's
/// own background, and edged (see `PaceTick`) for the part over the fill.
/// Drawn as an overlay on the bar rather than inside it: inside the bar's
/// `ZStack` it set the stack's height, and the bar grew to the tick's height
/// instead of the tick sticking out of the bar.
/// Hidden from VoiceOver: the pace line below the bar already says it in words.
private struct PaceMarker: View {
    /// 0...1 from the leading edge, on the bar's own terms — see
    /// `LimitWindow.paceMarkerFraction`.
    let position: Double
    let trackWidth: CGFloat
    @Environment(\.displayScale) private var displayScale
    /// The width `PaceTick` draws, so the tick is centred on its own size.
    private var width: CGFloat { Design.devicePixels(Design.px(2), scale: displayScale) }

    var body: some View {
        // Whole points, so it overhangs the bar evenly above and below: 2pt
        // each side, so the ends clear the bar's edge as well as the bar.
        PaceTick(width: width, length: (NotchLayout.barHeight + Design.px(11)).rounded())
            .offset(x: paceMarkerX(position: position, trackWidth: trackWidth, markerWidth: width))
            .accessibilityHidden(true)
    }
}

/// The standard desktop quota row, allowed to take the width offered by either surface.
struct MeteredLimitRow: View {
    let label: String
    let reset: String
    let summary: Text
    let progress: Double?
    let barColor: Color
    let marker: Double?

    @Environment(\.typographyScale) private var typographyScale

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SplitRow(leading: label, trailing: reset)
            if let progress {
                GeometryReader { geometry in
                    let width = geometry.size.width
                    let fillWidth = min(width, max(NotchLayout.barHeight, width * min(max(0, progress), 1)))
                    ZStack(alignment: .leading) {
                        Capsule().fill(Palette.barTrack)
                        Capsule().fill(barColor).frame(width: fillWidth)
                    }
                    .overlay(alignment: .leading) {
                        if let marker { PaceMarker(position: marker, trackWidth: width) }
                    }
                }
                .frame(height: NotchLayout.barHeight)
                .padding(.top, NotchLayout.labelToBar)
            }
            summary
                .font(Typography.cardBody(scale: typographyScale))
                .foregroundStyle(Palette.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .padding(.top, NotchLayout.barToUsed)
        }
    }
}

enum UsageFormat {
    static func tokens(_ value: Int?) -> String {
        guard let value else { return "—" }
        switch value {
        case 1_000_000_000...:
            return String(format: "%.2fB", locale: Locale(identifier: "en_US_POSIX"),
                          Double(value) / 1_000_000_000)
        case 1_000_000...:
            return String(format: "%.1fM", locale: Locale(identifier: "en_US_POSIX"),
                          Double(value) / 1_000_000)
        case 1_000...:
            return String(format: "%.0fK", locale: Locale(identifier: "en_US_POSIX"),
                          Double(value) / 1_000)
        default:
            return "\(value)"
        }
    }

    static func duration(seconds: Double?) -> String {
        guard let seconds, seconds.isFinite, seconds > 0 else { return "—" }
        let minutes = max(1, Int((seconds / 60).rounded()))
        let hours = minutes / 60
        let remainder = minutes % 60
        if hours > 0 {
            return remainder == 0 ? "\(hours)h" : "\(hours)h \(remainder)m"
        }
        return "\(minutes)m"
    }

    static func days(_ value: Int?) -> String {
        guard let value else { return "—" }
        return "\(value)d"
    }
}

struct CodexDailyUsageChart<Bucket: Identifiable>: View {
    let buckets: [Bucket]
    let maximum: Int
    let tokens: KeyPath<Bucket, Int>
    @Environment(\.tooltipSecondaryInk) private var secondaryInk

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .bottomLeading) {
                Rectangle()
                    .fill(Palette.ringTrack)
                    .frame(height: NotchLayout.hairline)

                HStack(alignment: .bottom, spacing: Design.px(4)) {
                    ForEach(buckets) { bucket in
                        RoundedRectangle(cornerRadius: Design.px(3), style: .continuous)
                            .fill(secondaryInk)
                            .frame(maxWidth: .infinity)
                            .frame(height: proxy.size.height
                                   * CGFloat(max(0, bucket[keyPath: tokens])) / CGFloat(max(maximum, 1)))
                            .accessibilityValue("\(bucket[keyPath: tokens]) tokens")
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            }
        }
        .frame(height: NotchLayout.codexChartHeight)
        .clipped()
    }
}

/// Unused rate-limit resets on this account.
struct UsageResetCreditsSection: View {
    let availableCount: Int
    let nextExpiry: Date?
    let checkedAt: Date?
    let now: Date
    @Environment(\.tooltipSecondaryInk) private var secondaryInk
    @Environment(\.typographyScale) private var typographyScale

    private var countText: String {
        switch availableCount {
        case 0: return L10n.t("No unused resets")
        case 1: return L10n.t("1 unused reset")
        case let n: return L10n.t("\(n) unused resets")
        }
    }

    private var observedCountText: String {
        guard let checkedAt else { return countText }
        return L10n.t("\(countText) · \(ElapsedCopy.ago(since: checkedAt, now: now))")
    }

    private var expiryText: String? {
        guard availableCount > 0, let date = nextExpiry, date > now else {
            return nil
        }
        let stamp = Self.stamp(for: date, now: now)
        return availableCount > 1
            ? L10n.t("Next expires \(stamp)")
            : L10n.t("Expires \(stamp)")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Rectangle()
                .fill(Palette.ringTrack)
                .frame(height: NotchLayout.hairline)
                .padding(.top, NotchLayout.codexUsageTop)

            VStack(alignment: .leading, spacing: 0) {
                Text(checkedAt == nil
                     ? L10n.t("Unused resets") : L10n.t("Unused resets (cached)"))
                    .font(Typography.cardBody(scale: typographyScale))
                    .fontWeight(.semibold)
                    .foregroundStyle(Palette.textPrimary)
                    .padding(.top, NotchLayout.blockSpacing)

                Text(observedCountText)
                    .font(Typography.cardBody(scale: typographyScale))
                    .foregroundStyle(Palette.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.top, NotchLayout.codexUsageRowGap)

                if let expiryText {
                    Text(expiryText)
                        .font(Typography.cardBody(scale: typographyScale))
                        .foregroundStyle(secondaryInk)
                        .lineLimit(1)
                        .padding(.top, NotchLayout.codexUsageRowGap)
                }
            }
            .frame(height: NotchLayout.codexResetCreditsHeight, alignment: .top)
        }
    }

    /// Same date templates `ResetCopy` uses past the hour, so this line and
    /// the quota rows agree on what "soon" looks like.
    private static func stamp(for date: Date, now: Date, calendar: Calendar = .current) -> String {
        let template = ResetCopy.daysApart(from: now, to: date, calendar: calendar) >= 7
            ? "MMM d" : "E j:mm"
        return ResetCopy.formatter(template: template, calendar: calendar,
                                   locale: L10n.locale).string(from: date)
    }
}

/// The regular Liquid Glass material follows the desktop behind it. A dark
/// system appearance is not a guarantee of a dark result: a light wallpaper
/// can still make the card pale enough to erase secondary copy. Keep that
/// adaptive material, but give reading surfaces a stable dark base in this
/// one case.
enum TooltipGlassContrast {
    static func needsReadableDim(surfaceStyle: NotchSurfaceStyle,
                                 colorScheme: ColorScheme,
                                 reduceTransparency: Bool = false) -> Bool {
        surfaceStyle.effective == .glass && colorScheme == .dark && !reduceTransparency
    }

    static func dim(surfaceStyle: NotchSurfaceStyle, colorScheme: ColorScheme,
                    reduceTransparency: Bool = false) -> Color? {
        switch surfaceStyle.effective {
        case .darkGlass: return Palette.darkGlassTooltipDim
        case .dock: return Palette.dockCardDim
        case .glass, .solid: break
        }
        return needsReadableDim(surfaceStyle: surfaceStyle, colorScheme: colorScheme,
                                reduceTransparency: reduceTransparency)
            ? Palette.liquidGlassTooltipDim : nil
    }

    /// Every card that is dark glass rather than opaque black takes the
    /// lighter secondary ink: its card is never as dark as the black the
    /// frame's #808080 was sampled on. Reduce transparency paints these
    /// surfaces solid, so it keeps the frame's ink.
    static func secondaryInk(surfaceStyle: NotchSurfaceStyle, colorScheme: ColorScheme,
                             reduceTransparency: Bool = false) -> Color {
        guard !reduceTransparency else { return Palette.textSecondary }
        switch surfaceStyle.effective {
        case .darkGlass, .dock:
            return Palette.readableTooltipTextSecondary
        case .glass, .solid:
            return needsReadableDim(surfaceStyle: surfaceStyle, colorScheme: colorScheme)
                ? Palette.readableTooltipTextSecondary : Palette.textSecondary
        }
    }
}

struct TooltipHeader<Mark: View>: View {
    let title: String
    /// The account's named tier, when the provider publishes one.
    var subtitle: String?
    /// Sits on the header's own line, so saying when a reading was taken costs
    /// the card no extra height.
    var note: String?
    /// A control belonging to the surface rather than to the provider, put at
    /// the end of the header line. The notch has none — its card is a tooltip,
    /// and nothing in it is clickable — so this is nil there and the header is
    /// exactly what it always was.
    var accessory: AnyView?
    @ViewBuilder let mark: Mark
    @Environment(\.tooltipSecondaryInk) private var secondaryInk
    @Environment(\.typographyScale) private var typographyScale

    var body: some View {
        HStack(alignment: .center, spacing: NotchLayout.headerGap) {
            mark
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 0) {
                    Text(title)
                        .font(Typography.cardTitle(scale: typographyScale))
                        .foregroundStyle(Palette.textPrimary)
                        // The title names the model; a long note yields before it does.
                        .layoutPriority(1)
                    if let note {
                        Spacer(minLength: Design.px(20))
                        Text(note)
                            .font(Typography.cardBody(scale: typographyScale))
                            .foregroundStyle(secondaryInk)
                            .lineLimit(1)
                    }
                    // On the title's own line rather than centred on the
                    // whole block, so a provider that names a tier under its
                    // title puts the accessory exactly where one that does
                    // not puts it.
                    if let accessory {
                        Spacer(minLength: Design.px(20))
                        accessory
                    }
                }
                if let subtitle {
                    Text(subtitle)
                        .font(Typography.cardBody(scale: typographyScale))
                        .foregroundStyle(secondaryInk)
                        .lineLimit(1)
                }
            }
        }
    }
}

/// The ring beside a session's status.
///
/// Turning while the agent is working, still when it is not — so the row says
/// what is happening before the word is read.
struct StatusRing: View {
    let state: AgentSession.State
    let color: Color

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// One turn, in seconds. Slow enough to read as deliberate rather than as
    /// something struggling.
    private static let period: Double = 1.4

    var body: some View {
        Group {
            switch state {
            case .busy:
                if reduceMotion {
                    // Still, but still three-quarters: the gap alone says
                    // "in progress" without anything moving.
                    ring(trim: 0.75)
                } else {
                    // A timeline rather than `repeatForever`. An endless
                    // animation has to be cancelled to stop, and setting the
                    // value it is already heading towards does not cancel it —
                    // which is exactly how the refresh ring here once span for
                    // ever. Derived from the clock, it simply stops being drawn.
                    TimelineView(.animation) { context in
                        ring(trim: 0.75)
                            .rotationEffect(.degrees(angle(at: context.date)))
                    }
                }
            case .waiting, .success:
                // Half a ring, held still: blocked, not progressing. (Or a full ring for success).
                // Wait, if we want success to be a full ring, we can use 1.0 trim for success.
                ring(trim: state == .success ? 1.0 : 0.5)
            case .idle:
                ring(trim: 1)
            }
        }
        .frame(width: NotchLayout.statusDot, height: NotchLayout.statusDot)
    }

    private func ring(trim: CGFloat) -> some View {
        Circle()
            .trim(from: 0, to: trim)
            .stroke(color,
                    style: StrokeStyle(lineWidth: NotchLayout.statusDotStroke, lineCap: .round))
            // Start the gap at the top, where the eye lands first.
            .rotationEffect(.degrees(-90))
    }

    private func angle(at date: Date) -> Double {
        let turns = date.timeIntervalSinceReferenceDate / Self.period
        return turns.truncatingRemainder(dividingBy: 1) * 360
    }
}

