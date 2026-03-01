//
//  BiometricAuthService.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//

import LocalAuthentication
import SwiftUI

class BiometricAuthService: ObservableObject {
    @Published var isAvailable = false
    @Published var biometricType = LABiometryType.none
    
    init() {
        checkAvailability()
    }
    
    func checkAvailability() {
        let context = LAContext()
        var error: NSError?
        
        isAvailable = context.canEvaluatePolicy(
            .deviceOwnerAuthenticationWithBiometrics,
            error: &error
        )
        
        if isAvailable {
            biometricType = context.biometryType
        }
    }
    
    func authenticate(reason: String = "Authenticate to access your account") async throws -> Bool {
        let context = LAContext()
        
        return try await context.evaluatePolicy(
            .deviceOwnerAuthenticationWithBiometrics,
            localizedReason: reason
        )
    }
    
    var biometricIcon: String {
        switch biometricType {
        case .faceID:
            return "faceid"
        case .touchID:
            return "touchid"
        default:
            return "lock.shield"
        }
    }
    
    var biometricName: String {
        switch biometricType {
        case .faceID:
            return "Face ID"
        case .touchID:
            return "Touch ID"
        default:
            return "Biometrics"
        }
    }
}
