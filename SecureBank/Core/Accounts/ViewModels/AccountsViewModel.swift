//
//  AccountsViewModel.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//

import Foundation
import Combine

@MainActor
class AccountsViewModel: ObservableObject {
    @Published var accounts: [BankAccount] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showError = false
    
    func loadAccounts() async {
        isLoading = true
        defer { isLoading = false }
        
        // Simulate network call
        try? await Task.sleep(nanoseconds: 1_000_000_000)
        
        // Mock data - now including investment account
        accounts = [
            BankAccount(
                accountNumber: "123456789",
                lastFour: "1234",
                type: .checking,
                balance: 5240.50,
                currency: "KES"
            ),
            BankAccount(
                accountNumber: "987654321",
                lastFour: "5678",
                type: .savings,
                balance: 20240.00,
                currency: "KES"
            ),
            BankAccount(
                accountNumber: "456789123",
                lastFour: "9012",
                type: .credit,
                balance: 1250.00,
                currency: "KES"
            ),
            BankAccount(
                accountNumber: "112233445",
                lastFour: "3344",
                type: .investment,
                balance: 50000.00,
                currency: "KES"
            )
        ]
    }
    
    // Add helper method to get accounts by type
    func accountsByType(_ type: AccountType) -> [BankAccount] {
        return accounts.filter { $0.type == type }
    }
    
    // Add total balance calculation
    var totalBalance: Double {
        return accounts.reduce(0) { $0 + $1.balance }
    }
    
    var formattedTotalBalance: String {
        return totalBalance.toKSH()
    }
}
