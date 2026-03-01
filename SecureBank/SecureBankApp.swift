//
//  SecureBankApp.swift
//  SecureBank
//
//  Created by Wilson Ochieng on 01/03/2026.
//

import SwiftUI

@main
struct SecureBankApp: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
