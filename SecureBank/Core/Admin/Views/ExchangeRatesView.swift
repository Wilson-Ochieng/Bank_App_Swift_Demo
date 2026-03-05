//
//  ExchangeRatesView.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//

import SwiftUI

struct ExchangeRatesView: View {
    @StateObject private var viewModel: AdminViewModel
    @State private var editedRates: [String: String] = [:]
    @State private var isEditing = false
    
    init(viewModel: AdminViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }
    
    var body: some View {
        List {
            ForEach(Array(viewModel.exchangeRates.keys.sorted()), id: \.self) { currency in
                HStack {
                    Text(currency)
                        .font(.headline)
                        .frame(width: 60, alignment: .leading)
                    
                    Text("1 KES =")
                        .font(.caption)
                        .foregroundColor(.gray)
                    
                    if isEditing {
                        TextField("Rate", text: Binding(
                            get: { editedRates[currency] ?? String(format: "%.4f", viewModel.exchangeRates[currency] ?? 0) },
                            set: { editedRates[currency] = $0 }
                        ))
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .keyboardType(.decimalPad)
                    } else {
                        Text(String(format: "%.4f", viewModel.exchangeRates[currency] ?? 0))
                            .font(.body)
                    }
                    
                    Spacer()
                    
                    Text(currency)
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                .padding(.vertical, 4)
            }
        }
        .navigationTitle("Exchange Rates")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(isEditing ? "Save" : "Edit") {
                    if isEditing {
                        saveRates()
                    }
                    isEditing.toggle()
                }
            }
        }
    }
    
    private func saveRates() {
        var updatedRates: [String: Double] = [:]
        
        for (currency, rateString) in editedRates {
            if let rate = Double(rateString) {
                updatedRates[currency] = rate
            }
        }
        
        Task {
            await viewModel.updateExchangeRates(updatedRates)
        }
    }
}
