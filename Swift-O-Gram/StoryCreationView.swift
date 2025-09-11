//
//  StoryCreationView.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 9/10/25.
//

import SwiftUI
import PhotosUI

struct StoryCreationView: View {
    @EnvironmentObject var app: AppState
    @Binding var isPresented: Bool
    @State private var selectedImage: PhotosPickerItem?
    @State private var imageData: Data?
    @State private var caption: String = ""
    
    var body: some View {
        NavigationView {
            VStack {
                if let data = imageData, let image = NSImage(data: data) {
                    Image(nsImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(maxWidth: .infinity)
                        .cornerRadius(10)
                } else {
                    GradientPlaceholder(seed: Int.random(in: 0...1000))
                        .frame(maxWidth: .infinity)
                        .aspectRatio(9/16, contentMode: .fit)
                        .cornerRadius(10)
                        .overlay(
                            Text("Select an image for your story")
                                .foregroundColor(.white)
                                .font(.headline)
                        )
                }
                
                PhotosPicker(selection: $selectedImage, matching: .images) {
                    Text("Choose Image")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(8)
                }
                .padding()
                
                TextField("Add a caption (optional)", text: $caption)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .padding(.horizontal)
                
                Button(action: shareStory) {
                    Text("Share Story")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(8)
                }
                .padding()
                .disabled(imageData == nil)
                
                Spacer()
            }
            .navigationTitle("Create Story")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        isPresented = false
                    }
                }
            }
        }
        .onChange(of: selectedImage) { _, newItem in
            guard let newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self) {
                    await MainActor.run {
                        imageData = data
                    }
                }
            }
        }
    }
    
    private func shareStory() {
        let story = Story(
            author: app.me,
            caption: caption.isEmpty ? nil : caption,
            imageData: imageData
        )
        app.stories.append(story)
        isPresented = false
    }
}

#Preview {
    StoryCreationView(isPresented: .constant(true))
        .environmentObject(AppState.bootstrap())
}