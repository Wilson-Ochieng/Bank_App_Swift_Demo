//
//  ContentView.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//
import SwiftUI

struct ContentView: View {
    @EnvironmentObject var authService: AuthenticationService
    
    var body: some View {
        Group {
            if authService.isAuthenticated {
                DashboardView()
            } else {
                LoginView()
            }
        }
    }
}
