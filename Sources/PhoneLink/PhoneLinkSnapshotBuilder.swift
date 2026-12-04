import Foundation

struct PhoneLinkSnapshotBuilder {
    @MainActor
    static func current(store: UsageStore, fleet: NotchFleet, preferences: Preferences) -> Data? {
        let readings = AppDelegate.drawn(store.snapshots,
                                        weekly: preferences.weeklyHeadline,
                                        paced: preferences.claudeDailyPaceRing,
                                        fullest: preferences.fullestLimitHeadline)
        let snapshot = build(
            snapshots: readings.map { Costs.decorate($0) },
            sessions: fleet.sessions,
            disconnected: store.disconnected,
            order: preferences.providerOrder,
            serverName: PhoneLinkNetwork.getComputerName(),
            serverVersion: (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "1.0.0",
            now: .now,
            ringSettings: preferences.phoneLinkRingSettings,
            originalSnapshots: store.snapshots,
            projects: projectBreakdowns(for: readings),
            showsPace: preferences.showUsagePace
        )
        return try? JSONEncoder().encode(snapshot)
    }

    @MainActor
    private static func projectBreakdowns(for snapshots: [ProviderSnapshot]) -> [String: PhoneLinkSnapshot.ProjectBreakdown] {
        var result: [String: PhoneLinkSnapshot.ProjectBreakdown] = [:]
        for snapshot in snapshots where snapshot.kind != .localRuntime {
            guard let model = CostModels.model(for: snapshot.id), model.state == .ready,
                  let period = model.rowsPeriod else { continue }
            let rows = model.rows.prefix(CostSection.maxRows).compactMap { row -> PhoneLinkSnapshot.ProjectBreakdown.Row? in
                guard row.pct.isFinite else { return nil }
                return .init(name: row.displayName, percent: row.pct,
                             cost: row.cost.flatMap { $0.isFinite ? $0 : nil })
            }
            if !rows.isEmpty {
                result[snapshot.id] = .init(period: period, currency: PriceTable.shared.currency, rows: rows)
            }
        }
        return result
    }

    static func formatISO(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(secondsFromGMT: 0)
        f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss'Z'"
        return f.string(from: date)
    }

    static func build(
        snapshots: [ProviderSnapshot],
        sessions: [String: [AgentSession]],
        disconnected: Set<String>,
        order: [String],
        serverName: String,
        serverVersion: String,
        now: Date,
        ringSettings: PhoneLinkRingSettings? = nil,
        originalSnapshots: [ProviderSnapshot]? = nil,
        projects: [String: PhoneLinkSnapshot.ProjectBreakdown] = [:],
        showsPace: Bool = false
    ) -> PhoneLinkSnapshot {
        let server = PhoneLinkSnapshot.ServerInfo(
            name: serverName,
            version: serverVersion,
            generatedAt: formatISO(now),
            demo: false
        )
        
        var providers: [PhoneLinkSnapshot.Provider] = []
        var orderedSnaps = snapshots
        
        if !order.isEmpty {
            orderedSnaps.sort { a, b in
                let aIndex = order.firstIndex(of: a.providerID) ?? Int.max
                let bIndex = order.firstIndex(of: b.providerID) ?? Int.max
                return aIndex < bIndex
            }
        }
        
        let original = Dictionary((originalSnapshots ?? []).map { ($0.id, $0) },
                                  uniquingKeysWith: { first, _ in first })
        for snap in orderedSnaps {
            if disconnected.contains(snap.providerID) { continue }
            if snap.kind == .localRuntime { continue }
            
            var kindStr = "ok"
            var sinceStr: String? = nil
            var whyStr: String? = nil
            
            switch snap.status {
            case .ok: kindStr = "ok"
            case .stale(let since): 
                kindStr = "stale"
                sinceStr = formatISO(since)
            case .needsAuth, .signedOutByOwner: kindStr = "needsAuth"
            case .accessDenied: kindStr = "accessDenied"
            case .unsupported(let why):
                kindStr = "unsupported"
                whyStr = why
            case .error(let why):
                kindStr = "error"
                whyStr = why
            }
            
            let status = PhoneLinkSnapshot.Status(kind: kindStr, since: sinceStr, why: whyStr)
            
            let showsRemaining = ringSettings?.showsRemaining ?? false
            let windows = snap.windows.map { w in
                let pace = showsPace ? w.usagePace(now: now) : nil
                return PhoneLinkSnapshot.Window(
                    id: w.id,
                    label: w.label,
                    usedFraction: w.usedFraction,
                    remaining: w.remaining,
                    used: w.used,
                    resetsAt: w.resetsAt.map { formatISO($0) },
                    bandOverride: w.bandOverride?.rawValue,
                    usedText: w.usedText,
                    group: w.group,
                    detail: w.detail,
                    prefersUsedText: w.prefersUsedText ? true : nil,
                    paceSummary: pace?.summary,
                    paceMarker: showsPace ? w.paceMarkerFraction(now: now, showingRemaining: showsRemaining) : nil,
                    summary: w.summary(showingRemaining: showsRemaining),
                    paceIsDeficit: pace?.isDeficit
                )
            }
            
            let block = snap.block.map { b in
                PhoneLinkSnapshot.Block(reason: b.reason, resetsAt: b.resetsAt.map { formatISO($0) })
            }
            
            let account = snap.plan.map { PhoneLinkSnapshot.Account(plan: $0, source: "Codenotch") }
            
            let p = PhoneLinkSnapshot.Provider(
                id: snap.id,
                displayName: snap.displayName,
                fidelity: String(describing: snap.fidelity),
                status: status,
                windows: windows,
                headlineId: snap.headlineID,
                block: block,
                account: account,
                glyph: snap.glyph.rawValue,
                fiveHourId: (original[snap.id] ?? snap).fiveHourWindow?.id,
                weeklyId: snap.weeklyWindow?.id,
                compactWeeklyId: (original[snap.id] ?? snap).weeklyLimitWindow?.id,
                weeklyExhausted: snap.block?.isWeeklyExhaustion == true,
                tokenHistory: (snap.tokenUsage ?? snap.customUsageHistory?.codexUsage).map {
                    tokenHistory($0, now: now)
                },
                projects: projects[snap.id],
                headlineReading: snap.hasReading ? snap.headlineText(showingRemaining: showsRemaining) : "—",
                headlinePace: showsPace ? snap.headline?.paceMarkerFraction(now: now, showingRemaining: showsRemaining) : nil,
                weeklyPace: showsPace ? snap.weeklyLimitWindow?.paceMarkerFraction(now: now, showingRemaining: showsRemaining) : nil,
                resetCredits: snap.availableResetCredits(at: now).map {
                    .init(availableCount: $0.availableCount, nextExpiry: $0.nextExpiry, checkedAt: $0.checkedAt)
                },
                customIcon: snap.customIconFilename.flatMap { CustomIconStore.phoneThumbnail(filename: $0) }
            )
            providers.append(p)
        }
        
        let sessionsOut = sessions.keys.sorted().flatMap { providerID in
            (sessions[providerID] ?? []).map { session -> PhoneLinkSnapshot.Session in
                let state: String
                switch session.state {
                case .busy: state = "busy"
                case .waiting: state = "waiting"
                case .success: state = "success"
                case .idle: state = "idle"
                }
                return .init(id: session.id, name: session.name, detail: session.detail,
                             state: state, waitingFor: session.waitingFor, since: formatISO(session.since),
                             providerID: providerID)
            }
        }
        
        return PhoneLinkSnapshot(server: server, providers: providers, sessions: sessionsOut,
                                 ringSettings: ringSettings)
    }

    private static func tokenHistory(_ usage: CodexTokenUsage, now: Date) -> PhoneLinkSnapshot.TokenHistory {
        let summary = usage.summary
        return .init(lifetime: summary?.lifetimeTokens, peak: summary?.peakDailyTokens,
                     longestTurnSeconds: summary?.longestRunningTurnSeconds.flatMap { $0.isFinite ? $0 : nil },
                     currentStreakDays: summary?.currentStreakDays, longestStreakDays: summary?.longestStreakDays,
                     today: usage.usageToday(now: now),
                     days: usage.last30Days(now: now).map { .init(date: $0.startDate, tokens: $0.tokens) })
    }
}
