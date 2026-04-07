import SwiftUI

struct DashboardView: View {
    @Environment(WalletManager.self) private var wallet

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    accountCard
                    actionButtons
                    transactionStatus
                }
                .padding()
            }
            .navigationTitle("Wallet")
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    Button("Logout", role: .destructive) {
                        Task { await wallet.logout() }
                    }
                    .font(.subheadline)
                }
            }
        }
    }

    // MARK: - Account Card

    private var accountCard: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Smart Account")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.7))
                    Text("Kernel v3.3")
                        .font(.title3.bold())
                        .foregroundStyle(.white)
                }
                Spacer()
                Image(systemName: "bolt.shield.fill")
                    .font(.title)
                    .foregroundStyle(.white.opacity(0.8))
            }
            .padding()
            .background(
                LinearGradient(
                    colors: [.purple, .blue.opacity(0.8)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 16))

            VStack(spacing: 12) {
                addressRow(label: "Smart Account", address: wallet.smartAccountAddress, icon: "shield.checkered")
                Divider()
                addressRow(label: "Owner (Privy)", address: wallet.ownerAddress, icon: "person.circle.fill")
            }
            .padding()
            .background(.quaternary)
            .clipShape(RoundedRectangle(cornerRadius: 12))

            HStack {
                Label("Sepolia Testnet", systemImage: "network")
                Spacer()
                Label("Gas Sponsored", systemImage: "sparkles")
                    .foregroundStyle(.green)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
    }

    private func addressRow(label: String, address: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(label, systemImage: icon)
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack {
                Text(truncateAddress(address))
                    .font(.system(.footnote, design: .monospaced))

                Spacer()

                Button {
                    copyToClipboard(address)
                } label: {
                    Image(systemName: "doc.on.doc")
                        .font(.caption)
                }
                .buttonStyle(.borderless)
            }
        }
    }

    // MARK: - Actions

    private var actionButtons: some View {
        VStack(spacing: 12) {
            Button {
                Task { await wallet.sendTestTransaction() }
            } label: {
                Label("Send Test Transaction", systemImage: "paperplane.fill")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.purple)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .fontWeight(.semibold)
            }
            .disabled(wallet.txState == .sending)

        }
    }

    // MARK: - Transaction Status

    @ViewBuilder
    private var transactionStatus: some View {
        switch wallet.txState {
        case .idle:
            EmptyView()
        case .sending:
            statusCard(
                icon: "arrow.triangle.2.circlepath",
                title: "Sending UserOp...",
                subtitle: "Building, signing, and submitting to bundler",
                color: .orange,
                spinning: true
            )
        case .confirming(let hash):
            statusCard(
                icon: "clock.fill",
                title: "Confirming...",
                subtitle: "UserOp: \(truncateHash(hash))",
                color: .blue,
                spinning: true
            )
        case .confirmed(let txHash):
            statusCard(
                icon: "checkmark.circle.fill",
                title: "Confirmed!",
                subtitle: "Tx: \(truncateHash(txHash))",
                color: .green
            )
        case .failed(let reason):
            statusCard(
                icon: "xmark.circle.fill",
                title: "Failed",
                subtitle: reason,
                color: .red
            )
        }
    }

    private func statusCard(icon: String, title: String, subtitle: String, color: Color, spinning: Bool = false) -> some View {
        HStack(spacing: 12) {
            if spinning {
                ProgressView()
                    .tint(color)
            } else {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(color)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.bold())
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }

            Spacer()
        }
        .padding()
        .background(color.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Helpers

    private func truncateAddress(_ addr: String) -> String {
        guard addr.count > 12 else { return addr }
        return "\(addr.prefix(8))...\(addr.suffix(4))"
    }

    private func truncateHash(_ hash: String) -> String {
        guard hash.count > 16 else { return hash }
        return "\(hash.prefix(10))...\(hash.suffix(6))"
    }

    private func copyToClipboard(_ text: String) {
        #if os(iOS)
        UIPasteboard.general.string = text
        #elseif os(macOS)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #endif
    }
}
