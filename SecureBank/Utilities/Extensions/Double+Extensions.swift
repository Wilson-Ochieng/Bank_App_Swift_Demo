//
//  Double+Extensions.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//
import Foundation

extension Double {
    func toCurrency(currencyCode: String = "USD") -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currencyCode
        return formatter.string(from: NSNumber(value: self)) ?? "$0.00"
    }
}
