//
//  ReelsTabView.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 9/10/25.
//

import SwiftUI

struct ReelsTabView: View {
    var body: some View {
        VStack {
            Text("Reels")
                .font(.largeTitle)
                .foregroundColor(.secondary)
            
            Text("Reels content will be displayed here")
                .foregroundColor(.secondary)
            
            Spacer()
        }
        .navigationTitle("Reels")
    }
}

#Preview {
    NavigationView {
        ReelsTabView()
    }
}