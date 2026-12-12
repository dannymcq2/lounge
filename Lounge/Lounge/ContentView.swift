//
//  ContentView.swift
//  Lounge
//
//  Created by danny McHugh on 12/11/26.
//

import SwiftUI
import LoungeCore

struct ContentView: View {
    var body: some View {
        VStack(spacing: 12) {
            Text(LoungeConfig.displayName)
                .font(.largeTitle.weight(.semibold))
            Text("Platform core ready — Milestone 1")
                .foregroundStyle(.secondary)
            Text("Default name example: \(DefaultDisplayNames.random(seed: 1))")
                .font(.footnote)
                .foregroundStyle(.tertiary)
        }
        .padding()
    }
}

#Preview {
    ContentView()
}
