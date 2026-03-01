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
    
    func loadAccounts() async {
        isLoading = true
        defer { isLoading = false }
        
        // Simulate network call
        try? await Task.sleep(nanoseconds: 1_000_000_000)
        
        // Mock data
        accounts = [
            BankAccount(accountNumber: "123456789", lastFour: "1234", type: .checking, balance: 5240.50, currency: "USD"),
            BankAccount(accountNumber: "987654321", lastFour: "5678", type: .savings, balance: 20240.00, currency: "USD"),
            BankAccount(accountNumber: "456789123", lastFour: "9012", type: .credit, balance: 1250.00, currency: "USD")
        ]
    }
}
