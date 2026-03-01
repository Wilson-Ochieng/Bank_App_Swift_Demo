//
//  DashboardViewModel.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//

import Foundation
import Combine

@MainActor
class DashboardViewModel: ObservableObject {
    @Published var userName = "John Doe"
    @Published var totalBalance: Double = 25480.50
    @Published var recentTransactions: [Transaction] = []
    @Published var isLoading = false
    
    func loadDashboard() async {
        isLoading = true
        defer { isLoading = false }
        
        // Simulate network call
        try? await Task.sleep(nanoseconds: 1_000_000_000)
        
        // Load mock data
        recentTransactions = [
            Transaction(description: "Starbucks", amount: 5.50, type: .debit, date: Date()),
            Transaction(description: "Salary Deposit", amount: 3000.00, type: .credit, date: Date().addingTimeInterval(-86400)),
            Transaction(description: "Amazon", amount: 45.99, type: .debit, date: Date().addingTimeInterval(-172800))
        ]
    }
}

struct Transaction: Identifiable {
    let id = UUID()
    let description: String
    let amount: Double
    let type: TransactionType
    let date: Date
    
    enum TransactionType {
        case credit, debit
    }
}
