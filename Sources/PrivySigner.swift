import Foundation
import PrivySDK
import ZeroDevAA

/// Bridges a Privy embedded Ethereum wallet to ZeroDev's AsyncSignerProtocol,
/// allowing the Privy wallet to act as the owner/signer for a Kernel smart account.
/// Uses async/await — no semaphore deadlocks on iOS.
final class PrivySigner: AsyncSignerProtocol, @unchecked Sendable {
    private let wallet: any EmbeddedEthereumWallet
    private let addressBytes: [UInt8]

    init(wallet: any EmbeddedEthereumWallet) throws {
        self.wallet = wallet
        self.addressBytes = try hexDecode(wallet.address)
        guard addressBytes.count == 20 else {
            throw PrivySignerError.invalidAddress(wallet.address)
        }
    }

    // MARK: - AsyncSignerProtocol

    func signHash(_ hash: [UInt8]) async throws -> [UInt8] {
        let hexHash = "0x" + hexEncode(hash)
        let response = try await wallet.provider.request(.secp256k1Sign(hash: hexHash))
        return try hexDecode(response)
    }

    func signMessage(_ msg: [UInt8]) async throws -> [UInt8] {
        let hexData = "0x" + hexEncode(msg)
        let walletAddress = wallet.address.hasPrefix("0x") ? wallet.address : "0x" + wallet.address
        let response = try await wallet.provider.request(.personalSign(message: hexData, address: walletAddress))
        return try hexDecode(response)
    }

    func signTypedDataHash(_ hash: [UInt8]) async throws -> [UInt8] {
        return try await signHash(hash)
    }

    func getAddress() -> [UInt8] {
        return addressBytes
    }
}

enum PrivySignerError: Error, CustomStringConvertible {
    case invalidAddress(String)
    case invalidSignature
    case signingFailed(String)

    var description: String {
        switch self {
        case .invalidAddress(let addr): return "Invalid Privy wallet address: \(addr)"
        case .invalidSignature: return "Privy returned invalid signature (expected 65 bytes)"
        case .signingFailed(let msg): return "Signing failed: \(msg)"
        }
    }
}
