//
//  HomeView.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//

import SwiftUI

struct HomeView: View {
    @StateObject private var viewModel = DashboardViewModel()
    @State private var showBalance = true
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Header
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Welcome back,")
                                .font(.subheadline)
                                .foregroundColor(.gray)
                            Text(viewModel.userName)
                                .font(.title2)
                                .fontWeight(.bold)
                        }
                        
                        Spacer()
                        
                        // Notification Bell
                        Button(action: {}) {
                            Image(systemName: "bell.fill")
                                .font(.title2)
                                .foregroundColor(.blue)
                                .overlay(
                                    Circle()
                                        .fill(Color.red)
                                        .frame(width: 8, height: 8)
                                        .offset(x: -2, y: -10)
                                        .opacity(0.8)
                                )
                        }
                        
                        // Profile Image
                        Image(systemName: "person.circle.fill")
                            .font(.system(size: 40))
                            .foregroundColor(.blue)
                    }
                    .padding(.horizontal)
                    
                    // Balance Card
                    BalanceCard(
                        totalBalance: viewModel.totalBalance,
                        showBalance: $showBalance
                    )
                    
                    // Quick Actions
                    QuickActionsView()
                    
                    // Recent Transactions
                    RecentTransactionsView(transactions: viewModel.recentTransactions)
                }
                .padding(.vertical)
            }
            .refreshable {
                await viewModel.loadDashboard()
            }
            .navigationBarHidden(true)
            .background(Color(.systemGray6))
        }
        .task {
            await viewModel.loadDashboard()
        }
    }
}
