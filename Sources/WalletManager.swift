import Foundation
import PrivySDK
import ZeroDevAA

/// Central state manager that wires Privy auth -> embedded wallet -> ZeroDev smart account.
@MainActor
@Observable
final class WalletManager {
    // MARK: - Auth state
    enum AppAuthState: Equatable {
        case unauthenticated
        case awaitingOTP(email: String)
        case authenticating
        case authenticated
    }

    // MARK: - Transaction state
    enum TxState: Equatable {
        case idle
        case sending
        case confirming(userOpHash: String)
        case confirmed(txHash: String)
        case failed(String)
    }

    var authState: AppAuthState = .unauthenticated
    var txState: TxState = .idle
    var smartAccountAddress: String = ""
    var ownerAddress: String = ""
    var errorMessage: String?

    let privy: any Privy
    private var zdAccount: Account?
    private var zdContext: Context?
    private var zdSigner: Signer?

    init(privy: any Privy) {
        self.privy = privy
    }

    // MARK: - Lifecycle

    func checkExistingSession() async {
        let state = await privy.getAuthState()
        if case .authenticated = state {
            await setupSmartAccount()
        }
    }

    // MARK: - Email OTP Auth

    func sendOTP(to email: String) async {
        errorMessage = nil
        authState = .authenticating
        do {
            try await privy.email.sendCode(to: email)
            authState = .awaitingOTP(email: email)
        } catch {
            errorMessage = error.localizedDescription
            authState = .unauthenticated
        }
    }

    func verifyOTP(code: String, email: String) async {
        errorMessage = nil
        authState = .authenticating
        do {
            _ = try await privy.email.loginWithCode(code, sentTo: email)
            await setupSmartAccount()
        } catch {
            errorMessage = error.localizedDescription
            authState = .awaitingOTP(email: email)
        }
    }

    // MARK: - Smart Account Setup

    private func setupSmartAccount() async {
        do {
            guard let user = await privy.getUser() else {
                throw WalletError.noUser
            }

            var wallet = user.embeddedEthereumWallets.first
            if wallet == nil {
                wallet = try await user.createEthereumWallet()
            }
            guard let wallet else {
                throw WalletError.noWallet
            }

            ownerAddress = wallet.address

            // Create ZeroDev context with gas sponsorship
            let ctx = try Context(
                projectID: Config.zeroDevProjectID,
                chainID: Config.chainID,
                gasMiddleware: .zeroDev,
                paymasterMiddleware: .zeroDev
            )
            // Use URLSession for HTTP — Zig's TLS doesn't work on iOS
            ctx.useURLSessionTransport()
            zdContext = ctx

            // Bridge Privy wallet -> ZeroDev signer (async — no deadlocks on iOS)
            let privySigner = try PrivySigner(wallet: wallet)
            let signer = try Signer.async(privySigner)
            zdSigner = signer

            // Create Kernel v3.3 smart account
            let account = try ctx.newAccount(signer: signer, version: .v3_3)
            zdAccount = account
            let addr = try account.getAddress()
            smartAccountAddress = addr.toHex()

            authState = .authenticated
        } catch {
            errorMessage = "Failed to setup smart account: \(error)"
            authState = .unauthenticated
        }
    }

    // MARK: - Gasless Transaction

    func sendGaslessTransaction(to recipientHex: String, data calldata: [UInt8] = []) async {
        guard let account = zdAccount else {
            txState = .failed("Smart account not initialized")
            return
        }

        errorMessage = nil
        txState = .sending

        let result: Result<(Hash, UserOperationReceipt), Error> = await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    let targetBytes = try hexDecode(recipientHex)
                    let target = Address(bytes: targetBytes)
                    let call = Call(target: target, calldata: calldata)

                    let hash = try account.sendUserOp(calls: [call])
                    let receipt = try account.waitForUserOperationReceipt(useropHash: hash)
                    continuation.resume(returning: .success((hash, receipt)))
                } catch {
                    continuation.resume(returning: .failure(error))
                }
            }
        }

        switch result {
        case .success(let (hash, receipt)):
            txState = .confirming(userOpHash: hash.toHex())
            if receipt.success {
                let txHash = (receipt.receipt?["transactionHash"] as? String) ?? hash.toHex()
                txState = .confirmed(txHash: txHash)
            } else {
                txState = .failed(receipt.reason ?? "UserOp reverted")
            }
        case .failure(let error):
            txState = .failed(String(describing: error))
        }
    }

    func sendTestTransaction() async {
        guard !smartAccountAddress.isEmpty else {
            txState = .failed("No smart account address")
            return
        }
        await sendGaslessTransaction(to: smartAccountAddress)
    }

    // MARK: - Logout

    func logout() async {
        if let user = await privy.getUser() {
            await user.logout()
        }
        zdAccount = nil
        zdContext = nil
        zdSigner = nil
        smartAccountAddress = ""
        ownerAddress = ""
        txState = .idle
        authState = .unauthenticated
    }
}

private enum WalletError: Error, CustomStringConvertible {
    case noUser
    case noWallet

    var description: String {
        switch self {
        case .noUser: return "No authenticated Privy user"
        case .noWallet: return "Could not access or create embedded wallet"
        }
    }
}
