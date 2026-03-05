//
//  KenyanCurrencyFormatter.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//

import Foundation

struct KenyanCurrencyFormatter {
    static func formatKES(_ amount: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "KES"
        formatter.currencySymbol = "KSh "
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 2
        formatter.groupingSeparator = ","
        formatter.groupingSize = 3
        
        return formatter.string(from: NSNumber(value: amount)) ?? "KSh 0.00"
    }
    
    static func formatKESCompact(_ amount: Double) -> String {
        if amount >= 1_000_000 {
            let millions = amount / 1_000_000
            return String(format: "KSh %.1fM", millions)
        } else if amount >= 1_000 {
            let thousands = amount / 1_000
            return String(format: "KSh %.1fK", thousands)
        } else {
            return formatKES(amount)
        }
    }
    
    static func parsePhoneNumber(_ number: String) -> String {
        // Convert 07XX... to 2547XX...
        var cleaned = number.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if cleaned.hasPrefix("0") {
            cleaned = "254" + cleaned.dropFirst()
        } else if cleaned.hasPrefix("+254") {
            cleaned = String(cleaned.dropFirst())
        } else if !cleaned.hasPrefix("254") && cleaned.count == 9 {
            cleaned = "254" + cleaned
        }
        
        return cleaned
    }
    
    static func validatePhoneNumber(_ number: String) -> Bool {
        let cleaned = number.replacingOccurrences(of: " ", with: "")
        let pattern = "^(254|0)?[71]\\d{8}$"
        let predicate = NSPredicate(format: "SELF MATCHES %@", pattern)
        return predicate.evaluate(with: cleaned)
    }
}
