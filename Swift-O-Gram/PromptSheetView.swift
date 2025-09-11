//
//  PromptSheetView.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 9/10/25.
//

import SwiftUI

struct PromptSheetView: View {
    @Binding var prompt: String
    @Binding var isPresented: Bool
    @EnvironmentObject var notifications: AppNotifications
    @EnvironmentObject var app: AppState

    @State private var sizeIndex: Int = 1
    private let sizes = [512, 768, 1024]

    var body: some View {
        VStack(spacing: 12) {
            Text("Generate Image with GPT Image Model").font(.headline)
            TextField("Describe the image…", text: $prompt)
                .textFieldStyle(.roundedBorder)
            Picker("Size", selection: $sizeIndex) {
                ForEach(0..<sizes.count, id: \.self) { idx in
                    Text("\(sizes[idx]) px").tag(idx)
                }
            }
            .pickerStyle(.segmented)

            HStack {
                Button("Cancel") { isPresented = false }
                Spacer()
                Button("Generate") {
                    isPresented = false
                    Task {
                        // Get the selected image model
                        let imageModel = UserDefaults.standard.string(forKey: "ImageModel") ?? "gpt-image-1"
                        let apiKey: String
                        
                        // Determine which API key to use based on selected model
                        if imageModel.contains("gemini") {
                            apiKey = (try? Keychain.get("gemini_api_key")) ?? ""
                        } else {
                            apiKey = (try? Keychain.get("openai_api_key")) ?? ""
                        }
                        
                        guard !apiKey.isEmpty else {
                            notifications.error("API key not configured. Please add your API key in Settings.")
                            return
                        }
                        
                        // Create image generation service based on selected model
                        let service: ImageGenerationService
                        if imageModel.contains("gemini") {
                            service = GeminiImageGenerationService()
                        } else {
                            service = OpenAIImageGenerationService()
                        }
                        
                        let sz = sizes[sizeIndex]
                        let req = GenerationRequest(mode: .textToImage, prompt: prompt, width: sz, height: sz)
                        do {
                            notifications.info("Generating image…")
                            let res = try await service.generate(req, apiKey: apiKey)
                            #if os(macOS)
                            if let tiff = res.image.tiffRepresentation {
                                app.createPost(imageData: tiff, caption: "Generated: \(prompt)")
                                notifications.success("Image generated and added to library")
                            }
                            #else
                            if let png = res.image.pngData() {
                                app.createPost(imageData: png, caption: "Generated: \(prompt)")
                                notifications.success("Image generated and added to library")
                            }
                            #endif
                        } catch {
                            notifications.error("Generation failed: \(error.localizedDescription)")
                        }
                    }
                }
            }
        }
        .padding()
        .frame(minWidth: 420)
    }
}

#Preview {
    PromptSheetView(prompt: .constant(""), isPresented: .constant(true))
        .environmentObject(AppState.bootstrap())
        .environmentObject(AppNotifications())
}
