import Foundation

/// The optional private-network address advertised to phones instead of the Mac.
struct PhoneLinkRelay: Equatable {
    let host: String
    let port: Int

    var address: String { "\(host):\(port)" }

    init?(_ input: String) {
        let value = input.trimmingCharacters(in: .whitespacesAndNewlines)
        let rawURL = value.hasPrefix("http://") ? value : "http://\(value)"
        guard let url = URLComponents(string: rawURL), url.scheme == "http",
              url.user == nil, url.password == nil, url.query == nil, url.fragment == nil,
              url.path.isEmpty || url.path == "/",
              let host = url.host, PhoneLinkNetwork.isPrivateIPv4(host),
              let port = url.port, (1...65535).contains(port) else { return nil }
        let octets = host.split(separator: ".", omittingEmptySubsequences: false)
        guard octets.count == 4, octets.allSatisfy({ part in
            UInt8(part).map { String($0) == part } ?? false
        }) else { return nil }
        self.host = host
        self.port = port
    }

    func isReachable() async -> Bool {
        guard let url = URL(string: "http://\(address)/health") else { return false }
        let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 4)
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse else { return false }
        return Self.isRelayHealth(data, response: http)
    }

    static func isRelayHealth(_ data: Data, response: HTTPURLResponse) -> Bool {
        struct Health: Decodable { let ok: Bool; let app: String; let api: Int }
        guard response.statusCode == 200,
              response.value(forHTTPHeaderField: "X-CodeNotch-Relay") == "1",
              let health = try? JSONDecoder().decode(Health.self, from: data) else { return false }
        return health.ok && health.app == "codenotch" && health.api == 3
    }
}
