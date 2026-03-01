//
//  DashboardView.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//

import SwiftUI
struct DashboardView: View {
    @State private var selectedTab = 0
    @EnvironmentObject var authService: AuthenticationService
    
    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView()
                .tabItem {
                    Label("Home", systemImage: "house.fill")
                }
                .tag(0)
            
            AccountsView()
                .tabItem {
                    Label("Accounts", systemImage: "creditcard.fill")
                }
                .tag(1)
            
            MpesaView()  // New M-Pesa tab
                .tabItem {
                    Label("M-Pesa", systemImage: "simcard.2.fill")
                }
                .tag(2)
            
            TransfersView()
                .tabItem {
                    Label("Transfer", systemImage: "arrow.left.arrow.right")
                }
                .tag(3)
            
            ProfileView()
                .tabItem {
                    Label("Profile", systemImage: "person.fill")
                }
                .tag(4)
        }
        .accentColor(.blue)
    }
}
