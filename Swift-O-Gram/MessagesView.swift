//
//  MessagesView.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 8/22/25.
//

import SwiftUI

struct MessagesView: View {
    @EnvironmentObject var app: AppState
    
    var body: some View {
        DirectMessagesView()
    }
}

#Preview {
    MessagesView()
        .environmentObject(AppState.bootstrap())
}
