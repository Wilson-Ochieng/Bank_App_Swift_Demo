//
//  TransfersView.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 02/03/2026.
//

//
//  TransfersView.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//

import SwiftUI

struct TransfersView: View {
    @StateObject private var viewModel = TransfersViewModel()
    @State private var selectedTransferType: TransferType = .internal
    @State private var showingConfirmation = false
    
    enum TransferType: String, CaseIterable {
        case `internal` = "Same Bank"
        case external = "Other Bank"
        case international = "International"
        
        var icon: String {
            switch self {
            case .internal: return "arrow.left.arrow.right"
            case .external: return "building.2"
            case .international: return "globe"
            }
        }
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Transfer Type Picker
                    Picker("Transfer Type", selection: $selectedTransferType) {
                        ForEach(TransferType.allCases, id: \.self) { type in
                            Label(type.rawValue, systemImage: type.icon).tag(type)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .padding(.horizontal)
                    
                    // From Account
                    VStack(alignment: .leading, spacing: 8) {
                        Text("From Account")
                            .font(.headline)
                        
                        Picker("Select Account", selection: $viewModel.fromAccountId) {
                            Text("Choose account").tag(String?.none)
                            ForEach(viewModel.accounts) { account in
                                Text("\(account.type.rawValue) •••• \(account.lastFour) - KES \(account.balance, specifier: "%.2f")")
                                    .tag(account.id as String?)
                            }
                        }
                        .pickerStyle(MenuPickerStyle())
                        .padding(10)
                        .background(Color(.systemGray6))
                        .cornerRadius(8)
                    }
                    .padding(.horizontal)
                    
                    // To Account (based on transfer type)
                    if selectedTransferType == .internal {
                        InternalTransferForm(viewModel: viewModel)
                    } else if selectedTransferType == .external {
                        ExternalTransferForm(viewModel: viewModel)
                    } else {
                        InternationalTransferForm(viewModel: viewModel)
                    }
                    
                    // Amount
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Amount")
                            .font(.headline)
                        
                        HStack {
                            Text("KES")
                                .foregroundColor(.gray)
                            TextField("0.00", text: $viewModel.amountString)
                                .keyboardType(.decimalPad)
                                .font(.title2)
                        }
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(8)
                        
                        if let selectedAccount = viewModel.selectedFromAccount {
                            HStack {
                                Image(systemName: selectedAccount.balance >= viewModel.amount ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                                    .foregroundColor(selectedAccount.balance >= viewModel.amount ? .green : .red)
                                Text("Available: KES \(selectedAccount.balance, specifier: "%.2f")")
                                    .font(.caption)
                            }
                        }
                    }
                    .padding(.horizontal)
                    
                    // Description
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Description (Optional)")
                            .font(.headline)
                        
                        TextField("e.g., Rent payment", text: $viewModel.description)
                            .padding()
                            .background(Color(.systemGray6))
                            .cornerRadius(8)
                    }
                    .padding(.horizontal)
                    
                    // Transfer Button
                    Button(action: {
                        showingConfirmation = true
                    }) {
                        HStack {
                            Image(systemName: "paperplane.fill")
                            Text("Transfer KES \(viewModel.amountString)")
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(viewModel.isValid ? Color.blue : Color.gray)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                    }
                    .disabled(!viewModel.isValid)
                    .padding(.horizontal)
                    .padding(.top)
                }
                .padding(.vertical)
            }
            .navigationTitle("Transfer Funds")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showingConfirmation) {
                TransferConfirmationView(viewModel: viewModel, isPresented: $showingConfirmation)
            }
            .alert("Error", isPresented: $viewModel.showError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(viewModel.errorMessage)
            }
            .task {
                await viewModel.loadAccounts()
            }
        }
    }
}

// MARK: - Internal Transfer Form
struct InternalTransferForm: View {
    @ObservedObject var viewModel: TransfersViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("To Account")
                .font(.headline)
            
