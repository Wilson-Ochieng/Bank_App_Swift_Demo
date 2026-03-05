//
//  MpesaService.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//

import Foundation
import Alamofire
import Combine
import FirebaseAuth

class MpesaService: ObservableObject {
    static let shared = MpesaService()
    
    @Published var isProcessing = false
    @Published var lastTransaction: MpesaTransaction?
    @Published var error: String?
    
    private var accessToken: String?
    private var tokenExpiryDate: Date?
    private let db = RealtimeDatabaseService.shared
    
    private init() {}
    
    // MARK: - Public Methods
    
    func initiateSTKPush(amount: Double, phoneNumber: String, accountReference: String = "SecureBank", description: String = "Payment") async throws -> MpesaSTKPushResponse {
        await MainActor.run { isProcessing = true }
        defer { Task { await MainActor.run { self.isProcessing = false } } }
        
        do {
            let token = try await getAccessToken()
            
            let request = MpesaSTKPushRequest(
                amount: amount,
                phoneNumber: phoneNumber,
                accountReference: accountReference,
                description: description
            )
            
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
    
    // MARK: - Token Management - Made Public for Admin Settings
    
    /// Get M-Pesa API access token - Public for admin testing
    func getAccessToken() async throws -> String {
        // Check if we have a valid cached token
        if let token = accessToken, let expiryDate = tokenExpiryDate, expiryDate > Date() {
            return token
        }
        
        let credentials = "\(MpesaConstants.consumerKey):\(MpesaConstants.consumerSecret)"
        guard let encodedCredentials = credentials.data(using: .utf8)?.base64EncodedString() else {
            throw MpesaError.invalidCredentials
        }
        
        let headers: HTTPHeaders = [
            "Authorization": "Basic \(encodedCredentials)"
        ]
        
        struct TokenResponse: Codable {
            let access_token: String
            let expires_in: Int
        }
        
        do {
            let response = try await AF.request(
                MpesaConstants.tokenURL,
                method: .get,
                headers: headers
            )
            .serializingDecodable(TokenResponse.self)
            .value
            
            self.accessToken = response.access_token
            self.tokenExpiryDate = Date().addingTimeInterval(TimeInterval(response.expires_in - 60))
            
            return response.access_token
            
        } catch {
            throw MpesaError.tokenFetchFailed
        }
    }
    
    // MARK: - Other Methods
    // ... (rest of your methods)
}

// MARK: - Error Types
enum MpesaError: LocalizedError {
    case notAuthenticated
    case insufficientFunds
    case invalidPaybill
    case networkError
    case transactionFailed
    case invalidCredentials
    case tokenFetchFailed
    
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
        case .invalidCredentials:
            return "Invalid M-Pesa API credentials"
        case .tokenFetchFailed:
            return "Failed to fetch M-Pesa access token. Check your credentials."
        }
    }
}
