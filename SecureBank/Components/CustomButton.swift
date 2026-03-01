//
//  CustomButton.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//

import SwiftUI

struct CustomButton: View {
    let title: String
    let action: () -> Void
    var isLoading: Bool = false
    var isDisabled: Bool = false
    var color: Color = .blue
    
    var body: some View {
        Button(action: action) {
            HStack {
                if isLoading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .padding(.trailing, 5)
                }
                Text(title)
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(isDisabled ? color.opacity(0.5) : color)
            .foregroundColor(.white)
            .cornerRadius(12)
        }
        .disabled(isLoading || isDisabled)
    }
}
