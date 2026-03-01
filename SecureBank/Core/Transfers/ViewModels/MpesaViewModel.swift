//
//  MpesaViewModel.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//

import Foundation
import SwiftUI
import Combine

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
    
    // UI State
    @Published var isLoading = false
    @Published var isProcessing = false
    @Published var showAlert = false
    @Published var alertMessage = ""
    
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
    
    // MARK: - Initialization
    init() {
        loadUserAccounts()
        setupSubscribers()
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
        isLoading = true
        defer { isLoading = false }
        
        guard let uid = Auth.auth().currentUser?.uid else { return }
        
        do {
            accounts = try await db.getUserAccounts(uid: uid)
            selectedAccountId = accounts.first?.id
        } catch {
            alertMessage = error.localizedDescription
            showAlert = true
        }
    }
    
    func loadRecentTransactions() async {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        
        do {
            let allTransactions = try await db.getUserTransactions(uid: uid, limit: 20)
            recentTransactions = allTransactions.filter {
                $0.type == .withdrawal || $0.type == .paybill
            }
        } catch {
            print("Error loading transactions: \(error)")
        }
    }
    
    // MARK: - M-Pesa Actions
    func sendToMpesa() async {
        guard let accountId = selectedAccountId else { return }
        
        do {
            // Initiate STK Push
            let response = try await mpesaService.initiateSTKPush(
                amount: amount,
                phoneNumber: phoneNumber,
                accountReference: "SecureBank",
                description: description.isEmpty ? "Send to M-Pesa" : description
            )
            
            alertMessage = "STK Push sent. Check your phone to complete transaction. Reference: \(response.CheckoutRequestID)"
            showAlert = true
            
            // Clear form
            clearForm()
            
            // Refresh transactions
            await loadRecentTransactions()
            
        } catch {
            alertMessage = error.localizedDescription
            showAlert = true
        }
    }
    
    func withdrawToMpesa() async {
        guard let accountId = selectedAccountId else { return }
        
        do {
            try await mpesaService.withdrawToMpesa(
                amount: amount,
                phoneNumber: phoneNumber,
                accountId: accountId
            )
            
            alertMessage = "Withdrawal initiated successfully. Money sent to \(phoneNumber)"
            showAlert = true
            
            // Clear form
            clearForm()
            
            // Refresh accounts and transactions
            await loadUserAccounts()
            await loadRecentTransactions()
            
        } catch {
            alertMessage = error.localizedDescription
            showAlert = true
        }
    }
    
    func payPaybill() async {
        guard let accountId = selectedAccountId else { return }
        
        let paybill = PaybillRequest(
            businessNumber: businessNumber,
            accountNumber: accountNumber,
            amount: amount,
            reference: "Paybill \(Date().mpesaTimestamp)"
        )
        
        do {
            try await mpesaService.payPaybill(paybill: paybill, accountId: accountId)
            
            alertMessage = "Paybill payment of KES \(amount) to \(businessNumber) initiated"
            showAlert = true
            
            // Clear form
            clearForm()
            
            // Refresh accounts and transactions
            await loadUserAccounts()
            await loadRecentTransactions()
            
        } catch {
            alertMessage = error.localizedDescription
            showAlert = true
        }
    }
    
    func checkTransactionStatus() async {
        do {
            let status = try await mpesaService.queryTransactionStatus(checkoutRequestID: checkoutRequestId)
            
            let resultCode = status.Body.stkCallback.ResultCode
            let resultDesc = status.Body.stkCallback.ResultDesc
            
            if resultCode == 0 {
                let receipt = status.Body.stkCallback.CallbackMetadata?.Item.first(where: { $0.Name == "MpesaReceiptNumber" })?.Value ?? "N/A"
                alertMessage = "Transaction completed successfully!\nReceipt: \(receipt)\n\(resultDesc)"
            } else {
                alertMessage = "Transaction failed: \(resultDesc)"
            }
            showAlert = true
            
        } catch {
            alertMessage = error.localizedDescription
            showAlert = true
        }
    }
    
    // MARK: - Helpers
    private func clearForm() {
        phoneNumber = ""
        amountString = ""
        description = ""
        businessNumber = ""
        accountNumber = ""
        checkoutRequestId = ""
    }
}

enum MpesaAction {
    case send, withdraw, paybill, status
}
