//
//  QuickActionsView.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//

import SwiftUI

struct QuickActionsView: View {
    let actions: [(icon: String, title: String, color: Color)] = [
        ("arrow.left.arrow.right", "Transfer", .blue),
        ("qrcode.viewfinder", "Scan", .green),
        ("doc.text.fill", "Statements", .orange),
        ("phone.fill", "Support", .purple)
    ]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            Text("Quick Actions")
                .font(.headline)
                .padding(.horizontal)
            
            HStack(spacing: 15) {
                ForEach(actions, id: \.title) { action in
                    Button(action: {}) {
                        VStack(spacing: 8) {
                            Image(systemName: action.icon)
                                .font(.title2)
                                .foregroundColor(.white)
                                .frame(width: 50, height: 50)
                                .background(action.color)
                                .cornerRadius(25)
                            
                            Text(action.title)
                                .font(.caption)
                                .foregroundColor(.primary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .padding(.horizontal)
        }
    }
}
