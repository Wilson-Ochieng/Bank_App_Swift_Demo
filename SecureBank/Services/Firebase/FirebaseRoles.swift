//
//  FirebaseRoles.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//

import Foundation

enum UserRole: String, Codable {
    case user = "user"
    case admin = "admin"
    case superAdmin = "super_admin"
    case agent = "agent" // For M-Pesa agents
    
    var permissions: [Permission] {
        switch self {
        case .superAdmin:
            return Permission.allCases
        case .admin:
            return [.viewAllUsers, .approveTransactions, .manageAccounts, .viewReports]
        case .agent:
            return [.processMpesa, .viewBasicInfo]
        case .user:
            return [.viewOwnAccount, .transfer, .payBills]
        }
    }
    
    var dashboardName: String {
        switch self {
        case .user: return "Customer Dashboard"
        case .admin: return "Admin Dashboard"
        case .superAdmin: return "Super Admin Dashboard"
        case .agent: return "Agent Dashboard"
        }
    }
}

enum Permission: String, CaseIterable {
    case viewOwnAccount
    case transfer
    case payBills
    case viewAllUsers
    case approveTransactions
    case manageAccounts
    case viewReports
    case processMpesa
    case viewBasicInfo
    case manageRoles
    case systemConfig
}

struct UserProfile: Codable {
    let uid: String
    let fullName: String
    let email: String
    let phoneNumber: String
    let kycStatus: KYCStatus
    let dailyLimit: Double
    let transactionLimit: Double
    let createdAt: Date
    
    enum KYCStatus: String, Codable {
        case pending = "pending"
        case verified = "verified"
        case rejected = "rejected"
        case tier1 = "tier1" // Basic KYC
        case tier2 = "tier2" // Enhanced KYC
        case tier3 = "tier3" // Full KYC
    }
}
