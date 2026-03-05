//
//  MpesaSettingsView.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//

import SwiftUI

struct MpesaSettingsView: View {
    @ObservedObject var viewModel: AdminViewModel
    @State private var showingEditSheet = false
    @State private var isTestingConnection = false
    @State private var testResultMessage = ""
    @State private var showTestResult = false
    
    var body: some View {
        Form {
            if let settings = viewModel.mpesaSettings {
                Section("Status") {
                    HStack {
                        Text("Service Status")
                        Spacer()
                        Text(settings.isActive ? "Active" : "Inactive")
                            .foregroundColor(settings.isActive ? .green : .red)
                    }
                    
                    Toggle("Enable M-Pesa", isOn: Binding(
                        get: { settings.isActive },
                        set: { newValue in
                            var updated = settings
                            updated.isActive = newValue
                            Task {
                                await viewModel.updateMpesaSettings(updated)
                            }
                        }
                    ))
                }
                
                Section("API Credentials") {
                    SecureField("Consumer Key", text: .constant(settings.consumerKey))
                    SecureField("Consumer Secret", text: .constant(settings.consumerSecret))
                    SecureField("Passkey", text: .constant(settings.passkey))
                }
                
                Section("Business Details") {
                    HStack {
                        Text("Business Short Code")
                        Spacer()
                        Text(settings.businessShortCode)
                            .foregroundColor(.gray)
                    }
                    
                    HStack {
                        Text("Callback URL")
                        Spacer()
                        Text(settings.callbackURL)
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                }
                
                Section("Fees & Limits") {
                    HStack {
                        Text("Transaction Fee")
                        Spacer()
                        Text("KES \(settings.transactionFee, specifier: "%.2f")")
                    }
                    
                    HStack {
                        Text("Withdrawal Fee")
                        Spacer()
                        Text("KES \(settings.withdrawalFee, specifier: "%.2f")")
                    }
                    
                    HStack {
                        Text("Daily Limit")
                        Spacer()
                        Text("KES \(settings.dailyLimit, specifier: "%.2f")")
                    }
                    
                    HStack {
                        Text("Min Amount")
                        Spacer()
                        Text("KES \(settings.minAmount, specifier: "%.2f")")
                    }
                    
                    HStack {
                        Text("Max Amount")
                        Spacer()
                        Text("KES \(settings.maxAmount, specifier: "%.2f")")
                    }
                }
                
                Section {
                    Button("Edit Settings") {
                        showingEditSheet = true
                    }
                    
                    Button(action: testConnection) {
                        if isTestingConnection {
                            HStack {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .blue))
                                Text("Testing...")
                            }
                        } else {
                            Text("Test Connection")
                        }
                    }
                    .disabled(isTestingConnection)
                    
                    NavigationLink("View Transaction Logs") {
                        TransactionLogsView(viewModel: viewModel)
                    }
                }
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity, alignment: .center)
            }
        }
        .navigationTitle("M-Pesa Settings")
        .sheet(isPresented: $showingEditSheet) {
            EditMpesaSettingsView(viewModel: viewModel)
        }
        .alert("Connection Test", isPresented: $showTestResult) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(testResultMessage)
        }
    }
    
    private func testConnection() {
        isTestingConnection = true
        
        Task {
            do {
                let token = try await MpesaService.shared.getAccessToken()
                
                await MainActor.run {
                    testResultMessage = "✅ Connection successful!\n\nToken obtained: \(token.prefix(20))..."
                    showTestResult = true
                    isTestingConnection = false
                }
            } catch {
                await MainActor.run {
                    testResultMessage = "❌ Connection failed!\n\nError: \(error.localizedDescription)"
                    showTestResult = true
                    isTestingConnection = false
                }
            }
        }
    }
}

struct EditMpesaSettingsView: View {
    @ObservedObject var viewModel: AdminViewModel
    @Environment(\.presentationMode) var presentationMode
    
    @State private var businessShortCode: String
    @State private var consumerKey: String
    @State private var consumerSecret: String
    @State private var passkey: String
    @State private var callbackURL: String
    @State private var transactionFee: String
    @State private var withdrawalFee: String
    @State private var dailyLimit: String
    @State private var minAmount: String
    @State private var maxAmount: String
    @State private var showingValidationAlert = false
    @State private var validationMessage = ""
    
