//
//  LoungeApp.swift
//  Lounge
//
//  Created by danny McHugh on 12/11/26.
//

import SwiftUI
import UIKit

@main
struct LoungeApp: App {
    @UIApplicationDelegateAdaptor(LoungeAppDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
