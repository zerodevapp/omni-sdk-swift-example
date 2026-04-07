import Foundation

enum Config {
    // MARK: - ZeroDev
    static let zeroDevProjectID = ProcessInfo.processInfo.environment["ZERODEV_PROJECT_ID"] ?? ""
    static let chainID: UInt64 = 11_155_111 // Sepolia

    // MARK: - Privy
    static let privyAppID = ProcessInfo.processInfo.environment["PRIVY_APP_ID"] ?? ""
    static let privyClientID = ProcessInfo.processInfo.environment["PRIVY_CLIENT_ID"] ?? ""
}
