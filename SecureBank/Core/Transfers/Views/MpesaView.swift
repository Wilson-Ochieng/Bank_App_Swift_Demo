//
//  MpesaView.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//

import SwiftUI

struct MpesaView: View {
    @StateObject private var viewModel = MpesaViewModel()
    @EnvironmentObject var authService: AuthenticationService
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 25) {
                    // M-Pesa Logo Header
                    VStack(spacing: 10) {
                        Image(systemName: "simcard.2.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.green)
                        
                        Text("M-Pesa Services")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        Text("Send money, pay bills & withdraw")
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                    .padding(.top)
                    
                    // Quick Actions Grid
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 15) {
                        MpesaQuickAction(
                            icon: "arrow.up.circle.fill",
                            title: "Send to M-Pesa",
                            color: .green
                        ) {
                            viewModel.selectedAction = .send
                        }
                        
                        MpesaQuickAction(
                            icon: "arrow.down.circle.fill",
                            title: "Withdraw to M-Pesa",
                            color: .blue
                        ) {
                            viewModel.selectedAction = .withdraw
                        }
                        
                        MpesaQuickAction(
                            icon: "building.columns.fill",
                            title: "Paybill",
                            color: .orange
                        ) {
                            viewModel.selectedAction = .paybill
                        }
                        
                        MpesaQuickAction(
                            icon: "clock.arrow.circlepath",
                            title: "Transaction Status",
                            color: .purple
                        ) {
                            viewModel.selectedAction = .status
                        }
                    }
                    .padding(.horizontal)
                    
                    // Selected Action Form
                    VStack(alignment: .leading, spacing: 20) {
                        switch viewModel.selectedAction {
                        case .send:
                            SendToMpesaForm(viewModel: viewModel)
                        case .withdraw:
                            WithdrawToMpesaForm(viewModel: viewModel)
                        case .paybill:
                            PaybillForm(viewModel: viewModel)
                        case .status:
                            TransactionStatusForm(viewModel: viewModel)
                        case .none:
                            EmptyView()
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(15)
                    .padding(.horizontal)
                    
                    // Recent M-Pesa Transactions
                    if !viewModel.recentTransactions.isEmpty {
                        RecentMpesaTransactionsView(transactions: viewModel.recentTransactions)
                    }
                }
            }
            .navigationTitle("M-Pesa")
            .navigationBarTitleDisplayMode(.inline)
            .overlay {
                if viewModel.isLoading {
                    LoadingView()
                }
            }
            .alert("M-Pesa Transaction", isPresented: $viewModel.showAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(viewModel.alertMessage)
            }
            .task {
                await viewModel.loadRecentTransactions()
            }
        }
    }
}

struct MpesaQuickAction: View {
    let icon: String
    let title: String
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 30))
                    .foregroundColor(.white)
                    .frame(width: 60, height: 60)
                    .background(color)
                    .cornerRadius(30)
                
                Text(title)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(Color(.systemBackground))
            .cornerRadius(12)
            .shadow(color: Color.black.opacity(0.1), radius: 5, x: 0, y: 2)
        }
    }
}

struct SendToMpesaForm: View {
    @ObservedObject var viewModel: MpesaViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            Text("Send to M-Pesa")
                .font(.headline)
            
            Picker("From Account", selection: $viewModel.selectedAccountId) {
                ForEach(viewModel.accounts) { account in
                    Text("\(account.type.rawValue) •••• \(account.lastFour)")
                        .tag(account.id as String?)
                }
            }
            .pickerStyle(MenuPickerStyle())
            
            CustomTextField(
                placeholder: "Phone Number (e.g., 0712345678)",
                text: $viewModel.phoneNumber,
                icon: "phone.fill",
                keyboardType: .phonePad
            )
            
            CustomTextField(
                placeholder: "Amount (KES)",
                text: $viewModel.amountString,
                icon: "banknote.fill",
                keyboardType: .decimalPad
            )
            
            CustomTextField(
                placeholder: "Description (Optional)",
                text: $viewModel.description,
                icon: "note.text"
            )
            
            CustomButton(
                title: "Send KES \(viewModel.amountString)",
                action: {
                    Task {
                        await viewModel.sendToMpesa()
                    }
                },
                isLoading: viewModel.isProcessing,
                isDisabled: !viewModel.isSendValid
            )
        }
    }
}

struct WithdrawToMpesaForm: View {
    @ObservedObject var viewModel: MpesaViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            Text("Withdraw to M-Pesa")
                .font(.headline)
            
