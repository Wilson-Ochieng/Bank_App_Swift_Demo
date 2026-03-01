//
//  BalanceCard.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//

import SwiftUI

struct BalanceCard: View {
    let totalBalance: Double
    @Binding var showBalance: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Total Balance")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.8))
                    
                    HStack {
                        Text(showBalance ? formatCurrency(totalBalance) : "••••••")
                            .font(.system(size: 34, weight: .bold))
                            .foregroundColor(.white)
                        
                        Button(action: { showBalance.toggle() }) {
                            Image(systemName: showBalance ? "eye.fill" : "eye.slash.fill")
                                .foregroundColor(.white)
                                .font(.caption)
                        }
                    }
                }
                Spacer()
                
                // Add Money Button
                Button(action: {}) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                        .foregroundColor(.white)
                }
            }
            
            // Account Numbers Preview
            HStack {
                Label("Checking •••• 1234", systemImage: "creditcard")
                Spacer()
                Label("Savings •••• 5678", systemImage: "banknote")
            }
            .font(.caption)
            .foregroundColor(.white.opacity(0.8))
        }
        .padding()
        .background(
            LinearGradient(
                gradient: Gradient(colors: [Color.blue, Color.blue.opacity(0.7), Color.purple.opacity(0.8)]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .cornerRadius(20)
        .padding(.horizontal)
        .shadow(color: Color.blue.opacity(0.3), radius: 10, x: 0, y: 5)
    }
    
    private func formatCurrency(_ amount: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        return formatter.string(from: NSNumber(value: amount)) ?? "$0.00"
    }
}
