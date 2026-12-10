import ScreenModels
import SwiftUI

/// Connections' WHOOP row (the Settings demo; README "Settings"): the whole row starts WHOOP's sign-in while it
/// shows a blue Connect; "Connecting…" follows a small system spinner while it signs in; "Connected", in grey, asks
/// "Disconnect WHOOP?" in Apple's dialog, its Disconnect red. The right side crossfades between them (g2, 200 ms).
/// A build without the Worker's key shows Connect dimmed, taking no tap.
struct ConnectionRow: View {
    @Bindable var model: ConnectionModel

    var body: some View {
        if model.action == .unavailable {
            Self.waiting(model.service)
        } else {
            live
        }
    }

    /// Connect dimmed, taking no tap, as the rows that wait are: a build that cannot reach the service, or Settings
    /// with no account.
    static func waiting(_ service: String) -> some View {
        SettingsRow(name: service) {
            Button("Connect") {}
                .font(Tokens.Typography.lead)
                .buttonStyle(.borderless)
                .tint(Tokens.Color.accent)
                .disabled(true)
        }
    }

    private var live: some View {
        WithWebSignIn { signIn in
            Button {
                switch model.action {
                case .connect: Task { await model.connect(through: signIn) }
                case .connected: model.askDisconnect()
                case .connecting, .unavailable: break
                }
            } label: {
                SettingsRow(name: model.service) { state }
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
        .alert("Disconnect \(model.service)?", isPresented: $model.asksDisconnect) {
            Button("Disconnect", role: .destructive) { model.disconnect() }
            Button("Cancel", role: .cancel) {}
        } message: {
            // The demo's message: what was synced stays on the phone (Ben, 2026-12-09, pick 2A).
            Text("Recovery, sleep and strain stop syncing. What has already synced stays.")
        }
    }

    private var state: some View {
        HStack(spacing: Metric.spinnerGap) {
            if model.action == .connecting {
                ProgressView().controlSize(.small)
            }
            Text(words)
                .font(isConnect ? Tokens.Typography.lead : Tokens.Typography.lead.weight(.regular))
                .foregroundStyle(isConnect ? Tokens.Color.accent : Tokens.Color.textSecondary)
        }
        .id(model.action)
        .transition(.opacity)
        .animation(Tokens.Motion.connectionCrossfade, value: model.action)
    }

    private var isConnect: Bool { model.action == .connect }

    private var words: String {
        switch model.action {
        case .connect, .unavailable: "Connect"
        case .connecting: "Connecting…"
        case .connected: "Connected"
        }
    }

    private enum Metric {
        /// The spinner before "Connecting…" (the Settings demo: `margin-right:6px`).
        static let spinnerGap: CGFloat = 6
    }
}
