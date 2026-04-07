import SwiftUI

struct OTPView: View {
    @Environment(WalletManager.self) private var wallet
    @State private var code = ""
    @FocusState private var isFocused: Bool

    private var email: String {
        if case .awaitingOTP(let email) = wallet.authState {
            return email
        }
        return ""
    }

    private var isLoading: Bool {
        wallet.authState == .authenticating
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                Spacer()

                VStack(spacing: 12) {
                    Image(systemName: "envelope.badge.fill")
                        .font(.system(size: 48))
                        .foregroundStyle(.purple)

                    Text("Check your email")
                        .font(.title2.bold())

                    Text("We sent a code to **\(email)**")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }

                // Code input
                VStack(spacing: 16) {
                    TextField("000000", text: $code)
                        #if os(iOS)
                        .keyboardType(.numberPad)
                        .textInputAutocapitalization(.never)
                        #endif
                        .multilineTextAlignment(.center)
                        .font(.system(size: 32, weight: .bold, design: .monospaced))
                        .padding()
                        .background(.quaternary)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .focused($isFocused)

                    Button {
                        Task { await wallet.verifyOTP(code: code, email: email) }
                    } label: {
                        HStack(spacing: 8) {
                            if isLoading {
                                ProgressView()
                                    .tint(.white)
                            }
                            Text(isLoading ? "Verifying..." : "Verify")
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(code.count < 6 ? Color.gray : Color.purple)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .disabled(code.count < 6 || isLoading)

                    if let error = wallet.errorMessage {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.red)
                            .multilineTextAlignment(.center)
                    }
                }
                .padding(.horizontal, 24)

                Spacer()

                Button("Use a different email") {
                    Task { await wallet.logout() }
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.bottom, 16)
            }
            .onAppear { isFocused = true }
        }
    }
}
