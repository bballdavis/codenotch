import Foundation

/// Appearance values copied from the desktop's persisted preferences.
struct PhoneLinkRingSettings: Codable, Hashable {
    var showsRemaining = false
    var showsReading = true
    var showsWeeklyReading = false
    var weeklyRing = "off"
    var weeklyRingDashed = false
    var shutRingsWhenSpent = true
    var watchLimit = 0.50
    var criticalLimit = 0.70
    var colorTransitionStyle = "hardStep"
    var accentColor: UInt32? = nil
    var busyIndicatorStyle: String? = nil
    var surfaceStyle: String? = nil
    var resetTimeFormat: String? = nil
}
