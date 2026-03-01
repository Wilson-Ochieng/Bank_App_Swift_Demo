//
//  AccountModel.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//

import Foundation

struct BankAccount: Identifiable {
    let id = UUID()
    let accountNumber: String
    let lastFour: String
    let type: AccountType
    let balance: Double
    let currency: String
    
    enum AccountType: String {
        case checking = "Checking Account"
        case savings = "Savings Account"
        case credit = "Credit Card"
    }
}
