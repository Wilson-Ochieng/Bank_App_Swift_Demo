//
//  AdminViewModel.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//

import Foundation
import SwiftUI
import Combine
import FirebaseAuth

@MainActor
class AdminViewModel: ObservableObject {
    // MARK: - Published Properties
    @Published var users: [AdminUser] = []
    @Published var totalUsers = 0
    @Published var todayVolume = "0.00"
    @Published var pendingApprovals = 0
    @Published var isLoading = false
    @Published var showError = false
    @Published var errorMessage = ""
    @Published var selectedUser: AdminUser?
    @Published var searchText = ""
    
    // System Settings
    @Published var exchangeRates: [String: Double] = [:]
    @Published var mpesaSettings: MpesaSettings?
    @Published var systemSettings: SystemSettings?
    
    // Transaction Logs
    @Published var recentTransactions: [AdminTransaction] = []
    @Published var filteredTransactions: [AdminTransaction] = []
    
    // Filters
    @Published var selectedDateFilter: DateFilter = .today
    @Published var selectedStatusFilter: TransactionStatus?
    @Published var selectedUserFilter: String?
    
    
    private let db = RealtimeDatabaseService.shared
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Computed Properties
    var filteredUsers: [AdminUser] {
        if searchText.isEmpty {
            return users
        } else {
            return users.filter { user in
                user.fullName.localizedCaseInsensitiveContains(searchText) ||
                user.email.localizedCaseInsensitiveContains(searchText) ||
                user.phoneNumber.localizedCaseInsensitiveContains(searchText)
            }
        }
    }
    
    var pendingUsers: [AdminUser] {
        users.filter { $0.kycStatus == .pending }
    }
    
    var verifiedUsers: [AdminUser] {
        users.filter { $0.kycStatus == .verified || $0.kycStatus == .tier3 }
    }
    
    var dailyTransactionVolume: Double {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        return recentTransactions
            .filter { calendar.isDate($0.timestamp, inSameDayAs: today) }
            .reduce(0) { $0 + $1.amount }
    }
    
    // MARK: - Initialization
    init() {
        setupSubscribers()
    }
    
    private func setupSubscribers() {
        // Update today's volume when transactions change
        $recentTransactions
            .receive(on: DispatchQueue.main)
            .sink { [weak self] transactions in
                let todayVolume = transactions
                    .filter { Calendar.current.isDateInToday($0.timestamp) }
                    .reduce(0) { $0 + $1.amount }
                self?.todayVolume = String(format: "%.2f", todayVolume)
            }
            .store(in: &cancellables)
        
        // Update filtered transactions when filters change
        Publishers.CombineLatest3($recentTransactions, $selectedDateFilter, $selectedStatusFilter)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] transactions, dateFilter, statusFilter in
                self?.applyFilters(transactions: transactions, dateFilter: dateFilter, statusFilter: statusFilter)
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Data Loading
    func loadData() async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            async let usersTask = loadUsers()
            async let transactionsTask = loadRecentTransactions()
            async let exchangeRatesTask = loadExchangeRates()
            async let mpesaSettingsTask = loadMpesaSettings()
            async let systemSettingsTask = loadSystemSettings()
            
            let (users, transactions, rates, mpesa, system) = try await (
                usersTask,
                transactionsTask,
                exchangeRatesTask,
                mpesaSettingsTask,
                systemSettingsTask
            )
            
            self.users = users
            self.recentTransactions = transactions
            self.exchangeRates = rates
            self.mpesaSettings = mpesa
            self.systemSettings = system
            
