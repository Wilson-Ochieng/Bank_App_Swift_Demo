//
//  AccountsView..swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//

import SwiftUI

struct AccountsView: View {
    @StateObject private var viewModel = AccountsViewModel()
    
    var body: some View {
        NavigationView {
            List {
                ForEach(viewModel.accounts) { account in
                    AccountRow(account: account)
                }
            }
            .navigationTitle("Accounts")
            .refreshable {
                await viewModel.loadAccounts()
            }
        }
    }
}

struct AccountRow: View {
    let account: BankAccount
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(account.type.rawValue)
                    .font(.headline)
                Spacer()
                Text(account.balance.toCurrency())
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(.blue)
            }
            
            Text("•••• \(account.lastFour)")
                .font(.caption)
                .foregroundColor(.gray)
        }
        .padding(.vertical, 8)
    }
}
