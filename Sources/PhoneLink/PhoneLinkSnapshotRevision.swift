import CryptoKit
import Foundation

// CodeNotchLive additions to the Phone Link snapshot builder, kept out of
// PhoneLinkSnapshotBuilder.swift so upstream changes to that file merge
// cleanly. See docs/upstream-sync.md.
extension PhoneLinkSnapshotBuilder {
    /// The last snapshot built, for readers that can share one.
    @MainActor private static var recent: (built: ContinuousClock.Instant, data: Data)?

    /// The snapshot as sent. `reuseWithin` lets readers that arrive together
    /// share one build: every waiting phone reads again each half second.
    @MainActor
    static func currentData(store: UsageStore, fleet: NotchFleet, preferences: Preferences,
                            reuseWithin: Duration = .zero) -> Data? {
        if let recent, ContinuousClock.now - recent.built < reuseWithin { return recent.data }
        let data = encode(current(store: store, fleet: fleet, preferences: preferences))
        if let data { recent = (.now, data) }
        return data
    }

    /// The snapshot as sent, stamped with its revision.
    static func encode(_ snapshot: PhoneLinkSnapshot) -> Data? {
        var stamped = snapshot
        stamped.server.revision = revision(of: snapshot)
        return try? JSONEncoder().encode(stamped)
    }

    /// What a waiting phone compares: the snapshot without its timestamp, so
    /// two builds of unchanged readings agree and any changed field doesn't.
    static func revision(of snapshot: PhoneLinkSnapshot) -> String? {
        var content = snapshot
        let server = snapshot.server
        content.server = .init(name: server.name, version: server.version, generatedAt: "", demo: server.demo)
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        guard let data = try? encoder.encode(content) else { return nil }
        return SHA256.hash(data: data).prefix(16).map { String(format: "%02x", $0) }.joined()
    }

    /// Pace markers move with the clock. Kept to the precision the pace
    /// summary is written at; with pace read on the minute (see `build`), the
    /// clock alone changes the revision at most once a minute.
    static func quantizedPace(_ fraction: Double?) -> Double? {
        fraction.map { ($0 * 1000).rounded() / 1000 }
    }
}
