//
//  MpesaViewModel.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//

import Foundation
import SwiftUI
import Combine
import FirebaseAuth  // Add this import

@MainActor
class MpesaViewModel: ObservableObject {
    // MARK: - Published Properties
    @Published var accounts: [BankAccount] = []
    @Published var recentTransactions: [MpesaTransaction] = []
    @Published var selectedAction: MpesaAction?
    
    // Form Fields
    @Published var selectedAccountId: String?
    @Published var phoneNumber = ""
    @Published var amountString = ""
    @Published var description = ""
    @Published var businessNumber = ""
    @Published var accountNumber = ""
    @Published var checkoutRequestId = ""
    
    // Buy Goods (Till) fields
    @Published var tillNumber = ""
    
    // UI State
    @Published var isLoading = false
    @Published var isProcessing = false
    @Published var showAlert = false
    @Published var alertMessage = ""
    
    // Transaction fee
    @Published var transactionFee: Double = 35.0
    
    // User info
    @Published var userPhoneNumber = ""
    @Published var totalBalance: Double?
    
    // MARK: - Dependencies
    private let mpesaService = MpesaService.shared
    private let db = RealtimeDatabaseService.shared
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Computed Properties
    var amount: Double {
        return Double(amountString) ?? 0
    }
    
    var selectedAccount: BankAccount? {
        guard let id = selectedAccountId else { return nil }
        return accounts.first { $0.id == id }
    }
    
    var isSendValid: Bool {
        !phoneNumber.isEmpty &&
        amount >= 10 &&
        amount <= 150000 &&
        selectedAccount != nil &&
        (selectedAccount?.balance ?? 0) >= amount
    }
    
    var isWithdrawValid: Bool {
        !phoneNumber.isEmpty &&
        amount >= 10 &&
        amount <= 70000 && // M-Pesa max withdrawal
        selectedAccount != nil &&
        (selectedAccount?.balance ?? 0) >= amount
    }
    
    var isPaybillValid: Bool {
        !businessNumber.isEmpty &&
        !accountNumber.isEmpty &&
        amount >= 10 &&
        amount <= 150000 &&
        selectedAccount != nil &&
        (selectedAccount?.balance ?? 0) >= amount
    }
    
    var isBuyGoodsValid: Bool {
        !tillNumber.isEmpty &&
        amount >= 10 &&
        amount <= 70000 &&
        selectedAccount != nil &&
        (selectedAccount?.balance ?? 0) >= amount
    }
    
    // MARK: - Initialization
    init() {
        setupSubscribers()
        
        // Don't call async methods in init
        Task {
            await loadUserAccounts()
            await loadRecentTransactions()
        }
    }
    
