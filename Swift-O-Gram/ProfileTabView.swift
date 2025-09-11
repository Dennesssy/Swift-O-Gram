//
//  ProfileTabView.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 9/10/25.
//

import SwiftUI

struct ProfileTabView: View {
    var body: some View {
        ProfileView()
    }
}

#Preview {
    NavigationView {
        ProfileTabView()
            .environmentObject(AppState.bootstrap())
    }
}