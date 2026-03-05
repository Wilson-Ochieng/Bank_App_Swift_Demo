//
//  AccountsView.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//

import SwiftUI

struct AccountsView: View {
    @StateObject private var viewModel = AccountsViewModel()
    @State private var selectedAccountType: AccountType?
    
    var body: some View {
        NavigationView {
            VStack {
                // Account Type Filter
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach([AccountType.checking, .savings, .credit, .investment], id: \.self) { type in
                            FilterChip(
                                title: type.displayName,
                                isSelected: selectedAccountType == type,
                                action: {
                                    if selectedAccountType == type {
                                        selectedAccountType = nil
                                    } else {
                                        selectedAccountType = type
                                    }
                                }
                            )
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical, 8)
                
                // Total Balance Card
                if !viewModel.accounts.isEmpty {
                    TotalBalanceCard(totalBalance: viewModel.formattedTotalBalance)
                }
                
                // Accounts List
                List {
                    let filteredAccounts = selectedAccountType == nil ?
                        viewModel.accounts :
                        viewModel.accountsByType(selectedAccountType!)
                    
                    ForEach(filteredAccounts) { account in
                        AccountRow(account: account)
                    }
                }
                .listStyle(InsetGroupedListStyle())
            }
            .navigationTitle("Accounts")
            .refreshable {
                await viewModel.loadAccounts()
            }
            .overlay {
                if viewModel.isLoading {
                    ProgressView()
                }
            }
        }
    }
}

struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isSelected ? Color.blue : Color.gray.opacity(0.2))
                .foregroundColor(isSelected ? .white : .primary)
                .cornerRadius(15)
        }
    }
}

struct TotalBalanceCard: View {
    let totalBalance: String
    
    var body: some View {
        VStack(spacing: 4) {
            Text("Total Balance")
                .font(.caption)
                .foregroundColor(.gray)
            Text(totalBalance)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.blue)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color.blue.opacity(0.1))
        .cornerRadius(12)
        .padding(.horizontal)
    }
}

struct AccountRow: View {
    let account: BankAccount
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                // Icon based on account type
                Image(systemName: iconForType(account.type))
                    .foregroundColor(colorForType(account.type))
                    .frame(width: 30)
                
                VStack(alignment: .leading) {
                    Text(account.type.displayName)
                        .font(.headline)
                    Text("•••• \(account.lastFour)")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                
                Spacer()
                
                Text(account.formattedBalance)
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(.blue)
            }
        }
        .padding(.vertical, 8)
    }
    
    private func iconForType(_ type: AccountType) -> String {
        switch type {
        case .checking: return "banknote"
        case .savings: return "safe"
        case .credit: return "creditcard"
        case .investment: return "chart.line.uptrend.xyaxis"
        }
    }
    
    private func colorForType(_ type: AccountType) -> Color {
        switch type {
        case .checking: return .blue
        case .savings: return .green
        case .credit: return .orange
        case .investment: return .purple
        }
    }
}
