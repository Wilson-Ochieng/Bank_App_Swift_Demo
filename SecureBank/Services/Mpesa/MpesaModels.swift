//
//  MpesaModels.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//

import Foundation

// MARK: - M-Pesa API Models
struct MpesaSTKPushRequest: Codable {
    let BusinessShortCode: String
    let Password: String
    let Timestamp: String
    let TransactionType: String
    let Amount: String
    let PartyA: String
    let PartyB: String
    let PhoneNumber: String
    let CallBackURL: String
    let AccountReference: String
    let TransactionDesc: String
    
    init(amount: Double, phoneNumber: String, accountReference: String, description: String) {
        let timestamp = Date().mpesaTimestamp
        let businessShortCode = MpesaConstants.businessShortCode
        let passkey = MpesaConstants.passkey
        
        self.BusinessShortCode = businessShortCode
        self.Timestamp = timestamp
        self.Password = "\(businessShortCode)\(passkey)\(timestamp)".data(using: .utf8)?.base64EncodedString() ?? ""
        self.TransactionType = "CustomerPayBillOnline"
        self.Amount = String(format: "%.0f", amount)
        self.PartyA = phoneNumber.replacingOccurrences(of: "+", with: "")
        self.PartyB = businessShortCode
        self.PhoneNumber = phoneNumber.replacingOccurrences(of: "+", with: "")
        self.CallBackURL = MpesaConstants.callbackURL
        self.AccountReference = accountReference
        self.TransactionDesc = description
    }
}

struct MpesaSTKPushResponse: Codable {
    let MerchantRequestID: String
    let CheckoutRequestID: String
    let ResponseCode: String
    let ResponseDescription: String
    let CustomerMessage: String
}

struct MpesaCallback: Codable {
    let Body: CallbackBody
    
    struct CallbackBody: Codable {
        let stkCallback: STKCallback
        
        struct STKCallback: Codable {
            let MerchantRequestID: String
            let CheckoutRequestID: String
            let ResultCode: Int
            let ResultDesc: String
            let CallbackMetadata: CallbackMetadata?
            
            struct CallbackMetadata: Codable {
                let Item: [MetadataItem]
                
                struct MetadataItem: Codable {
                    let Name: String
                    let Value: String?
                }
            }
        }
    }
}

// MARK: - Transaction Models
struct MpesaTransaction: Identifiable {
    let id: String
    let amount: Double
    let type: TransactionType
    let status: TransactionStatus
    let reference: String
    let phoneNumber: String?
    let description: String
    let accountId: String?
    let balance: Double?
    let mpesaReceipt: String?
    let timestamp: Date
    
    init(id: String = UUID().uuidString,
         amount: Double,
         type: TransactionType,
         status: TransactionStatus,
         reference: String,
         phoneNumber: String? = nil,
         description: String = "",
         accountId: String? = nil,
         balance: Double? = nil,
         mpesaReceipt: String? = nil,
         timestamp: Date = Date()) {
        self.id = id
        self.amount = amount
        self.type = type
        self.status = status
        self.reference = reference
        self.phoneNumber = phoneNumber
        self.description = description
        self.accountId = accountId
        self.balance = balance
        self.mpesaReceipt = mpesaReceipt
        self.timestamp = timestamp
    }
}

struct PaybillRequest {
    let businessNumber: String
    let accountNumber: String
    let amount: Double
    let reference: String
    
    var isValid: Bool {
        !businessNumber.isEmpty &&
        !accountNumber.isEmpty &&
        amount >= 10 &&
        amount <= 150000
    }
}

enum TransactionType: String, Codable {
    case credit = "credit"
    case debit = "debit"
    case transfer = "transfer"
    case paybill = "paybill"
    case withdrawal = "withdrawal"
    case deposit = "deposit"
}

enum TransactionStatus: String, Codable {
    case pending = "pending"
    case processing = "processing"
    case completed = "completed"
    case failed = "failed"
    case cancelled = "cancelled"
}

// MARK: - M-Pesa Constants
struct MpesaConstants {
    // Replace with your actual credentials from Safaricom Developer Portal
    static let businessShortCode = "174379" // Test paybill
    static let passkey = "bfb279f9aa9bdbcf158e97dd71a467cd2e0c893059b10f78e6b72ada1ed2c919" // Test passkey
    static let consumerKey = "YOUR_CONSUMER_KEY"
    static let consumerSecret = "YOUR_CONSUMER_SECRET"
    static let callbackURL = "https://yourdomain.com/mpesa/callback" // Your callback URL
    
    // API Endpoints
    static let stkPushURL = "https://sandbox.safaricom.co.ke/mpesa/stkpush/v1/processrequest"
    static let queryURL = "https://sandbox.safaricom.co.ke/mpesa/stkpushquery/v1/query"
    static let tokenURL = "https://sandbox.safaricom.co.ke/oauth/v1/generate?grant_type=client_credentials"
}

extension Date {
    var mpesaTimestamp: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMddHHmmss"
        formatter.timeZone = TimeZone(secondsFromGMT: 3 * 3600) // East Africa Time
        return formatter.string(from: self)
    }
}
