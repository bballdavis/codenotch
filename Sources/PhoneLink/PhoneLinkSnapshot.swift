import Foundation

struct PhoneLinkSnapshot: Codable {
    struct ServerInfo: Codable {
        let name: String
        let version: String
        let generatedAt: String
        let demo: Bool
        /// A digest of everything in the snapshot except `generatedAt`. A
        /// phone sends it back to wait for the next change instead of polling;
        /// nil from a Mac that cannot wait.
        var revision: String? = nil
    }
    
    struct Provider: Codable, Identifiable {
        let id: String
        let displayName: String
        let fidelity: String
        let status: Status
        let windows: [Window]
        let headlineId: String?
        let block: Block?
        let account: Account?
        var glyph: String? = nil
        var fiveHourId: String? = nil
        var weeklyId: String? = nil
        var compactWeeklyId: String? = nil
        var weeklyExhausted: Bool? = nil
        var tokenHistory: TokenHistory? = nil
        var projects: ProjectBreakdown? = nil
        var headlineReading: String? = nil
        var headlinePace: Double? = nil
        var weeklyPace: Double? = nil
        var resetCredits: ResetCredits? = nil
        var customIcon: Data? = nil
        
        enum CodingKeys: String, CodingKey {
            case id, displayName, fidelity, status, windows, headlineId, block, account
            case glyph, fiveHourId, weeklyId, compactWeeklyId, weeklyExhausted
            case tokenHistory, projects, headlineReading, headlinePace, weeklyPace, resetCredits, customIcon
        }
        
        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(id, forKey: .id)
            try container.encode(displayName, forKey: .displayName)
            try container.encode(fidelity, forKey: .fidelity)
            try container.encode(status, forKey: .status)
            try container.encode(windows, forKey: .windows)
            try container.encodeIfPresent(glyph, forKey: .glyph)
            try container.encodeIfPresent(fiveHourId, forKey: .fiveHourId)
            try container.encodeIfPresent(weeklyId, forKey: .weeklyId)
            try container.encodeIfPresent(compactWeeklyId, forKey: .compactWeeklyId)
            try container.encodeIfPresent(weeklyExhausted, forKey: .weeklyExhausted)
            try container.encodeIfPresent(tokenHistory, forKey: .tokenHistory)
            try container.encodeIfPresent(projects, forKey: .projects)
            try container.encodeIfPresent(headlineReading, forKey: .headlineReading)
            try container.encodeIfPresent(headlinePace, forKey: .headlinePace)
            try container.encodeIfPresent(weeklyPace, forKey: .weeklyPace)
            try container.encodeIfPresent(resetCredits, forKey: .resetCredits)
            try container.encodeIfPresent(customIcon, forKey: .customIcon)
            
            if let headlineId = headlineId { try container.encode(headlineId, forKey: .headlineId) } else { try container.encodeNil(forKey: .headlineId) }
            if let block = block { try container.encode(block, forKey: .block) } else { try container.encodeNil(forKey: .block) }
            if let account = account { try container.encode(account, forKey: .account) } else { try container.encodeNil(forKey: .account) }
        }
    }

    struct ResetCredits: Codable {
        let availableCount: Int
        let nextExpiry: Date?
        let checkedAt: Date?
    }

    struct TokenHistory: Codable, Equatable {
        struct Day: Codable, Equatable, Identifiable {
            let date: String
            let tokens: Int

            var id: String { date }
        }

        var lifetime: Int? = nil
        var peak: Int? = nil
        var longestTurnSeconds: Double? = nil
        var currentStreakDays: Int? = nil
        var longestStreakDays: Int? = nil
        var today: Int? = nil
        let days: [Day]
    }

    struct ProjectBreakdown: Codable {
        struct Row: Codable {
            let name: String
            let percent: Double
            let cost: Double?
        }

        let period: String
        let currency: String
        let rows: [Row]
    }
    
    struct Status: Codable {
        let kind: String
        var since: String? = nil
        var why: String? = nil
    }
    
    struct Window: Codable, Identifiable {
        let id: String
        let label: String
        var usedFraction: Double? = nil
        var remaining: Int? = nil
        var used: Int? = nil
        var resetsAt: String? = nil
        var bandOverride: String? = nil
        var usedText: String? = nil
        var group: String? = nil
        var detail: String? = nil
        var prefersUsedText: Bool? = nil
        var paceSummary: String? = nil
        var paceMarker: Double? = nil
        var summary: String? = nil
        var paceIsDeficit: Bool? = nil
        
        enum CodingKeys: String, CodingKey {
            case id, label, usedFraction, remaining, used, resetsAt, bandOverride, usedText
            case group, detail, prefersUsedText, paceSummary, paceMarker, summary, paceIsDeficit
        }
        
        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(id, forKey: .id)
            try container.encode(label, forKey: .label)
            try container.encodeIfPresent(bandOverride, forKey: .bandOverride)
            try container.encodeIfPresent(usedText, forKey: .usedText)
            try container.encodeIfPresent(group, forKey: .group)
            try container.encodeIfPresent(detail, forKey: .detail)
            try container.encodeIfPresent(prefersUsedText, forKey: .prefersUsedText)
            try container.encodeIfPresent(paceSummary, forKey: .paceSummary)
            try container.encodeIfPresent(paceMarker, forKey: .paceMarker)
            try container.encodeIfPresent(summary, forKey: .summary)
            try container.encodeIfPresent(paceIsDeficit, forKey: .paceIsDeficit)
            
            if let usedFraction = usedFraction { try container.encode(usedFraction, forKey: .usedFraction) } else { try container.encodeNil(forKey: .usedFraction) }
            if let remaining = remaining { try container.encode(remaining, forKey: .remaining) } else { try container.encodeNil(forKey: .remaining) }
            if let used = used { try container.encode(used, forKey: .used) } else { try container.encodeNil(forKey: .used) }
            if let resetsAt = resetsAt { try container.encode(resetsAt, forKey: .resetsAt) } else { try container.encodeNil(forKey: .resetsAt) }
        }
    }
    
    struct Block: Codable {
        let reason: String
        let resetsAt: String?
    }
    
    struct Account: Codable {
        let plan: String
        let source: String
    }
    
    struct Session: Codable, Identifiable {
        let id: String
        let name: String
        let detail: String
        let state: String
        let waitingFor: String?
        let since: String?
        var providerID: String? = nil
        
        enum CodingKeys: String, CodingKey {
            case id, name, detail, state, waitingFor, since, providerID
        }
        
        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(id, forKey: .id)
            try container.encode(name, forKey: .name)
            try container.encode(detail, forKey: .detail)
            try container.encode(state, forKey: .state)
            try container.encodeIfPresent(providerID, forKey: .providerID)
            
            if let waitingFor = waitingFor { try container.encode(waitingFor, forKey: .waitingFor) } else { try container.encodeNil(forKey: .waitingFor) }
            if let since = since { try container.encode(since, forKey: .since) } else { try container.encodeNil(forKey: .since) }
        }
    }
    
    var server: ServerInfo
    let providers: [Provider]
    let sessions: [Session]
    var ringSettings: PhoneLinkRingSettings? = nil
}
