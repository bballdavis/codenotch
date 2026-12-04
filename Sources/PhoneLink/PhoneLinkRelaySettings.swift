import SwiftUI

struct PhoneLinkRelaySettings: View {
    @ObservedObject var preferences: Preferences
    @State private var draft = ""
    @State private var isChecking = false
    @State private var error: String?

    var body: some View {
        Section {
            TextField("Private address and port", text: $draft, prompt: Text("192.168.1.10:8789"))
                .disabled(isChecking)
            HStack {
                Button(isChecking ? "Checking…" : "Link Relay") { link() }
                    .disabled(isChecking || !preferences.phoneLinkEnabled || draft.isEmpty)
                if let relay = preferences.phoneLinkRelay {
                    Text("Linked to \(relay.address)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Button("Unlink") {
                        preferences.phoneLinkRelayAddress = ""
                        error = nil
                    }
                    .disabled(isChecking)
                }
            }
            if let error {
                Label(error, systemImage: "exclamationmark.circle")
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text("Relay")
        } footer: {
            Text("Optional. Link the relay before adding a phone. New QR codes will use its address.")
        }
        .onAppear {
            if let relay = preferences.phoneLinkRelay {
                draft = relay.address
            } else if let host = PhoneLinkNetwork.getHosts().first {
                draft = "\(host):8789"
            }
        }
    }

    private func link() {
        guard let endpoint = PhoneLinkRelay(draft) else {
            error = "Enter the relay’s private IPv4 address and port."
            return
        }
        error = nil
        isChecking = true
        Task {
            defer { isChecking = false }
            guard await endpoint.isReachable() else {
                error = "Couldn’t reach a relay connected to Phone Link. Check the container address and that Phone Link is on."
                return
            }
            preferences.phoneLinkRelayAddress = endpoint.address
            draft = endpoint.address
        }
    }
}
