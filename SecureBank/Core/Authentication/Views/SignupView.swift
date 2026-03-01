//
//  SignupView.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//


import SwiftUI

struct SignupView: View {
    @Environment(\.presentationMode) var presentationMode
    @StateObject private var viewModel = SignupViewModel()
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 25) {
                    // Header
                    VStack(spacing: 10) {
                        Image(systemName: "person.badge.plus.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.blue)
                        
                        Text("Create Account")
                            .font(.title2)
                            .fontWeight(.bold)
                    }
                    .padding(.top, 30)
                    
                    // Form
                    VStack(spacing: 20) {
                        CustomTextField(
                            placeholder: "Full Name",
                            text: $viewModel.fullName,
                            icon: "person.fill"
                        )
                        
                        CustomTextField(
                            placeholder: "Email",
                            text: $viewModel.email,
                            icon: "envelope.fill",
                            keyboardType: .emailAddress
                        )
                        
                        CustomTextField(
                            placeholder: "Password",
                            text: $viewModel.password,
                            icon: "lock.fill",
                            isSecure: true
                        )
                        
                        CustomTextField(
                            placeholder: "Confirm Password",
                            text: $viewModel.confirmPassword,
                            icon: "lock.shield.fill",
                            isSecure: true
                        )
                        
                        // Password requirements
                        VStack(alignment: .leading, spacing: 5) {
                            PasswordRequirement(text: "At least 8 characters", isValid: viewModel.password.count >= 8)
                            PasswordRequirement(text: "Contains a number", isValid: viewModel.password.contains(where: { $0.isNumber }))
                            PasswordRequirement(text: "Passwords match", isValid: !viewModel.password.isEmpty && viewModel.password == viewModel.confirmPassword)
                        }
                        .font(.caption)
                        .padding(.horizontal)
                        
                        // Sign Up Button
                        CustomButton(
                            title: "Create Account",
                            action: {
                                Task {
                                    await viewModel.signUp()
                                }
                            },
                            isLoading: viewModel.isLoading,
                            isDisabled: !viewModel.isFormValid
                        )
                    }
                    .padding(.horizontal, 30)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
            }
            .alert("Error", isPresented: $viewModel.showError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(viewModel.errorMessage)
            }
            .overlay {
                if viewModel.isLoading {
                    LoadingView()
                }
            }
        }
    }
}

struct PasswordRequirement: View {
    let text: String
    let isValid: Bool
    
    var body: some View {
        HStack {
            Image(systemName: isValid ? "checkmark.circle.fill" : "circle")
                .foregroundColor(isValid ? .green : .gray)
                .font(.system(size: 12))
            Text(text)
                .foregroundColor(isValid ? .green : .gray)
        }
    }
}
