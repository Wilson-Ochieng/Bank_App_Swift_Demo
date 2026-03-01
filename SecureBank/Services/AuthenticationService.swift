//
//  AuthenticationService.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//

import Foundation
import FirebaseAuth
import Combine

class AuthenticationService: ObservableObject {
    @Published var user: User?
    @Published var isAuthenticated = false
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private var handle: AuthStateDidChangeListenerHandle?
    
    init() {
        listenToAuthChanges()
    }
    
    private func listenToAuthChanges() {
        handle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            self?.user = user
            self?.isAuthenticated = user != nil
        }
    }
    
    func signIn(email: String, password: String) async throws {
        await MainActor.run { isLoading = true }
        defer { Task { await MainActor.run { self.isLoading = false } } }
        
        do {
            _ = try await Auth.auth().signIn(withEmail: email, password: password)
        } catch {
            await MainActor.run { self.errorMessage = error.localizedDescription }
            throw error
        }
    }
    
    func signUp(email: String, password: String, fullName: String) async throws {
        await MainActor.run { isLoading = true }
        defer { Task { await MainActor.run { self.isLoading = false } } }
        
        do {
            let result = try await Auth.auth().createUser(withEmail: email, password: password)
            
            // Update display name
            let changeRequest = result.user.createProfileChangeRequest()
            changeRequest.displayName = fullName
            try await changeRequest.commitChanges()
        } catch {
            await MainActor.run { self.errorMessage = error.localizedDescription }
            throw error
        }
    }
    
    func signOut() {
        do {
            try Auth.auth().signOut()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    deinit {
        if let handle = handle {
            Auth.auth().removeStateDidChangeListener(handle)
        }
    }
}
