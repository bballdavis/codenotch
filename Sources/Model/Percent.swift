import Foundation

/// How percentages read.
///
/// Whole percents above one — "12%", "104%" — because decimals there are
/// noise. Below one, whole percents collapse a real reading into "0%", the one
/// number that looks most like "nothing used", so both halves gain a tenth of
/// a percent and still add up: 0.3% used is 99.7% left. A tenth of nothing
/// says so rather than pretending to be zero.
enum Percent {
    /// The two halves of a used-fraction, as display text.
    static func halves(for fraction: Double) -> (used: String, left: String) {
        let value = fraction * 100
        let fractional = (value > 0 && value < 1) || (value > 99 && value < 100)
        guard fractional else {
            // The left half derives from the *rounded* used half, not from the
            // raw value — 9.5% used is "10% Used · 90% left", because that is
            // how the dashboard the user is comparing against does the maths.
            let used = Int(value.rounded())
            return ("\(used)", "\(max(0, 100 - used))")
        }
        let left = max(0, 100 - value)
        // "<0.1" has no number to subtract from a hundred, so the far half
        // makes the same claim from its own end: ">99.9".
        return (small(value), left > 99.9 ? ">99.9" : small(left))
    }

    /// One percentage, as display text — the ring's label.
    static func text(for fraction: Double) -> String {
        let value = fraction * 100
        guard value > 0, value < 1 else { return "\(Int(value.rounded()))" }
        return small(value)
    }

    /// One percentage with no decimals, for the menu bar, where a tenth is
    /// noise at a glance. Rounding never lands on the two figures that would
    /// say something else happened: "0" when a little has been used, or "100"
    /// while there is still room.
    static func whole(for fraction: Double) -> String {
        let value = max(0, fraction * 100)
        if value > 0, value < 1 { return "<1" }
        if value > 99, value < 100 { return "99" }
        return "\(Int(value.rounded()))"
    }

    /// The same figure from the other end, for a menu bar set to read what is
    /// left. Derived from the *rounded* used half, the rule `halves` follows,
    /// so the bar and the tooltip under it never disagree by a point — and
    /// with `whole`'s two guards answered from this end: a window barely
    /// touched says ">99" rather than a full hundred, and one with a little
    /// left says "<1" rather than "0".
    static func wholeRemaining(for fraction: Double) -> String {
        let value = max(0, fraction * 100)
        if value > 0, value < 1 { return ">99" }
        if value > 99, value < 100 { return "<1" }
        return "\(max(0, 100 - Int(value.rounded())))"
    }

    /// The share of the allowance the meters draw: spent by default, what is
    /// left when the notch is set that way. The one rule behind the ring's
    /// sweep, the card's bars, and every flipped figure — callers clamp to
    /// what they draw, so an overspent limit reads empty rather than
    /// negative. Bands and pace never come through here: how bad a reading
    /// is, and whether it is ahead of the clock, are questions about what
    /// was spent, whichever end the meters draw from.
    static func metered(_ fraction: Double, showingRemaining: Bool) -> Double {
        showingRemaining ? 1 - fraction : fraction
    }

    private static func small(_ value: Double) -> String {
        if value <= 0 { return "0" }
        let tenths = (value * 10).rounded() / 10
        if tenths < 0.1 { return "<0.1" }
        if tenths > 99.9 { return ">99.9" }
        // Fixed locale: the decimal point is not up to the system settings,
        // any more than "%" is.
        return String(format: "%.1f", locale: Locale(identifier: "en_US_POSIX"), tenths)
    }
}