            Picker("From Account", selection: $viewModel.selectedAccountId) {
                ForEach(viewModel.accounts) { account in
                    Text("\(account.type.rawValue) •••• \(account.lastFour) - KES \(account.balance, specifier: "%.2f")")
                        .tag(account.id as String?)
                }
            }
            .pickerStyle(MenuPickerStyle())
            
            CustomTextField(
                placeholder: "M-Pesa Number",
                text: $viewModel.phoneNumber,
                icon: "phone.fill",
                keyboardType: .phonePad
            )
            
            CustomTextField(
                placeholder: "Amount (KES)",
                text: $viewModel.amountString,
                icon: "banknote.fill",
                keyboardType: .decimalPad
            )
            
            if let selectedAccount = viewModel.selectedAccount {
                HStack {
                    Text("Available Balance:")
                        .font(.caption)
                    Text("KES \(selectedAccount.balance, specifier: "%.2f")")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(selectedAccount.balance >= viewModel.amount ? .green : .red)
                }
            }
            
            CustomButton(
                title: "Withdraw KES \(viewModel.amountString)",
                action: {
                    Task {
                        await viewModel.withdrawToMpesa()
                    }
                },
                isLoading: viewModel.isProcessing,
                isDisabled: !viewModel.isWithdrawValid
            )
        }
    }
}

struct PaybillForm: View {
    @ObservedObject var viewModel: MpesaViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            Text("Paybill Payment")
                .font(.headline)
            
            Picker("From Account", selection: $viewModel.selectedAccountId) {
                ForEach(viewModel.accounts) { account in
                    Text("\(account.type.rawValue) •••• \(account.lastFour)")
                        .tag(account.id as String?)
                }
            }
            .pickerStyle(MenuPickerStyle())
            
            CustomTextField(
                placeholder: "Business Number",
                text: $viewModel.businessNumber,
                icon: "building.fill",
                keyboardType: .numberPad
            )
            
            CustomTextField(
                placeholder: "Account Number",
                text: $viewModel.accountNumber,
                icon: "number.circle.fill",
                keyboardType: .numberPad
            )
            
            CustomTextField(
                placeholder: "Amount (KES)",
                text: $viewModel.amountString,
                icon: "banknote.fill",
                keyboardType: .decimalPad
            )
            
            CustomButton(
                title: "Pay KES \(viewModel.amountString)",
                action: {
                    Task {
                        await viewModel.payPaybill()
                    }
                },
                isLoading: viewModel.isProcessing,
                isDisabled: !viewModel.isPaybillValid
            )
        }
    }
}

struct TransactionStatusForm: View {
    @ObservedObject var viewModel: MpesaViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            Text("Check Transaction Status")
                .font(.headline)
            
            CustomTextField(
                placeholder: "Checkout Request ID",
                text: $viewModel.checkoutRequestId,
                icon: "magnifyingglass"
            )
            
            CustomButton(
                title: "Check Status",
                action: {
                    Task {
                        await viewModel.checkTransactionStatus()
                    }
                },
                isLoading: viewModel.isProcessing,
                isDisabled: viewModel.checkoutRequestId.isEmpty
            )
        }
    }
}

struct RecentMpesaTransactionsView: View {
    let transactions: [MpesaTransaction]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Recent M-Pesa Transactions")
                .font(.headline)
                .padding(.horizontal)
            
            ForEach(transactions) { transaction in
                HStack {
                    Image(systemName: iconForType(transaction.type))
                        .foregroundColor(colorForStatus(transaction.status))
                        .frame(width: 30)
                    
                    VStack(alignment: .leading) {
                        Text(transaction.description)
                            .font(.subheadline)
                        Text(transaction.reference)
                            .font(.caption2)
                            .foregroundColor(.gray)
                    }
                    
                    Spacer()
                    
                    VStack(alignment: .trailing) {
                        Text("KES \(transaction.amount, specifier: "%.2f")")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                        Text(transaction.timestamp.formatted(date: .abbreviated, time: .shortened))
                            .font(.caption2)
                            .foregroundColor(.gray)
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
                
                if transaction.id != transactions.last?.id {
                    Divider()
                        .padding(.leading)
                }
            }
        }
        .padding(.vertical)
        .background(Color(.systemBackground))
    }
    
    private func iconForType(_ type: TransactionType) -> String {
        switch type {
        case .withdrawal: return "arrow.up.circle"
        case .paybill: return "building.columns"
        default: return "arrow.left.arrow.right"
        }
    }
    
    private func colorForStatus(_ status: TransactionStatus) -> Color {
        switch status {
        case .completed: return .green
        case .pending, .processing: return .orange
        case .failed: return .red
        default: return .gray
        }
    }
}
