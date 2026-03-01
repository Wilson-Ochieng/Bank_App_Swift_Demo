//
//  RealtimeDatabaseService.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//

import Foundation
import FirebaseDatabase
import FirebaseAuth

class RealtimeDatabaseService {
    static let shared = RealtimeDatabaseService()
    private let ref: DatabaseReference
    
    private init() {
        ref = Database.database().reference()
    }
    
    // MARK: - User Management
    
    func createUserProfile(uid: String, email: String, fullName: String, phoneNumber: String) async throws {
        let userRef = ref.child("users").child(uid).child("profile")
        let profile: [String: Any] = [
            "fullName": fullName,
            "email": email,
            "phoneNumber": phoneNumber,
            "createdAt": ServerValue.timestamp(),
            "kycStatus": "pending",
            "dailyLimit": 300000.0, // KES 300,000 default limit
            "transactionLimit": 150000.0 // KES 150,000 per transaction
        ]
        
        try await userRef.setValue(profile)
        
        // Assign default user role
        try await assignRole(uid: uid, role: .user)
    }
    
    func assignRole(uid: String, role: UserRole) async throws {
        let roleRef = ref.child("roles").child(uid)
        try await roleRef.setValue(role.rawValue)
    }
    
    func getUserRole(uid: String) async throws -> UserRole {
        let snapshot = try await ref.child("roles").child(uid).getData()
        if let roleString = snapshot.value as? String,
           let role = UserRole(rawValue: roleString) {
            return role
        }
        return .user // Default role
    }
    
    // MARK: - Account Management
    
    func createBankAccount(uid: String, accountType: AccountType, initialDeposit: Double) async throws -> String {
        let accountsRef = ref.child("users").child(uid).child("accounts")
        let accountId = accountsRef.childByAutoId().key ?? UUID().uuidString
        
        // Generate Kenyan-style account number
        let accountNumber = generateAccountNumber(accountType: accountType)
        
        let account: [String: Any] = [
            "accountNumber": accountNumber,
            "type": accountType.rawValue,
            "balance": initialDeposit,
            "currency": "KES",
            "status": "active",
            "createdAt": ServerValue.timestamp(),
            "lastFour": String(accountNumber.suffix(4))
        ]
        
        try await accountsRef.child(accountId).setValue(account)
        return accountId
    }
    
    func getUserAccounts(uid: String) async throws -> [BankAccount] {
        let snapshot = try await ref.child("users").child(uid).child("accounts").getData()
        var accounts: [BankAccount] = []
        
        for child in snapshot.children {
            if let snapshot = child as? DataSnapshot,
               let dict = snapshot.value as? [String: Any] {
                let account = BankAccount(
                    id: snapshot.key,
                    accountNumber: dict["accountNumber"] as? String ?? "",
                    lastFour: dict["lastFour"] as? String ?? "",
                    type: AccountType(rawValue: dict["type"] as? String ?? "") ?? .checking,
                    balance: dict["balance"] as? Double ?? 0,
                    currency: dict["currency"] as? String ?? "KES",
                    isActive: dict["status"] as? String == "active",
                    createdAt: Date(timeIntervalSince1970: (dict["createdAt"] as? Double ?? 0) / 1000)
                )
                accounts.append(account)
            }
        }
        
        return accounts
    }
    
    // MARK: - Transaction Management
    
    func createTransaction(uid: String, transaction: MpesaTransaction) async throws {
        let transactionRef = ref.child("users").child(uid).child("transactions").childByAutoId()
        
        let transactionData: [String: Any] = [
            "amount": transaction.amount,
            "type": transaction.type.rawValue,
            "status": transaction.status.rawValue,
            "reference": transaction.reference,
            "phoneNumber": transaction.phoneNumber ?? "",
            "description": transaction.description,
            "timestamp": ServerValue.timestamp(),
            "balance": transaction.balance ?? 0
        ]
        
        try await transactionRef.setValue(transactionData)
        
        // Update account balance
        if let accountId = transaction.accountId {
            try await updateAccountBalance(uid: uid, accountId: accountId, amount: transaction.amount, isCredit: transaction.type == .credit)
        }
    }
    
    func getUserTransactions(uid: String, limit: Int = 50) async throws -> [MpesaTransaction] {
        let snapshot = try await ref.child("users").child(uid).child("transactions")
            .queryOrdered(byChild: "timestamp")
            .queryLimited(toLast: UInt(limit))
            .getData()
        
        return parseTransactions(snapshot: snapshot)
    }
    
    // MARK: - M-Pesa Specific
    
