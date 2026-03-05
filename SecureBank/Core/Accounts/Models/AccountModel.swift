//
//  AccountModel.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//

import Foundation

// MARK: - AccountType Enum
enum AccountType: String, Codable {  // Just add Codable
    case checking = "Checking Account"
    case savings = "Savings Account"
    case credit = "Credit Card"
    case investment = "Investment Account"
    
    var displayName: String {
        return self.rawValue
    }
}

// MARK: - BankAccount Struct
struct BankAccount: Identifiable, Codable {
    let id: String
    let accountNumber: String
    let lastFour: String
    let type: AccountType
    let balance: Double
    let currency: String
    let isActive: Bool
    let createdAt: Date
    
    init(id: String = UUID().uuidString,
         accountNumber: String,
         lastFour: String,
         type: AccountType,
         balance: Double,
         currency: String,
         isActive: Bool = true,
         createdAt: Date = Date()) {
        self.id = id
        self.accountNumber = accountNumber
        self.lastFour = lastFour
        self.type = type
        self.balance = balance
        self.currency = currency
        self.isActive = isActive
        self.createdAt = createdAt
    }
}

// MARK: - Extensions
extension BankAccount {
    var formattedBalance: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currency
        return formatter.string(from: NSNumber(value: balance)) ?? "\(currency) 0.00"
    }
    
    var kshBalance: String {
        if currency == "KES" {
            let formatter = NumberFormatter()
            formatter.numberStyle = .currency
            formatter.currencyCode = "KES"
            formatter.currencySymbol = "KSh "
            return formatter.string(from: NSNumber(value: balance)) ?? "KSh 0.00"
        }
        return formattedBalance
    }
}
