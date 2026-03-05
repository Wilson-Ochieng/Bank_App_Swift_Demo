//
//  AdminDashboardView.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//

import SwiftUI

struct AdminDashboardView: View {
    @StateObject private var viewModel = AdminViewModel()
    
    var body: some View {
        NavigationView {
            List {
                Section("Overview") {
                    StatRow(title: "Total Users", value: "\(viewModel.totalUsers)", icon: "person.3.fill")
                    StatRow(title: "Today's Transactions", value: "KES \(viewModel.todayVolume)", icon: "arrow.up.arrow.down")
                    StatRow(title: "Pending Approvals", value: "\(viewModel.pendingApprovals)", icon: "clock.fill")
                }
                
                Section("User Management") {
                    ForEach(viewModel.users, id: \.uid) { user in
                        UserManagementRow(user: user, viewModel: viewModel)  // Added viewModel parameter
                    }
                }
                
                Section("System") {
                    NavigationLink("Exchange Rates") {
                        ExchangeRatesView(viewModel: viewModel)  // Pass viewModel
                    }
                    
                    NavigationLink("Transaction Logs") {
                        TransactionLogsView(viewModel: viewModel)  // Pass viewModel
                    }
                    
                    NavigationLink("M-Pesa Settings") {
                        MpesaSettingsView(viewModel: viewModel)  // Pass viewModel
                    }
                }
            }
            .navigationTitle("Admin Dashboard")
            .task {
                await viewModel.loadData()
            }
        }
    }
}

struct StatRow: View {
    let title: String
    let value: String
    let icon: String
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(.blue)
                .frame(width: 30)
            Text(title)
            Spacer()
            Text(value)
                .fontWeight(.bold)
        }
    }
}