    init(viewModel: AdminViewModel) {
        self.viewModel = viewModel
        let settings = viewModel.mpesaSettings ?? MpesaSettings(
            businessShortCode: "",
            consumerKey: "",
            consumerSecret: "",
            passkey: "",
            callbackURL: "",
            transactionFee: 35.0,
            withdrawalFee: 45.0,
            dailyLimit: 300000.0,
            minAmount: 10.0,
            maxAmount: 150000.0,
            isActive: true
        )
        
        _businessShortCode = State(initialValue: settings.businessShortCode)
        _consumerKey = State(initialValue: settings.consumerKey)
        _consumerSecret = State(initialValue: settings.consumerSecret)
        _passkey = State(initialValue: settings.passkey)
        _callbackURL = State(initialValue: settings.callbackURL)
        _transactionFee = State(initialValue: String(settings.transactionFee))
        _withdrawalFee = State(initialValue: String(settings.withdrawalFee))
        _dailyLimit = State(initialValue: String(settings.dailyLimit))
        _minAmount = State(initialValue: String(settings.minAmount))
        _maxAmount = State(initialValue: String(settings.maxAmount))
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section(
                    header: Text("API Credentials"),
                    footer: Text("Get these from Safaricom Developer Portal")
                ) {
                    TextField("Consumer Key", text: $consumerKey)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                    
                    TextField("Consumer Secret", text: $consumerSecret)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                    
                    TextField("Passkey", text: $passkey)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                }
                
                Section(
                    header: Text("Business Details"),
                    footer: Text("Callback URL must be HTTPS and publicly accessible")
                ) {
                    TextField("Business Short Code", text: $businessShortCode)
                        .keyboardType(.numberPad)
                    
                    TextField("Callback URL", text: $callbackURL)
                        .autocapitalization(.none)
                        .keyboardType(.URL)
                        .disableAutocorrection(true)
                }
                
                Section(header: Text("Fees & Limits")) {
                    HStack {
                        Text("Transaction Fee")
                        Spacer()
                        TextField("Amount", text: $transactionFee)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 100)
                        Text("KES")
                            .foregroundColor(.gray)
                    }
                    
                    HStack {
                        Text("Withdrawal Fee")
                        Spacer()
                        TextField("Amount", text: $withdrawalFee)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 100)
                        Text("KES")
                            .foregroundColor(.gray)
                    }
                    
                    HStack {
                        Text("Daily Limit")
                        Spacer()
                        TextField("Amount", text: $dailyLimit)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 100)
                        Text("KES")
                            .foregroundColor(.gray)
                    }
                    
                    HStack {
                        Text("Min Amount")
                        Spacer()
                        TextField("Amount", text: $minAmount)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 100)
                        Text("KES")
                            .foregroundColor(.gray)
                    }
                    
                    HStack {
                        Text("Max Amount")
                        Spacer()
                        TextField("Amount", text: $maxAmount)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 100)
                        Text("KES")
                            .foregroundColor(.gray)
                    }
                }
                
                Section {
                    Button("Reset to Defaults") {
                        resetToDefaults()
                    }
                    .foregroundColor(.orange)
                }
            }
            .navigationTitle("Edit M-Pesa Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        validateAndSave()
                    }
                    .disabled(!isValid)
                }
            }
            .alert("Validation Error", isPresented: $showingValidationAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(validationMessage)
            }
        }
    }
    
    private var isValid: Bool {
        !businessShortCode.isEmpty &&
        !consumerKey.isEmpty &&
        !consumerSecret.isEmpty &&
        !passkey.isEmpty &&
        !callbackURL.isEmpty &&
        Double(transactionFee) ?? 0 >= 0 &&
        Double(withdrawalFee) ?? 0 >= 0 &&
        Double(dailyLimit) ?? 0 > 0 &&
        Double(minAmount) ?? 0 > 0 &&
        Double(maxAmount) ?? 0 > 0
    }
    
    private func validateAndSave() {
        guard let daily = Double(dailyLimit),
              let min = Double(minAmount),
              let max = Double(maxAmount) else {
            validationMessage = "Please enter valid numbers for all amount fields"
            showingValidationAlert = true
            return
        }
        
        guard min < max else {
            validationMessage = "Minimum amount must be less than maximum amount"
            showingValidationAlert = true
            return
        }
        
        guard max <= daily else {
            validationMessage = "Maximum transaction amount cannot exceed daily limit"
            showingValidationAlert = true
            return
        }
        
        guard callbackURL.hasPrefix("https://") else {
            validationMessage = "Callback URL must use HTTPS"
            showingValidationAlert = true
            return
        }
        
        saveSettings()
    }
    
    private func saveSettings() {
        let updatedSettings = MpesaSettings(
            businessShortCode: businessShortCode,
            consumerKey: consumerKey,
            consumerSecret: consumerSecret,
            passkey: passkey,
            callbackURL: callbackURL,
            transactionFee: Double(transactionFee) ?? 35.0,
            withdrawalFee: Double(withdrawalFee) ?? 45.0,
            dailyLimit: Double(dailyLimit) ?? 300000.0,
            minAmount: Double(minAmount) ?? 10.0,
            maxAmount: Double(maxAmount) ?? 150000.0,
            isActive: true
        )
        
        Task {
            await viewModel.updateMpesaSettings(updatedSettings)
            presentationMode.wrappedValue.dismiss()
        }
    }
    
    private func resetToDefaults() {
        businessShortCode = "174379"
        consumerKey = ""
        consumerSecret = ""
        passkey = "bfb279f9aa9bdbcf158e97dd71a467cd2e0c893059b10f78e6b72ada1ed2c919"
        callbackURL = "https://yourdomain.com/mpesa/callback"
        transactionFee = "35.0"
        withdrawalFee = "45.0"
        dailyLimit = "300000"
        minAmount = "10"
        maxAmount = "150000"
    }
}
