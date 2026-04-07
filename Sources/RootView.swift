import SwiftUI

struct RootView: View {
    @Environment(WalletManager.self) private var wallet

    var body: some View {
        Group {
            switch wallet.authState {
            case .unauthenticated, .authenticating:
                LoginView()
            case .awaitingOTP:
                OTPView()
            case .authenticated:
                DashboardView()
            }
        }
        .animation(.easeInOut(duration: 0.3), value: wallet.authState)
        .task {
            await wallet.checkExistingSession()
        }
    }
}
