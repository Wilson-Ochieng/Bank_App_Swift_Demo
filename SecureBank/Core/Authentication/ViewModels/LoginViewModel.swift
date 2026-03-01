//
//  LoginViewModel.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//


import SwiftUI
import Combine
import LocalAuthentication

@MainActor
class LoginViewModel: ObservableObject {
    // MARK: - Published Properties
    @Published var email = ""
    @Published var password = ""
    @Published var isLoading = false
    @Published var showError = false
    @Published var errorMessage = ""
    
    // MARK: - Services
    let biometricService = BiometricAuthService()
    private let authService = AuthenticationService()
    private let keychainService = KeychainService()
    
    // MARK: - Computed Properties
    var isFormValid: Bool {
        !email.isEmpty && !password.isEmpty && email.contains("@")
    }
    
    // MARK: - Login Methods
    func login() async {
        guard isFormValid else {
            errorMessage = "Please enter a valid email and password"
            showError = true
            return
        }
        
        isLoading = true
        showError = false
        
        do {
            try await authService.signIn(email: email, password: password)
            
            // Save credentials for biometric login if enabled
            if biometricService.isAvailable {
                saveCredentialsForBiometrics()
            }
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
        
        isLoading = false
    }
    
    func loginWithBiometrics() async {
        isLoading = true
        showError = false
        
        do {
            // Authenticate with biometrics first
            let authenticated = try await biometricService.authenticate(
                reason: "Authenticate to access your bank account"
            )
            
            if authenticated {
                // Retrieve saved credentials
                guard let credentials = retrieveSavedCredentials() else {
                    throw LoginError.noSavedCredentials
                }
                
                // Login with saved credentials
                try await authService.signIn(
                    email: credentials.email,
                    password: credentials.password
                )
            }
        } catch {
            errorMessage = handleBiometricError(error)
            showError = true
        }
        
        isLoading = false
    }
    
    // MARK: - Biometric Credentials Management
    private func saveCredentialsForBiometrics() {
        let credentials = BiometricCredentials(email: email, password: password)
        keychainService.saveCredentials(credentials)
    }
    
    private func retrieveSavedCredentials() -> BiometricCredentials? {
        return keychainService.getCredentials()
    }
    
    private func handleBiometricError(_ error: Error) -> String {
        switch error {
        case LAError.authenticationFailed:
            return "Biometric authentication failed. Please try again."
        case LAError.userCancel:
            return "Authentication cancelled."
        case LAError.userFallback:
            return "Please use your password to login."
        case LAError.biometryNotAvailable:
            return "Biometric authentication is not available on this device."
        case LAError.biometryNotEnrolled:
            return "No biometric data enrolled. Please set up Face ID/Touch ID first."
        case LoginError.noSavedCredentials:
            return "No saved credentials found. Please login manually first."
        default:
            return error.localizedDescription
        }
    }
    
    // MARK: - Validation
    func validateEmail() -> Bool {
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPredicate = NSPredicate(format: "SELF MATCHES %@", emailRegex)
        return emailPredicate.evaluate(with: email)
    }
}

// MARK: - Supporting Models
struct BiometricCredentials: Codable {
    let email: String
    let password: String
}

enum LoginError: LocalizedError {
    case noSavedCredentials
    case invalidCredentials
    
    var errorDescription: String? {
        switch self {
        case .noSavedCredentials:
            return "No saved credentials found. Please login manually first."
        case .invalidCredentials:
            return "Invalid credentials. Please login manually."
        }
    }
}

// MARK: - Keychain Service
class KeychainService {
    private let credentialsKey = "com.securebank.biometric.credentials"
    
    func saveCredentials(_ credentials: BiometricCredentials) {
        do {
            let data = try JSONEncoder().encode(credentials)
            UserDefaults.standard.set(data, forKey: credentialsKey)
        } catch {
            print("Failed to save credentials: \(error)")
        }
    }
    
    func getCredentials() -> BiometricCredentials? {
        guard let data = UserDefaults.standard.data(forKey: credentialsKey) else {
            return nil
        }
        
        do {
            return try JSONDecoder().decode(BiometricCredentials.self, from: data)
        } catch {
            print("Failed to retrieve credentials: \(error)")
            return nil
        }
    }
    
    func clearCredentials() {
        UserDefaults.standard.removeObject(forKey: credentialsKey)
    }
}
