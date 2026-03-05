//
//  UserManagementRow..swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//

import SwiftUI

struct UserManagementRow: View {
    let user: AdminUser
    @ObservedObject var viewModel: AdminViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                // Status Indicator
                Circle()
                    .fill(statusColor(user.kycStatus))
                    .frame(width: 10, height: 10)
                
                VStack(alignment: .leading) {
                    Text(user.fullName)
                        .font(.headline)
                    Text(user.email)
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                
                Spacer()
                
                // Role Badge
                Text(user.role.rawValue.uppercased())
                    .font(.caption2)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(roleColor(user.role))
                    .foregroundColor(.white)
                    .cornerRadius(8)
            }
            
            HStack {
                Label(user.phoneNumber, systemImage: "phone.fill")
                    .font(.caption)
                
                Spacer()
                
                Menu {
                    Button("View Details") {
                        viewModel.selectedUser = user
                    }
                    
                    Divider()
                    
                    Button("Verify KYC") {
                        Task {
                            await viewModel.updateKYCStatus(uid: user.uid, status: .verified)
                        }
                    }
                    
                    Button("Upgrade to Tier 2") {
                        Task {
                            await viewModel.updateKYCStatus(uid: user.uid, status: .tier2)
                        }
                    }
                    
                    Button("Upgrade to Tier 3") {
                        Task {
                            await viewModel.updateKYCStatus(uid: user.uid, status: .tier3)
                        }
                    }
                    
                    Divider()
                    
                    Menu("Change Role") {
                        Button("User") {
                            Task {
                                await viewModel.updateUserRole(uid: user.uid, role: .user)
                            }
                        }
                        
                        Button("Agent") {
                            Task {
                                await viewModel.updateUserRole(uid: user.uid, role: .agent)
                            }
                        }
                        
                        Button("Admin") {
                            Task {
                                await viewModel.updateUserRole(uid: user.uid, role: .admin)
                            }
                        }
                    }
                    
                    Divider()
                    
                    Button("Suspend User", role: .destructive) {
                        Task {
                            await viewModel.suspendUser(uid: user.uid)
                        }
                    }
                    
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .foregroundColor(.blue)
                }
            }
        }
        .padding(.vertical, 4)
    }
    
    private func statusColor(_ status: UserProfile.KYCStatus) -> Color {
        switch status {
        case .verified, .tier1, .tier2, .tier3:
            return .green
        case .pending:
            return .orange
        case .rejected:
            return .red
        }
    }
    
    private func roleColor(_ role: UserRole) -> Color {
        switch role {
        case .admin, .superAdmin:
            return .purple
        case .agent:
            return .blue
        case .user:
            return .gray
        }
    }
}