    func saveMpesaSTKPush(phoneNumber: String, amount: Double, reference: String) async throws -> String {
        let mpesaRef = ref.child("mpesa").child("transactions").childByAutoId()
        let checkoutId = mpesaRef.key ?? UUID().uuidString
        
        let stkData: [String: Any] = [
            "phoneNumber": phoneNumber,
            "amount": amount,
            "reference": reference,
            "status": "pending",
            "timestamp": ServerValue.timestamp(),
            "checkoutRequestId": checkoutId
        ]
        
        try await mpesaRef.setValue(stkData)
        return checkoutId
    }
    
    func updateSTKPushStatus(checkoutRequestId: String, status: String, mpesaReceipt: String?) async throws {
        let query = try await ref.child("mpesa").child("transactions")
            .queryOrdered(byChild: "checkoutRequestId")
            .queryEqual(toValue: checkoutRequestId)
            .getData()
        
        for child in query.children {
            if let snapshot = child as? DataSnapshot {
                try await snapshot.ref.updateChildValues([
                    "status": status,
                    "mpesaReceipt": mpesaReceipt ?? "",
                    "completedAt": ServerValue.timestamp()
                ])
            }
        }
    }
    
    // MARK: - Paybill
    
    func processPaybill(uid: String, paybill: PaybillRequest) async throws {
        let paybillRef = ref.child("mpesa").child("paybills").childByAutoId()
        
        let paybillData: [String: Any] = [
            "businessNumber": paybill.businessNumber,
            "accountNumber": paybill.accountNumber,
            "amount": paybill.amount,
            "status": "processing",
            "userId": uid,
            "timestamp": ServerValue.timestamp()
        ]
        
        try await paybillRef.setValue(paybillData)
    }
    
    // MARK: - Admin Functions
    
    func getAllUsers() async throws -> [(uid: String, profile: [String: Any])] {
        let snapshot = try await ref.child("users").getData()
        var users: [(String, [String: Any])] = []
        
        for child in snapshot.children {
            if let snapshot = child as? DataSnapshot,
               let profile = snapshot.childSnapshot(forPath: "profile").value as? [String: Any] {
                users.append((snapshot.key, profile))
            }
        }
        
        return users
    }
    
    func updateExchangeRates(rates: [String: Double]) async throws {
        try await ref.child("system").child("exchangeRates").setValue(rates)
    }
    
    // MARK: - Helper Methods
    
    private func generateAccountNumber(accountType: AccountType) -> String {
        let prefix: String
        switch accountType {
        case .checking:
            prefix = "11" // Typical Kenyan bank prefix for current accounts
        case .savings:
            prefix = "01" // Savings account prefix
        case .credit:
            prefix = "50" // Credit card prefix
        case .investment:
            prefix = "70" // Investment account prefix
        }
        
        let random = Int.random(in: 1000000...9999999)
        return "\(prefix)\(random)"
    }
    
    private func updateAccountBalance(uid: String, accountId: String, amount: Double, isCredit: Bool) async throws {
        let accountRef = ref.child("users").child(uid).child("accounts").child(accountId).child("balance")
        
        try await accountRef.runTransactionBlock({ currentData in
            if var balance = currentData.value as? Double {
                if isCredit {
                    balance += amount
                } else {
                    balance -= amount
                }
                currentData.value = balance
            }
            return TransactionResult.success(withValue: currentData)
        })
    }
    
    private func parseTransactions(snapshot: DataSnapshot) -> [MpesaTransaction] {
        var transactions: [MpesaTransaction] = []
        
        for child in snapshot.children {
            if let snapshot = child as? DataSnapshot,
               let dict = snapshot.value as? [String: Any] {
                
                let transaction = MpesaTransaction(
                    id: snapshot.key,
                    amount: dict["amount"] as? Double ?? 0,
                    type: TransactionType(rawValue: dict["type"] as? String ?? "") ?? .debit,
                    status: TransactionStatus(rawValue: dict["status"] as? String ?? "") ?? .pending,
                    reference: dict["reference"] as? String ?? "",
                    phoneNumber: dict["phoneNumber"] as? String,
                    description: dict["description"] as? String ?? "",
                    accountId: dict["accountId"] as? String,
                    balance: dict["balance"] as? Double,
                    mpesaReceipt: dict["mpesaReceipt"] as? String,
                    timestamp: Date(timeIntervalSince1970: (dict["timestamp"] as? Double ?? 0) / 1000)
                )
                transactions.append(transaction)
            }
        }
        
        return transactions.sorted { $0.timestamp > $1.timestamp }
    }
}
