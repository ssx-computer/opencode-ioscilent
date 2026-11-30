//
//  OpenCodeMobileApp.swift
//  OpenCodeMobile
//

import SwiftUI

@main
struct OpenCodeMobileApp: App {
    @StateObject private var app = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(app)
                .environmentObject(app.theme)
                .environmentObject(app.toast)
        }
    }
}
