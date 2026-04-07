import SwiftUI
import PrivySDK

@main
struct GasSponsorshipApp: App {
    @State private var wallet: WalletManager

    init() {
        let privy = PrivySdk.initialize(config: PrivyConfig(
            appId: Config.privyAppID,
            appClientId: Config.privyClientID
        ))
        _wallet = State(initialValue: WalletManager(privy: privy))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(wallet)
        }
    }
}
