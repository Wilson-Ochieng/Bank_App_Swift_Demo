//
//  MpesaService.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//

import Foundation
import Alamofire
import Combine

class MpesaService: ObservableObject {
    static let shared = MpesaService()
    
    @Published var isProcessing = false
    @Published var lastTransaction: MpesaTransaction?
    @Published var error: String?
    
    private var accessToken: String?
    private let db = RealtimeDatabaseService.shared
    
    private init() {}
    
    // MARK: - STK Push
    
    func initiateSTKPush(amount: Double, phoneNumber: String, accountReference: String = "SecureBank", description: String = "Payment") async throws -> MpesaSTKPushResponse {
        await MainActor.run { isProcessing = true }
        defer { Task { await MainActor.run { self.isProcessing = false } } }
        
        do {
            // Get access token first
            let token = try await getAccessToken()
            
            // Create STK Push request
            let request = MpesaSTKPushRequest(
                amount: amount,
                phoneNumber: phoneNumber,
                accountReference: accountReference,
                description: description
            )
            
            // Make API call
            let headers: HTTPHeaders = [
                "Authorization": "Bearer \(token)",
                "Content-Type": "application/json"
            ]
            
            let response = try await AF.request(
                MpesaConstants.stkPushURL,
                method: .post,
                parameters: request,
                encoder: JSONParameterEncoder.default,
                headers: headers
            )
            .serializingDecodable(MpesaSTKPushResponse.self)
            .value
            
            // Save to database
            try await db.saveMpesaSTKPush(
                phoneNumber: phoneNumber,
                amount: amount,
                reference: response.CheckoutRequestID
            )
            
            return response
            
        } catch {
            await MainActor.run { self.error = error.localizedDescription }
            throw error
        }
    }
    
    // MARK: - Withdraw to M-Pesa (B2C)
    
    func withdrawToMpesa(amount: Double, phoneNumber: String, accountId: String) async throws {
        await MainActor.run { isProcessing = true }
        defer { Task { await MainActor.run { self.isProcessing = false } } }
        
        // Validate balance
        guard let uid = Auth.auth().currentUser?.uid else {
            throw MpesaError.notAuthenticated
        }
        
        let accounts = try await db.getUserAccounts(uid: uid)
        guard let account = accounts.first(where: { $0.id == accountId }),
              account.balance >= amount else {
            throw MpesaError.insufficientFunds
        }
        
        // Create transaction record
        let transaction = MpesaTransaction(
            amount: amount,
            type: .withdrawal,
            status: .processing,
            reference: "MPT\(Int(Date().timeIntervalSince1970))",
            phoneNumber: phoneNumber,
            description: "Withdrawal to M-Pesa",
            accountId: accountId,
            balance: account.balance - amount
        )
        
        try await db.createTransaction(uid: uid, transaction: transaction)
        
        // Here you would call the actual M-Pesa B2C API
        // For now, simulate success
        await MainActor.run {
            self.lastTransaction = transaction
        }
    }
    
    // MARK: - Paybill Payment
    
    func payPaybill(paybill: PaybillRequest, accountId: String) async throws {
        await MainActor.run { isProcessing = true }
        defer { Task { await MainActor.run { self.isProcessing = false } } }
        
        guard let uid = Auth.auth().currentUser?.uid else {
            throw MpesaError.notAuthenticated
        }
        
        // Validate paybill
        guard paybill.isValid else {
            throw MpesaError.invalidPaybill
        }
        
        // Validate balance
        let accounts = try await db.getUserAccounts(uid: uid)
        guard let account = accounts.first(where: { $0.id == accountId }),
              account.balance >= paybill.amount else {
            throw MpesaError.insufficientFunds
        }
        
        // Create transaction
        let transaction = MpesaTransaction(
            amount: paybill.amount,
            type: .paybill,
            status: .processing,
            reference: "PBL\(Int(Date().timeIntervalSince1970))",
            description: "Paybill: \(paybill.businessNumber) - \(paybill.accountNumber)",
            accountId: accountId,
            balance: account.balance - paybill.amount
        )
        
        try await db.createTransaction(uid: uid, transaction: transaction)
        try await db.processPaybill(uid: uid, paybill: paybill)
        
        await MainActor.run {
            self.lastTransaction = transaction
        }
    }
    
    // MARK: - Query Transaction Status
    
    func queryTransactionStatus(checkoutRequestID: String) async throws -> MpesaCallback {
        let token = try await getAccessToken()
        
        let headers: HTTPHeaders = [
            "Authorization": "Bearer \(token)",
            "Content-Type": "application/json"
        ]
        
        let parameters: [String: Any] = [
            "BusinessShortCode": MpesaConstants.businessShortCode,
            "Password": generatePassword(),
            "Timestamp": Date().mpesaTimestamp,
            "CheckoutRequestID": checkoutRequestID
        ]
        
        let response = try await AF.request(
            MpesaConstants.queryURL,
            method: .post,
            parameters: parameters,
            encoding: JSONEncoding.default,
            headers: headers
        )
        .serializingDecodable(MpesaCallback.self)
        .value
        
        return response
    }
    
    // MARK: - Private Methods
    
    private func getAccessToken() async throws -> String {
        if let token = accessToken {
            return token
        }
        
        let credentials = "\(MpesaConstants.consumerKey):\(MpesaConstants.consumerSecret)"
        let encodedCredentials = credentials.data(using: .utf8)?.base64EncodedString() ?? ""
        
        let headers: HTTPHeaders = [
            "Authorization": "Basic \(encodedCredentials)"
        ]
        
        struct TokenResponse: Codable {
            let access_token: String
            let expires_in: Int
        }
        
        let response = try await AF.request(
            MpesaConstants.tokenURL,
            method: .get,
            headers: headers
        )
        .serializingDecodable(TokenResponse.self)
        .value
        
        self.accessToken = response.access_token
        
        // Schedule token refresh
        DispatchQueue.main.asyncAfter(deadline: .now() + .seconds(response.expires_in - 60)) {
            self.accessToken = nil
        }
        
        return response.access_token
    }
    
    private func generatePassword() -> String {
        let timestamp = Date().mpesaTimestamp
        let str = "\(MpesaConstants.businessShortCode)\(MpesaConstants.passkey)\(timestamp)"
        return str.data(using: .utf8)?.base64EncodedString() ?? ""
    }
}

enum MpesaError: LocalizedError {
    case notAuthenticated
    case insufficientFunds
    case invalidPaybill
    case networkError
    case transactionFailed
    
    var errorDescription: String? {
        switch self {
        case .notAuthenticated:
            return "You must be logged in to perform this transaction"
        case .insufficientFunds:
            return "Insufficient funds in your account"
        case .invalidPaybill:
            return "Invalid paybill details"
        case .networkError:
            return "Network error. Please try again"
        case .transactionFailed:
            return "Transaction failed. Please try again"
        }
    }
}
