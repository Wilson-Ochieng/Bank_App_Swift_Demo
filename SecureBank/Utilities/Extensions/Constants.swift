//
//  Constants.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//

import Foundation

struct Constants {
    static let appName = "SecureBank"
    
    struct UserDefaults {
        static let hasLaunchedBefore = "hasLaunchedBefore"
        static let biometricEnabled = "biometricEnabled"
    }
    
    struct Firestore {
        static let users = "users"
        static let accounts = "accounts"
        static let transactions = "transactions"
    }
}
