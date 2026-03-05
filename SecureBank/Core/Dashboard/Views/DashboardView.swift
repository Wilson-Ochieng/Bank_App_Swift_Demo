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
            
            MpesaView()
                .tabItem {
                    Label("M-Pesa", systemImage: "simcard.2.fill")
                }
                .tag(2)
            
           
                .tag(3)
            
           
                .tag(4)
        }
        .accentColor(.blue)
    }
}
