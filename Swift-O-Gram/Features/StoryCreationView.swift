//
//  StoryCreationView.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 9/10/25.
//

import SwiftUI
import AVFoundation

struct StoryCreationView: View {
    @EnvironmentObject var app: AppState
    @EnvironmentObject var notifications: AppNotifications
    @Binding var isPresented: Bool
    
    @State private var capturedImage: Data?
    @State private var caption: String = ""
    @State private var isUsingCamera = false
    @State private var cameraAuthorizationStatus: AVAuthorizationStatus = .notDetermined
    
    var body: some View {
        NavigationView {
            VStack {
                if let imageData = capturedImage, 
                   let image = PlatformImage(data: imageData) {
                    #if os(macOS)
                    Image(nsImage: image)
                        .resizable()
                        .scaledToFit()
                    #else
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                    #endif
                } else {
                    // Camera preview or placeholder
                    ZStack {
                        Rectangle()
                            .fill(Color.black)
                        
                        VStack {
                            Image(systemName: "camera.fill")
                                .font(.system(size: 48))
                                .foregroundColor(.white)
                            
                            Text("Capture a photo for your story")
                                .foregroundColor(.white)
                                .padding(.top)
                        }
                    }
                }
                
                HStack {
                    Button(action: {
                        checkCameraAuthorization()
                    }) {
                        Label("Take Photo", systemImage: "camera")
                    }
                    .disabled(cameraAuthorizationStatus == .denied || cameraAuthorizationStatus == .restricted)
                    
                    Button(action: {
                        // TODO: Implement image picker
                    }) {
                        Label("Choose from Library", systemImage: "photo")
                    }
                    
                    Spacer()
                }
                .padding()
                
                TextField("Add a caption", text: $caption)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .padding(.horizontal)
                
                HStack {
                    Button("Cancel") {
                        isPresented = false
                    }
                    
                    Spacer()
                    
                    Button("Share to Story") {
                        shareToStory()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(capturedImage == nil)
                }
                .padding()
            }
            .navigationTitle("Create Story")

        }
    }
    
    private func checkCameraAuthorization() {
        #if os(macOS)
        // On macOS, we need to check camera permissions
        AVCaptureDevice.requestAccess(for: .video) { granted in
            DispatchQueue.main.async {
                if granted {
                    cameraAuthorizationStatus = .authorized
                    isUsingCamera = true
                    // TODO: Implement camera capture
                } else {
                    cameraAuthorizationStatus = .denied
                    notifications.error("Camera access denied. Please enable camera access in System Preferences.")
                }
            }
        }
        #else
        // On iOS, check authorization status
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        cameraAuthorizationStatus = status
        
        switch status {
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    if granted {
                        cameraAuthorizationStatus = .authorized
                        isUsingCamera = true
                        // TODO: Implement camera capture
                    } else {
                        cameraAuthorizationStatus = .denied
                        notifications.error("Camera access denied.")
                    }
                }
            }
        case .authorized:
            isUsingCamera = true
            // TODO: Implement camera capture
        case .denied, .restricted:
            notifications.error("Camera access denied. Please enable camera access in Settings.")
        @unknown default:
            notifications.error("Unknown camera authorization status.")
        }
        #endif
    }
    
    private func shareToStory() {
        guard let imageData = capturedImage else { return }
        
        let story = Story(
            author: app.me,
            caption: caption.isEmpty ? nil : caption,
            imageData: imageData,
            placeholderSeed: Int.random(in: 0...10000),
            isHighlight: false,
            duration: 15.0
        )
        
        app.stories.append(story)
        notifications.success("Story shared successfully!")
        isPresented = false
    }
}

#if DEBUG
struct StoryCreationView_Previews: PreviewProvider {
    static var previews: some View {
        StoryCreationView(isPresented: .constant(true))
            .environmentObject(AppState.bootstrap())
            .environmentObject(AppNotifications())
    }
}
#endif