            // Update stats
            self.totalUsers = users.count
            self.pendingApprovals = users.filter { $0.kycStatus == .pending }.count
            
        } catch {
            self.errorMessage = error.localizedDescription
            self.showError = true
        }
    }
    
    private func loadUsers() async throws -> [AdminUser] {
        let allUsers = try await db.getAllUsers()
        var adminUsers: [AdminUser] = []
        
        for (uid, profile) in allUsers {
            let role = try await db.getUserRole(uid: uid)
            let accounts = try? await db.getUserAccounts(uid: uid)
            
            let user = AdminUser(
                uid: uid,
                fullName: profile["fullName"] as? String ?? "",
                email: profile["email"] as? String ?? "",
                phoneNumber: profile["phoneNumber"] as? String ?? "",
                kycStatus: UserProfile.KYCStatus(rawValue: profile["kycStatus"] as? String ?? "pending") ?? .pending,
                role: role,
                accounts: accounts ?? [],
                createdAt: Date(timeIntervalSince1970: (profile["createdAt"] as? Double ?? 0) / 1000),
                dailyLimit: profile["dailyLimit"] as? Double ?? 300000,
                transactionLimit: profile["transactionLimit"] as? Double ?? 150000,
                lastActive: Date(timeIntervalSince1970: (profile["lastActive"] as? Double ?? 0) / 1000)
            )
            adminUsers.append(user)
        }
        
        return adminUsers.sorted { $0.createdAt > $1.createdAt }
    }
    
    private func loadRecentTransactions() async throws -> [AdminTransaction] {
        // This would need a global transactions node in your DB
        // For now, we'll aggregate from all users
        var allTransactions: [AdminTransaction] = []
        
        for user in users.prefix(10) { // Limit to recent users for performance
            if let transactions = try? await db.getUserTransactions(uid: user.uid, limit: 20) {
                let adminTransactions = transactions.map { transaction in
                    AdminTransaction(
                        id: transaction.id,
                        userId: user.uid,
                        userName: user.fullName,
                        amount: transaction.amount,
                        type: transaction.type,
                        status: transaction.status,
                        reference: transaction.reference,
                        description: transaction.description,
                        timestamp: transaction.timestamp
                    )
                }
                allTransactions.append(contentsOf: adminTransactions)
            }
        }
        
        return allTransactions.sorted { $0.timestamp > $1.timestamp }
    }
    
    private func loadExchangeRates() async throws -> [String: Double] {
        // Load from Firebase or API
        return [
            "USD": 130.50,
            "EUR": 142.30,
            "GBP": 165.80,
            "UGX": 0.034,
            "TZS": 0.051
        ]
    }
    
    private func loadMpesaSettings() async throws -> MpesaSettings {
        // Load from Firebase
        return MpesaSettings(
            businessShortCode: MpesaConstants.businessShortCode,
            consumerKey: MpesaConstants.consumerKey,
            consumerSecret: "••••••••",
            passkey: "••••••••",
            callbackURL: MpesaConstants.callbackURL,
            transactionFee: 35.0,
            withdrawalFee: 45.0,
            dailyLimit: 300000.0,
            minAmount: 10.0,
            maxAmount: 150000.0,
            isActive: true
        )
    }
    
    private func loadSystemSettings() async throws -> SystemSettings {
        // Load from Firebase
        return SystemSettings(
            maintenanceMode: false,
            allowNewRegistrations: true,
            requireKYC: true,
            kycTiers: [
                KYCTier(level: 1, dailyLimit: 50000, transactionLimit: 25000, requirements: ["id", "selfie"]),
                KYCTier(level: 2, dailyLimit: 150000, transactionLimit: 75000, requirements: ["id", "selfie", "proof_of_address"]),
                KYCTier(level: 3, dailyLimit: 500000, transactionLimit: 250000, requirements: ["id", "selfie", "proof_of_address", "income_proof"])
            ],
            supportPhone: "+254712345678",
            supportEmail: "support@securebank.co.ke"
        )
    }
    
    // MARK: - User Management
    func updateUserRole(uid: String, role: UserRole) async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            try await db.assignRole(uid: uid, role: role)
            
            // Update local array
            if let index = users.firstIndex(where: { $0.uid == uid }) {
                var updatedUser = users[index]
                updatedUser.role = role
                users[index] = updatedUser
            }
            
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
    
    func updateKYCStatus(uid: String, status: UserProfile.KYCStatus) async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            // Update in Firebase
            let updates = ["kycStatus": status.rawValue]
            try await db.updateUserProfile(uid: uid, updates: updates)
            
            // Update local array
            if let index = users.firstIndex(where: { $0.uid == uid }) {
                var updatedUser = users[index]
                updatedUser.kycStatus = status
                users[index] = updatedUser
            }
            
            // Update pending approvals count
            pendingApprovals = users.filter { $0.kycStatus == .pending }.count
            
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
    
    func updateUserLimits(uid: String, dailyLimit: Double, transactionLimit: Double) async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            let updates: [String: Any] = [
                "dailyLimit": dailyLimit,
                "transactionLimit": transactionLimit
            ]
            try await db.updateUserProfile(uid: uid, updates: updates)
            
            // Update local array
            if let index = users.firstIndex(where: { $0.uid == uid }) {
                var updatedUser = users[index]
                updatedUser.dailyLimit = dailyLimit
                updatedUser.transactionLimit = transactionLimit
                users[index] = updatedUser
            }
            
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
    
    func suspendUser(uid: String) async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            let updates: [String: Any] = ["status": "suspended"]
            try await db.updateUserProfile(uid: uid, updates: updates)
            
            // Remove from active users list or mark as suspended
            if let index = users.firstIndex(where: { $0.uid == uid }) {
                users.remove(at: index)
            }
            
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
    
    // MARK: - Transaction Management
    func approveTransaction(transactionId: String, userId: String) async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            try await db.updateTransactionStatus(
                uid: userId,
                transactionId: transactionId,
                status: .completed
            )
            
            // Update local array
            if let index = recentTransactions.firstIndex(where: { $0.id == transactionId }) {
                var updatedTransaction = recentTransactions[index]
                updatedTransaction.status = .completed
                recentTransactions[index] = updatedTransaction
            }
            
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
    
    func rejectTransaction(transactionId: String, userId: String, reason: String) async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            try await db.updateTransactionStatus(
                uid: userId,
                transactionId: transactionId,
                status: .failed,
                reason: reason
            )
            
            // Update local array
            if let index = recentTransactions.firstIndex(where: { $0.id == transactionId }) {
                var updatedTransaction = recentTransactions[index]
                updatedTransaction.status = .failed
                recentTransactions[index] = updatedTransaction
            }
            
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
    
    // MARK: - System Settings
    func updateExchangeRates(_ rates: [String: Double]) async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            try await db.updateExchangeRates(rates: rates)
            exchangeRates = rates
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
    
    func updateMpesaSettings(_ settings: MpesaSettings) async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            try await db.updateMpesaSettings(settings: settings)
            mpesaSettings = settings
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
    
    func toggleMaintenanceMode() async {
        guard var settings = systemSettings else { return }
        
        isLoading = true
        defer { isLoading = false }
        
        do {
            settings.maintenanceMode.toggle()
            try await db.updateSystemSettings(settings: settings)
            systemSettings = settings
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
    
    // MARK: - Reports
    func generateReport(type: ReportType, dateRange: ClosedRange<Date>) async -> Report? {
        isLoading = true
        defer { isLoading = false }
        
        do {
            switch type {
            case .transactions:
                let filteredTransactions = recentTransactions.filter {
                    dateRange.contains($0.timestamp)
                }
                
                let totalVolume = filteredTransactions.reduce(0) { $0 + $1.amount }
                let completedCount = filteredTransactions.filter { $0.status == .completed }.count
                let failedCount = filteredTransactions.filter { $0.status == .failed }.count
                
                return Report(
                    type: .transactions,
                    dateRange: dateRange,
                    totalVolume: totalVolume,
                    transactionCount: filteredTransactions.count,
                    completedCount: completedCount,
                    failedCount: failedCount,
                    data: filteredTransactions
                )
                
            case .users:
                let newUsers = users.filter { dateRange.contains($0.createdAt) }
                let verifiedCount = newUsers.filter { $0.kycStatus == .verified }.count
                let pendingCount = newUsers.filter { $0.kycStatus == .pending }.count
                
                return Report(
                    type: .users,
                    dateRange: dateRange,
                    totalUsers: newUsers.count,
                    verifiedUsers: verifiedCount,
                    pendingUsers: pendingCount,
                    data: newUsers
                )
            }
        } catch {
            errorMessage = error.localizedDescription
            showError = true
            return nil
        }
    }
    
    // MARK: - Filters
    private func applyFilters(transactions: [AdminTransaction], dateFilter: DateFilter, statusFilter: TransactionStatus?) {
        var filtered = transactions
        
        // Apply date filter
        let calendar = Calendar.current
        let today = Date()
        
        switch dateFilter {
        case .today:
            filtered = filtered.filter { calendar.isDateInToday($0.timestamp) }
        case .yesterday:
            let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!
            filtered = filtered.filter { calendar.isDate($0.timestamp, inSameDayAs: yesterday) }
        case .thisWeek:
            let weekAgo = calendar.date(byAdding: .day, value: -7, to: today)!
            filtered = filtered.filter { $0.timestamp >= weekAgo }
        case .thisMonth:
            let monthAgo = calendar.date(byAdding: .month, value: -1, to: today)!
            filtered = filtered.filter { $0.timestamp >= monthAgo }
        case .custom:
            break // Handle custom range separately
        }
        
        // Apply status filter
        if let status = statusFilter {
            filtered = filtered.filter { $0.status == status }
        }
        
        filteredTransactions = filtered
    }
}

// MARK: - Supporting Models

struct AdminUser: Identifiable {
    let id = UUID()
    let uid: String
    var fullName: String
    var email: String
    var phoneNumber: String
    var kycStatus: UserProfile.KYCStatus
    var role: UserRole
    var accounts: [BankAccount]
    var createdAt: Date
    var dailyLimit: Double
    var transactionLimit: Double
    var lastActive: Date
}

struct AdminTransaction: Identifiable {
    let id: String
    let userId: String
    let userName: String
    let amount: Double
    let type: TransactionType
    var status: TransactionStatus
    let reference: String
    let description: String
    let timestamp: Date
}

struct MpesaSettings {
    var businessShortCode: String
    var consumerKey: String
    var consumerSecret: String
    var passkey: String
    var callbackURL: String
    var transactionFee: Double
    var withdrawalFee: Double
    var dailyLimit: Double
    var minAmount: Double
    var maxAmount: Double
    var isActive: Bool
}

struct SystemSettings {
    var maintenanceMode: Bool
    var allowNewRegistrations: Bool
    var requireKYC: Bool
    var kycTiers: [KYCTier]
    var supportPhone: String
    var supportEmail: String
}

struct KYCTier {
    let level: Int
    let dailyLimit: Double
    let transactionLimit: Double
    let requirements: [String]
}

struct Report {
    let type: ReportType
    let dateRange: ClosedRange<Date>
    var totalVolume: Double?
    var transactionCount: Int?
    var completedCount: Int?
    var failedCount: Int?
    var totalUsers: Int?
    var verifiedUsers: Int?
    var pendingUsers: Int?
    var data: Any
}

enum ReportType {
    case transactions
    case users
}

enum DateFilter: String, CaseIterable {
    case today = "Today"
    case yesterday = "Yesterday"
    case thisWeek = "This Week"
    case thisMonth = "This Month"
    case custom = "Custom Range"
}
