//
//  TransactionLogsView.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//

import SwiftUI

struct TransactionLogsView: View {
    @ObservedObject var viewModel: AdminViewModel
    
    var body: some View {
        VStack {
            // Filters
            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    Picker("Date", selection: $viewModel.selectedDateFilter) {
                        ForEach(DateFilter.allCases, id: \.self) { filter in
                            Text(filter.rawValue).tag(filter)
                        }
                    }
                    .pickerStyle(MenuPickerStyle())
                    .frame(width: 120)
                    
                    Picker("Status", selection: $viewModel.selectedStatusFilter) {
                        Text("All").tag(Optional<TransactionStatus>.none)
                        ForEach([TransactionStatus.completed, .pending, .failed], id: \.self) { status in
                            Text(status.rawValue.capitalized).tag(Optional(status))
                        }
                    }
                    .pickerStyle(MenuPickerStyle())
                    .frame(width: 120)
                }
                .padding(.horizontal)
            }
            
            // Transactions List
            List(viewModel.filteredTransactions) { transaction in
                TransactionLogRow(transaction: transaction, viewModel: viewModel)
            }
        }
        .navigationTitle("Transaction Logs")
        .refreshable {
            await viewModel.loadData()
        }
    }
}

struct TransactionLogRow: View {
    let transaction: AdminTransaction
    @ObservedObject var viewModel: AdminViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: iconForType(transaction.type))
                    .foregroundColor(colorForStatus(transaction.status))
                
                VStack(alignment: .leading) {
                    Text(transaction.userName)
                        .font(.headline)
                    Text(transaction.reference)
                        .font(.caption2)
                        .foregroundColor(.gray)
                }
                
                Spacer()
                
                VStack(alignment: .trailing) {
                    Text("KES \(transaction.amount, specifier: "%.2f")")
                        .font(.headline)
                    
                    Text(transaction.status.rawValue.capitalized)
                        .font(.caption2)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(statusBackground(transaction.status))
                        .foregroundColor(.white)
                        .cornerRadius(4)
                }
            }
            
            Text(transaction.description)
                .font(.caption)
                .foregroundColor(.gray)
            
            HStack {
                Text(transaction.timestamp, style: .date)
                Text(transaction.timestamp, style: .time)
                Spacer()
                
                if transaction.status == .pending {
                    Menu {
                        Button("Approve") {
                            Task {
                                await viewModel.approveTransaction(
                                    transactionId: transaction.id,
                                    userId: transaction.userId
                                )
                            }
                        }
                        
                        Button("Reject", role: .destructive) {
                            // Show rejection reason dialog
                        }
                    } label: {
                        Label("Action", systemImage: "ellipsis.circle")
                    }
                }
            }
            .font(.caption2)
            .foregroundColor(.gray)
        }
        .padding(.vertical, 4)
    }
    
    private func iconForType(_ type: TransactionType) -> String {
        switch type {
        case .credit: return "arrow.down.circle"
        case .debit: return "arrow.up.circle"
        case .transfer: return "arrow.left.arrow.right.circle"
        case .paybill: return "building.columns.circle"
        case .withdrawal: return "banknote"
        case .deposit: return "banknote"
        }
    }
    
    private func colorForStatus(_ status: TransactionStatus) -> Color {
        switch status {
        case .completed: return .green
        case .pending, .processing: return .orange
        case .failed: return .red
        case .cancelled: return .gray
        }
    }
    
    private func statusBackground(_ status: TransactionStatus) -> Color {
        switch status {
        case .completed: return .green
        case .pending, .processing: return .orange
        case .failed: return .red
        case .cancelled: return .gray
        }
    }
}