            Picker("Select Account", selection: $viewModel.toAccountId) {
                Text("Choose account").tag(String?.none)
                ForEach(viewModel.accounts.filter { $0.id != viewModel.fromAccountId }) { account in
                    Text("\(account.type.rawValue) •••• \(account.lastFour)")
                        .tag(account.id as String?)
                }
            }
            .pickerStyle(MenuPickerStyle())
            .padding(10)
            .background(Color(.systemGray6))
            .cornerRadius(8)
        }
        .padding(.horizontal)
    }
}

// MARK: - External Transfer Form
struct ExternalTransferForm: View {
    @ObservedObject var viewModel: TransfersViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Beneficiary Details")
                .font(.headline)
                .padding(.horizontal)
            
            VStack(spacing: 10) {
                TextField("Bank Name", text: $viewModel.bankName)
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
                
                TextField("Account Number", text: $viewModel.externalAccountNumber)
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
                    .keyboardType(.numberPad)
                
                TextField("Account Name", text: $viewModel.accountName)
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
            }
            .padding(.horizontal)
        }
    }
}

// MARK: - International Transfer Form
struct InternationalTransferForm: View {
    @ObservedObject var viewModel: TransfersViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("International Transfer")
                .font(.headline)
                .padding(.horizontal)
            
            VStack(spacing: 10) {
                TextField("Beneficiary Name", text: $viewModel.beneficiaryName)
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
                
                TextField("IBAN/SWIFT", text: $viewModel.iban)
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
                
                TextField("BIC/SWIFT Code", text: $viewModel.bicSwift)
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
                
                Picker("Currency", selection: $viewModel.currency) {
                    Text("USD").tag("USD")
                    Text("EUR").tag("EUR")
                    Text("GBP").tag("GBP")
                }
                .pickerStyle(SegmentedPickerStyle())
                .padding(.horizontal)
                
                if viewModel.currency != "KES" {
                    HStack {
                        Text("Exchange Rate:")
                        Spacer()
                        Text("1 KES = \(viewModel.exchangeRate, specifier: "%.4f") \(viewModel.currency)")
                    }
                    .font(.caption)
                    .padding(.horizontal)
                    
                    HStack {
                        Text("You'll receive:")
                        Spacer()
                        Text("\(viewModel.currency) \(viewModel.convertedAmount, specifier: "%.2f")")
                            .fontWeight(.bold)
                    }
                    .padding(.horizontal)
                }
            }
        }
    }
}

// MARK: - Transfer Confirmation View
struct TransferConfirmationView: View {
    @ObservedObject var viewModel: TransfersViewModel
    @Binding var isPresented: Bool
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        NavigationView {
            List {
                Section("Transfer Details") {
                    DetailRow(label: "From", value: viewModel.selectedFromAccount?.type.rawValue ?? "")
                    DetailRow(label: "Account", value: "•••• \(viewModel.selectedFromAccount?.lastFour ?? "")")
                    DetailRow(label: "To", value: viewModel.toAccountDisplay)
                    DetailRow(label: "Amount", value: "KES \(viewModel.amountString)")
                    if !viewModel.description.isEmpty {
                        DetailRow(label: "Description", value: viewModel.description)
                    }
                }
                
                Section("Fees") {
                    DetailRow(label: "Transfer Fee", value: String(format: "KES %.2f", viewModel.transferFee))
                    DetailRow(label: "Total Debit", value: String(format: "KES %.2f", viewModel.totalDebit))
                        .fontWeight(.bold)
                }
                
                Section {
                    Button("Confirm Transfer") {
                        Task {
                            await viewModel.executeTransfer()
                            if !viewModel.showError {
                                isPresented = false
                                presentationMode.wrappedValue.dismiss()
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .foregroundColor(.white)
                    .listRowBackground(Color.green)
                }
                
                Section {
                    Button("Cancel", role: .destructive) {
                        isPresented = false
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle("Confirm Transfer")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        isPresented = false
                    }
                }
            }
        }
    }
}

struct DetailRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Text(label)
                .foregroundColor(.gray)
            Spacer()
            Text(value)
                .fontWeight(.medium)
        }
        .padding(.vertical, 4)
    }
}