    private func setupSubscribers() {
        mpesaService.$isProcessing
            .receive(on: DispatchQueue.main)
            .assign(to: &$isProcessing)
        
        mpesaService.$error
            .receive(on: DispatchQueue.main)
            .sink { [weak self] error in
                if let error = error {
                    self?.alertMessage = error
                    self?.showAlert = true
                }
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Data Loading
    func loadUserAccounts() async {
        await MainActor.run { isLoading = true }
        defer { Task { await MainActor.run { self.isLoading = false } } }
        
        guard let uid = Auth.auth().currentUser?.uid else {
            await MainActor.run {
                self.alertMessage = "User not authenticated"
                self.showAlert = true
            }
            return
        }
        
        do {
            let fetchedAccounts = try await db.getUserAccounts(uid: uid)
            await MainActor.run {
                self.accounts = fetchedAccounts
                self.selectedAccountId = fetchedAccounts.first?.id
                
                // Calculate total balance
                self.totalBalance = fetchedAccounts.reduce(0) { $0 + $1.balance }
            }
            
            // Load user profile to get phone number
            if let profile = try? await db.getUserProfile(uid: uid) {
                await MainActor.run {
                    self.userPhoneNumber = profile["phoneNumber"] as? String ?? ""
                }
            }
            
        } catch {
            await MainActor.run {
                self.alertMessage = error.localizedDescription
                self.showAlert = true
            }
        }
    }
    
    func loadRecentTransactions() async {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        
        do {
            let allTransactions = try await db.getUserTransactions(uid: uid, limit: 20)
            await MainActor.run {
                self.recentTransactions = allTransactions.filter {
                    $0.type == .withdrawal || $0.type == .paybill || $0.type == .deposit
                }
            }
        } catch {
            print("Error loading transactions: \(error)")
        }
    }
    
    // MARK: - M-Pesa Actions
    
    /// Send money to M-Pesa (STK Push)
    func sendToMpesa() async {
        guard let accountId = selectedAccountId else {
            await showError("Please select an account")
            return
        }
        
        guard isSendValid else {
            await showError("Please check your input and try again")
            return
        }
        
        do {
            let response = try await mpesaService.initiateSTKPush(
                amount: amount,
                phoneNumber: phoneNumber,
                accountReference: "SecureBank",
                description: description.isEmpty ? "Send to M-Pesa" : description
            )
            
            await MainActor.run {
                alertMessage = "✅ STK Push sent!\n\nCheck your phone to complete transaction.\nReference: \(response.CheckoutRequestID)"
                showAlert = true
                clearForm()
            }
            
            await loadRecentTransactions()
            
        } catch {
            await showError(error.localizedDescription)
        }
    }
    
    /// Withdraw from bank to M-Pesa
    func withdrawToMpesa() async {
        guard let accountId = selectedAccountId else {
            await showError("Please select an account")
            return
        }
        
        guard isWithdrawValid else {
            await showError("Please check your input and try again")
            return
        }
        
        // Format phone number
        let formattedPhone = formatPhoneNumber(phoneNumber)
        
        do {
            // Create transaction record
            guard let uid = Auth.auth().currentUser?.uid else { return }
            
            let transaction = MpesaTransaction(
                amount: amount,
                type: .withdrawal,
                status: .processing,
                reference: "WDR\(Int(Date().timeIntervalSince1970))",
                phoneNumber: formattedPhone,
                description: description.isEmpty ? "Withdrawal to M-Pesa" : description,
                accountId: accountId,
                balance: (selectedAccount?.balance ?? 0) - amount - transactionFee
            )
            
            try await db.createTransaction(uid: uid, transaction: transaction)
            
            await MainActor.run {
                alertMessage = "✅ Withdrawal initiated!\n\nKES \(String(format: "%.2f", amount)) sent to \(formattedPhone)"
                showAlert = true
                clearForm()
            }
            
            await loadUserAccounts()
            await loadRecentTransactions()
            
        } catch {
            await showError(error.localizedDescription)
        }
    }
    
    /// Pay via Paybill
    func payPaybill() async {
        guard let accountId = selectedAccountId else {
            await showError("Please select an account")
            return
        }
        
        guard isPaybillValid else {
            await showError("Please check your input and try again")
            return
        }
        
        let paybillRequest = PaybillRequest(
            businessNumber: businessNumber,
            accountNumber: accountNumber,
            amount: amount,
            reference: "PBL\(Int(Date().timeIntervalSince1970))"
        )
        
        do {
            guard let uid = Auth.auth().currentUser?.uid else { return }
            
            let transaction = MpesaTransaction(
                amount: amount,
                type: .paybill,
                status: .processing,
                reference: "PBL\(Int(Date().timeIntervalSince1970))",
                phoneNumber: nil,
                description: "Paybill: \(businessNumber) - \(accountNumber)",
                accountId: accountId,
                balance: (selectedAccount?.balance ?? 0) - amount - transactionFee
            )
            
            try await db.createTransaction(uid: uid, transaction: transaction)
            try await db.processPaybill(uid: uid, paybill: paybillRequest)
            
            await MainActor.run {
                alertMessage = "✅ Paybill payment initiated!\n\nKES \(String(format: "%.2f", amount)) paid to \(businessNumber)"
                showAlert = true
                clearForm()
            }
            
            await loadUserAccounts()
            await loadRecentTransactions()
            
        } catch {
            await showError(error.localizedDescription)
        }
    }
    
    /// Buy Goods (Till Number)
    func buyGoods() async {
        guard let accountId = selectedAccountId else {
            await showError("Please select an account")
            return
        }
        
        guard isBuyGoodsValid else {
            await showError("Please check your input and try again")
            return
        }
        
        do {
            guard let uid = Auth.auth().currentUser?.uid else { return }
            
            let transaction = MpesaTransaction(
                amount: amount,
                type: .debit,
                status: .processing,
                reference: "TILL\(Int(Date().timeIntervalSince1970))",
                phoneNumber: nil,
                description: "Buy Goods - Till \(tillNumber)",
                accountId: accountId,
                balance: (selectedAccount?.balance ?? 0) - amount - transactionFee
            )
            
            try await db.createTransaction(uid: uid, transaction: transaction)
            
            await MainActor.run {
                alertMessage = "✅ Payment initiated!\n\nKES \(String(format: "%.2f", amount)) paid to Till \(tillNumber)"
                showAlert = true
                clearForm()
            }
            
            await loadUserAccounts()
            await loadRecentTransactions()
            
        } catch {
            await showError(error.localizedDescription)
        }
    }
    
    /// Check transaction status
    func checkTransactionStatus() async {
        guard !checkoutRequestId.isEmpty else { return }
        
        do {
            // This would call the M-Pesa API to check status
            // For now, simulate a response
            await MainActor.run {
                alertMessage = "Transaction Status: Pending\nPlease check again later"
                showAlert = true
            }
            
        } catch {
            await showError(error.localizedDescription)
        }
    }
    
    // MARK: - Helper Methods
    
    private func clearForm() {
        phoneNumber = ""
        amountString = ""
        description = ""
        businessNumber = ""
        accountNumber = ""
        checkoutRequestId = ""
        tillNumber = ""
    }
    
    private func formatPhoneNumber(_ number: String) -> String {
        var cleaned = number.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if cleaned.hasPrefix("0") {
            cleaned = "254" + cleaned.dropFirst()
        } else if cleaned.hasPrefix("+254") {
            cleaned = String(cleaned.dropFirst())
        }
        
        return cleaned
    }
    
    private func showError(_ message: String) async {
        await MainActor.run {
            self.alertMessage = message
            self.showAlert = true
        }
    }
}

// MARK: - MpesaAction Enum
enum MpesaAction {
    case send, withdraw, paybill, status, buyGoods, statement
}
