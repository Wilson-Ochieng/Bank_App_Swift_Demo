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
            "lastActive": ServerValue.timestamp(),
            "kycStatus": UserProfile.KYCStatus.pending.rawValue,
            "dailyLimit": 300000.0, // KES 300,000 default limit
            "transactionLimit": 150000.0, // KES 150,000 per transaction
            "status": "active"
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
    
    func updateUserProfile(uid: String, updates: [String: Any]) async throws {
        let profileRef = ref.child("users").child(uid).child("profile")
        try await profileRef.updateChildValues(updates)
    }
    
    func updateUserLastActive(uid: String) async throws {
        let lastActiveRef = ref.child("users").child(uid).child("profile").child("lastActive")
        try await lastActiveRef.setValue(ServerValue.timestamp())
    }
    
    func getUserProfile(uid: String) async throws -> [String: Any]? {
        let snapshot = try await ref.child("users").child(uid).child("profile").getData()
        return snapshot.value as? [String: Any]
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
    
    // In RealtimeDatabaseService.swift, update the getUserAccounts method:

    func getUserAccounts(uid: String) async throws -> [BankAccount] {
        let snapshot = try await ref.child("users").child(uid).child("accounts").getData()
        var accounts: [BankAccount] = []
        
        for child in snapshot.children {
            if let snapshot = child as? DataSnapshot,
               let dict = snapshot.value as? [String: Any] {
                
                // Check which BankAccount initializer you're using
                // Based on your AccountModel.swift, your BankAccount likely has this structure:
                let account = BankAccount(
                    accountNumber: dict["accountNumber"] as? String ?? "",
                    lastFour: dict["lastFour"] as? String ?? "",
                    type: AccountType(rawValue: dict["type"] as? String ?? "") ?? .checking,
                    balance: dict["balance"] as? Double ?? 0,
                    currency: dict["currency"] as? String ?? "KES"
                    // Note: No id, isActive, or createdAt parameters here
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
            "balance": transaction.balance ?? 0,
            "accountId": transaction.accountId ?? ""
        ]
        
        try await transactionRef.setValue(transactionData)
        
        // Also add to global transactions for admin view
        let globalTransactionRef = ref.child("transactions").childByAutoId()
        let globalTransactionData: [String: Any] = [
            "userId": uid,
            "userName": "", // This would need to be fetched
            "amount": transaction.amount,
            "type": transaction.type.rawValue,
            "status": transaction.status.rawValue,
            "reference": transaction.reference,
            "description": transaction.description,
            "timestamp": ServerValue.timestamp()
        ]
        try await globalTransactionRef.setValue(globalTransactionData)
        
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
    
    func updateTransactionStatus(uid: String, transactionId: String, status: TransactionStatus, reason: String? = nil) async throws {
        let transactionRef = ref.child("users").child(uid).child("transactions").child(transactionId)
        
        var updates: [String: Any] = [
            "status": status.rawValue
        ]
        
        if let reason = reason {
            updates["failureReason"] = reason
        }
        
        try await transactionRef.updateChildValues(updates)
        
        // Also update in global transactions
        let globalQuery = try await ref.child("transactions")
            .queryOrdered(byChild: "reference")
            .queryEqual(toValue: transactionId) // Assuming reference is transactionId
            .getData()
        
        for child in globalQuery.children {
            if let snapshot = child as? DataSnapshot {
                try await snapshot.ref.updateChildValues(["status": status.rawValue])
            }
        }
    }
    
    func getAllTransactions(limit: Int = 100) async throws -> [AdminTransaction] {
        let snapshot = try await ref.child("transactions")
            .queryOrdered(byChild: "timestamp")
            .queryLimited(toLast: UInt(limit))
            .getData()
        
        var transactions: [AdminTransaction] = []
        
        for child in snapshot.children {
            if let snapshot = child as? DataSnapshot,
               let dict = snapshot.value as? [String: Any] {
                
                // Fetch user name if not present
                var userName = dict["userName"] as? String ?? ""
                if userName.isEmpty, let userId = dict["userId"] as? String {
                    if let profile = try? await getUserProfile(uid: userId) {
                        userName = profile["fullName"] as? String ?? ""
                    }
                }
                
                let transaction = AdminTransaction(
                    id: snapshot.key,
                    userId: dict["userId"] as? String ?? "",
                    userName: userName,
                    amount: dict["amount"] as? Double ?? 0,
                    type: TransactionType(rawValue: dict["type"] as? String ?? "") ?? .debit,
                    status: TransactionStatus(rawValue: dict["status"] as? String ?? "") ?? .pending,
                    reference: dict["reference"] as? String ?? "",
                    description: dict["description"] as? String ?? "",
                    timestamp: Date(timeIntervalSince1970: (dict["timestamp"] as? Double ?? 0) / 1000)
                )
                transactions.append(transaction)
            }
        }
        
        return transactions.sorted { $0.timestamp > $1.timestamp }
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
    
    func getMpesaSettings() async throws -> MpesaSettings? {
        let snapshot = try await ref.child("system").child("mpesa").getData()
        guard let dict = snapshot.value as? [String: Any] else { return nil }
        
        return MpesaSettings(
            businessShortCode: dict["businessShortCode"] as? String ?? "",
            consumerKey: dict["consumerKey"] as? String ?? "",
            consumerSecret: dict["consumerSecret"] as? String ?? "",
            passkey: dict["passkey"] as? String ?? "",
            callbackURL: dict["callbackURL"] as? String ?? "",
            transactionFee: dict["transactionFee"] as? Double ?? 35.0,
            withdrawalFee: dict["withdrawalFee"] as? Double ?? 45.0,
            dailyLimit: dict["dailyLimit"] as? Double ?? 300000.0,
            minAmount: dict["minAmount"] as? Double ?? 10.0,
            maxAmount: dict["maxAmount"] as? Double ?? 150000.0,
            isActive: dict["isActive"] as? Bool ?? true
        )
    }
    
    func updateMpesaSettings(settings: MpesaSettings) async throws {
        let settingsRef = ref.child("system").child("mpesa")
        try await settingsRef.setValue(settings.dictionary)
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
            "timestamp": ServerValue.timestamp(),
            "reference": paybill.reference
        ]
        
        try await paybillRef.setValue(paybillData)
    }
    
    // MARK: - System Settings
    
    func getSystemSettings() async throws -> SystemSettings? {
        let snapshot = try await ref.child("system").child("settings").getData()
        guard let dict = snapshot.value as? [String: Any] else { return nil }
        
        let kycTiersData = dict["kycTiers"] as? [[String: Any]] ?? []
        let kycTiers = kycTiersData.compactMap { tierDict -> KYCTier? in
            guard let level = tierDict["level"] as? Int,
                  let dailyLimit = tierDict["dailyLimit"] as? Double,
                  let transactionLimit = tierDict["transactionLimit"] as? Double,
                  let requirements = tierDict["requirements"] as? [String] else {
                return nil
            }
            return KYCTier(level: level, dailyLimit: dailyLimit, transactionLimit: transactionLimit, requirements: requirements)
        }
        
        return SystemSettings(
            maintenanceMode: dict["maintenanceMode"] as? Bool ?? false,
            allowNewRegistrations: dict["allowNewRegistrations"] as? Bool ?? true,
            requireKYC: dict["requireKYC"] as? Bool ?? true,
            kycTiers: kycTiers,
            supportPhone: dict["supportPhone"] as? String ?? "+254712345678",
            supportEmail: dict["supportEmail"] as? String ?? "support@securebank.co.ke"
        )
    }
    
    func updateSystemSettings(settings: SystemSettings) async throws {
        let settingsRef = ref.child("system").child("settings")
        try await settingsRef.setValue(settings.dictionary)
    }
    
    // MARK: - Exchange Rates
    
    func getExchangeRates() async throws -> [String: Double] {
        let snapshot = try await ref.child("system").child("exchangeRates").getData()
        return snapshot.value as? [String: Double] ?? [:]
    }
    
    func updateExchangeRates(rates: [String: Double]) async throws {
        try await ref.child("system").child("exchangeRates").setValue(rates)
    }
    
    // MARK: - Admin Functions
    
    func getAllUsers() async throws -> [(uid: String, profile: [String: Any])] {
        let snapshot = try await ref.child("users").getData()
        var users: [(String, [String: Any])] = []
        
        for child in snapshot.children {
            if let snapshot = child as? DataSnapshot,
               let profile = snapshot.childSnapshot(forPath: "profile").value as? [String: Any] {
                var enrichedProfile = profile
                // Add lastActive if not present
                if enrichedProfile["lastActive"] == nil {
                    enrichedProfile["lastActive"] = enrichedProfile["createdAt"]
                }
                users.append((snapshot.key, enrichedProfile))
            }
        }
        
        return users
    }
    
    func getPendingApprovalsCount() async throws -> Int {
        let users = try await getAllUsers()
        return users.filter { _, profile in
            (profile["kycStatus"] as? String) == UserProfile.KYCStatus.pending.rawValue
        }.count
    }
    
    func getTodayTransactionVolume() async throws -> Double {
        let transactions = try await getAllTransactions(limit: 1000)
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        return transactions
            .filter { calendar.isDate($0.timestamp, inSameDayAs: today) }
            .reduce(0) { $0 + $1.amount }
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
    
    // MARK: - Database Reference Access
    func getReference() -> DatabaseReference {
        return ref
    }
}

// Helper extensions to convert models to dictionaries
extension MpesaSettings {
    var dictionary: [String: Any] {
        return [
            "businessShortCode": businessShortCode,
            "consumerKey": consumerKey,
            "consumerSecret": consumerSecret,
            "passkey": passkey,
            "callbackURL": callbackURL,
            "transactionFee": transactionFee,
            "withdrawalFee": withdrawalFee,
            "dailyLimit": dailyLimit,
            "minAmount": minAmount,
            "maxAmount": maxAmount,
            "isActive": isActive
        ]
    }
}

extension SystemSettings {
    var dictionary: [String: Any] {
        return [
            "maintenanceMode": maintenanceMode,
            "allowNewRegistrations": allowNewRegistrations,
            "requireKYC": requireKYC,
            "kycTiers": kycTiers.map { $0.dictionary },
            "supportPhone": supportPhone,
            "supportEmail": supportEmail
        ]
    }
}

extension KYCTier {
    var dictionary: [String: Any] {
        return [
            "level": level,
            "dailyLimit": dailyLimit,
            "transactionLimit": transactionLimit,
            "requirements": requirements
        ]
    }
}
