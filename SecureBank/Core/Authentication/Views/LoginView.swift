//
//  LoginView.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//

import SwiftUI

struct LoginView: View {
    @StateObject private var viewModel = LoginViewModel()
    @EnvironmentObject var authService: AuthenticationService
    @State private var showingSignUp = false
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 30) {
                    // Header
                    VStack(spacing: 15) {
                        Image(systemName: "lock.shield.fill")
                            .font(.system(size: 80))
                            .foregroundColor(.blue)
                            .padding(.top, 50)
                        
                        Text("SecureBank")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        
                        Text("Your trusted banking partner")
                            .font(.subheadline)
                            .foregroundColor(.gray)
                    }
                    
                    // Login Form
                    VStack(spacing: 20) {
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
                        
                        // Forgot Password
                        HStack {
                            Spacer()
                            Button("Forgot Password?") {
                                // Handle forgot password
                            }
                            .font(.caption)
                            .foregroundColor(.blue)
                        }
                        
                        // Login Button
                        CustomButton(
                            title: "Login",
                            action: {
                                Task {
                                    await viewModel.login()
                                }
                            },
                            isLoading: viewModel.isLoading,
                            isDisabled: viewModel.email.isEmpty || viewModel.password.isEmpty
                        )
                        
                        // Biometric Login
                        if viewModel.biometricService.isAvailable {
                            Button(action: {
                                Task {
                                    await viewModel.loginWithBiometrics()
                                }
                            }) {
                                HStack {
                                    Image(systemName: viewModel.biometricService.biometricIcon)
                                    Text("Login with \(viewModel.biometricService.biometricName)")
                                }
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.blue.opacity(0.1))
                                .foregroundColor(.blue)
                                .cornerRadius(12)
                            }
                        }
                        
                        // Sign Up Link
                        HStack {
                            Text("Don't have an account?")
                                .foregroundColor(.gray)
                            
                            Button("Sign Up") {
                                showingSignUp = true
                            }
                            .foregroundColor(.blue)
                            .fontWeight(.semibold)
                        }
                        .padding(.top)
                    }
                    .padding(.horizontal, 30)
                }
            }
            .navigationBarHidden(true)
            .alert("Error", isPresented: $viewModel.showError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(viewModel.errorMessage)
            }
            .sheet(isPresented: $showingSignUp) {
                SignupView()
            }
            .overlay {
                if viewModel.isLoading {
                    LoadingView()
                }
            }
        }
    }
}
