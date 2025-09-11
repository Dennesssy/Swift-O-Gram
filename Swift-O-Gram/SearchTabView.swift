//
//  SearchTabView.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 9/10/25.
//

import SwiftUI

struct SearchTabView: View {
    @EnvironmentObject var app: AppState
    @State private var searchText = ""
    
    var body: some View {
        SearchView()
    }
}

#Preview {
    NavigationView {
        SearchTabView()
            .environmentObject(AppState.bootstrap())
    }
}