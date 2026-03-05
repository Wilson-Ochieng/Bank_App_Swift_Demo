//
//  BankingModels.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//
import Foundation
import FirebaseFirestore

// MARK: - Account Type
enum AccountType: String, Codable, CaseIterable {
    case checking = "Checking"
    case savings = "Savings"
    case credit = "Credit Card"
    case investment = "Investment"
}

// MARK: - Transaction Types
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

// MARK: - User Role
enum UserRole: String, Codable {
    case user = "user"
    case admin = "admin"
    case superAdmin = "super_admin"
    case agent = "agent"
}

// MARK: - KYC Status
enum KYCStatus: String, Codable {
    case pending = "pending"
    case verified = "verified"
    case rejected = "rejected"
    case tier1 = "tier1"
    case tier2 = "tier2"
    case tier3 = "tier3"
}

// MARK: - Bank Account Model
struct BankAccount: Identifiable, Codable {
    let id: String
    let accountNumber: String
    let lastFour: String
    let type: AccountType
    var balance: Double
    let currency: String
    var isActive: Bool
    let createdAt: Date
    var closedAt: Date?
    
    enum CodingKeys: String, CodingKey {
        case id
        case accountNumber
        case lastFour
        case type
        case balance
        case currency
        case isActive = "status"
        case createdAt
        case closedAt
    }
    
    init(id: String = UUID().uuidString,
         accountNumber: String,
         lastFour: String,
         type: AccountType,
         balance: Double,
         currency: String,
         isActive: Bool,
         createdAt: Date = Date(),
         closedAt: Date? = nil) {
        
        self.id = id
        self.accountNumber = accountNumber
        self.lastFour = lastFour
        self.type = type
        self.balance = balance
        self.currency = currency
        self.isActive = isActive
        self.createdAt = createdAt
        self.closedAt = closedAt
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        id = try container.decode(String.self, forKey: .id)
        accountNumber = try container.decode(String.self, forKey: .accountNumber)
        lastFour = try container.decode(String.self, forKey: .lastFour)
        type = try container.decode(AccountType.self, forKey: .type)
        balance = try container.decode(Double.self, forKey: .balance)
        currency = try container.decode(String.self, forKey: .currency)
        
        let status = try container.decode(String.self, forKey: .isActive)
        isActive = status == "active"
        
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        closedAt = try container.decodeIfPresent(Date.self, forKey: .closedAt)
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        
        try container.encode(id, forKey: .id)
        try container.encode(accountNumber, forKey: .accountNumber)
        try container.encode(lastFour, forKey: .lastFour)
        try container.encode(type, forKey: .type)
        try container.encode(balance, forKey: .balance)
        try container.encode(currency, forKey: .currency)
        try container.encode(isActive ? "active" : "inactive", forKey: .isActive)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encodeIfPresent(closedAt, forKey: .closedAt)
    }
}

// MARK: - Transaction Model
struct Transaction: Identifiable, Codable {
    let id: String
    let amount: Double
    let type: TransactionType
    let status: TransactionStatus
    let reference: String
    let description: String
    let accountId: String?
    let timestamp: Date
    
    init(id: String = UUID().uuidString,
         amount: Double,
         type: TransactionType,
         status: TransactionStatus,
         reference: String,
         description: String = "",
         accountId: String? = nil,
         timestamp: Date = Date()) {
        self.id = id
        self.amount = amount
        self.type = type
        self.status = status
        self.reference = reference
        self.description = description
        self.accountId = accountId
        self.timestamp = timestamp
    }
}

// MARK: - User Profile Model
struct UserProfile: Codable {
    let uid: String
    let fullName: String
    let email: String
    let phoneNumber: String
    let kycStatus: KYCStatus
    let dailyLimit: Double
    let transactionLimit: Double
    let createdAt: Date
    var lastActive: Date?
}
