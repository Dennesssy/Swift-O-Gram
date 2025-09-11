//
//  AIPreferencesPane.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 8/22/25.
//

import SwiftUI

struct AIPreferencesPane: View {
    @EnvironmentObject var app: AppState
    @State private var provider: AIProvider = .disabled
    @State private var openaiApiKey: String = (try? Keychain.get("openai_api_key")) ?? ""
    @State private var geminiApiKey: String = (try? Keychain.get("gemini_api_key")) ?? ""
    @State private var pingResult: String = ""
    @State private var imageModel: String = UserDefaults.standard.string(forKey: "ImageModel") ?? "gpt-image-1"
    @State private var autoplayVideos: Bool = UserDefaults.standard.bool(forKey: "autoplay_videos")
    @State private var ghOwner: String = UserDefaults.standard.string(forKey: "gh_owner") ?? ""
    @State private var ghRepo: String = UserDefaults.standard.string(forKey: "gh_repo") ?? ""
    @State private var ghToken: String = UserDefaults.standard.string(forKey: "gh_token") ?? ""
    @State private var ghInterval: Double = UserDefaults.standard.double(forKey: "gh_poll_interval") == 0 ? 60 : UserDefaults.standard.double(forKey: "gh_poll_interval")
    @EnvironmentObject var notifications: AppNotifications

    var body: some View {
        Form {
            Picker("Chat Provider", selection: $provider) {
                ForEach(AIProvider.allCases) { p in
                    Text(p.rawValue.capitalized).tag(p)
                }
            }
            .onChange(of: provider) { _, newValue in
                // Persist simple provider choice in UserDefaults
                UserDefaults.standard.set(newValue.rawValue, forKey: "AIProvider")
            }

            Section("OpenAI API") {
                SecureField("API Key", text: $openaiApiKey)
                    .textFieldStyle(.roundedBorder)

                HStack {
                    Button("Save Key") {
                        try? Keychain.set(openaiApiKey, forKey: "openai_api_key")
                        pingResult = "Saved"
                    }
                    Button("Test Ping") {
                        Task { @MainActor in
                            pingResult = "Testing…"
                            // Use stub chat to echo
                            let svc = StubAIChatService()
                            do {
                                let msgs = [AIMessage(role: .user, content: "ping")]
                                let out = try await svc.send(messages: msgs, apiKey: openaiApiKey)
                                pingResult = out.last?.content ?? "No reply"
                            } catch {
                                pingResult = error.localizedDescription
                            }
                        }
                    }
                    Spacer()
                    Text(pingResult).foregroundStyle(.secondary)
                }
            }
            
            Section("Google Gemini API") {
                SecureField("API Key", text: $geminiApiKey)
                    .textFieldStyle(.roundedBorder)
                
                HStack {
                    Button("Save Key") {
                        try? Keychain.set(geminiApiKey, forKey: "gemini_api_key")
                        pingResult = "Saved"
                    }
                    Button("Test Ping") {
                        Task { @MainActor in
                            pingResult = "Testing…"
                            do {
                                let svc = GeminiImageGenerationService()
                                let req = GenerationRequest(mode: .textToImage, prompt: "ping", width: 256, height: 256)
                                let _ = try await svc.generate(req, apiKey: geminiApiKey)
                                pingResult = "Connected successfully"
                            } catch {
                                pingResult = error.localizedDescription
                            }
                        }
                    }
                    Spacer()
                    Text(pingResult).foregroundStyle(.secondary)
                }
            }
            
            Divider()
            
            Section("Image Generation (GPT Image Model)") {
                Picker("Model", selection: $imageModel) {
                    Text("GPT Image").tag("gpt-image-1")
                    Text("DALL-E 3").tag("dall-e-3")
                    Text("Gemini 2.5").tag("gemini-2-5")
                }
                .pickerStyle(.segmented)
                
                Button("Save Image Model") {
                    UserDefaults.standard.set(imageModel, forKey: "ImageModel")
                }
            }

            Section("Playback") {
                Toggle("Autoplay videos", isOn: $autoplayVideos)
                    .onChange(of: autoplayVideos) { _, new in
                        UserDefaults.standard.set(new, forKey: "autoplay_videos")
                        app.autoplayVideos = new
                    }
            }

            Section("GitHub Monitor") {
                TextField("Owner", text: $ghOwner)
                TextField("Repository", text: $ghRepo)
                SecureField("Personal Access Token (optional)", text: $ghToken)
                HStack {
                    Text("Poll interval (s)")
                    Spacer()
                    TextField("Interval", value: $ghInterval, format: .number)
                        .frame(width: 80)
                }
                HStack {
                    Button("Save & Start") {
                        UserDefaults.standard.set(ghOwner, forKey: "gh_owner")
                        UserDefaults.standard.set(ghRepo, forKey: "gh_repo")
                        if !ghToken.isEmpty { UserDefaults.standard.set(ghToken, forKey: "gh_token") }
                        UserDefaults.standard.set(ghInterval, forKey: "gh_poll_interval")
                        GitHubMonitorService.shared.configure(owner: ghOwner, repo: ghRepo, token: ghToken.isEmpty ? nil : ghToken, interval: ghInterval)
                        GitHubMonitorService.shared.start(notifications: notifications)
                    }
                    Button("Stop") { GitHubMonitorService.shared.stop() }
                    Button("Test Now") {
                        Task { await GitHubMonitorService.shared.testNow(notifications: notifications) }
                    }
                }
            }
        }
        .padding()
        .onAppear {
            if let raw = UserDefaults.standard.string(forKey: "AIProvider"), let p = AIProvider(rawValue: raw) {
                provider = p
            }
            if let model = UserDefaults.standard.string(forKey: "ImageModel") {
                imageModel = model
            }
            autoplayVideos = UserDefaults.standard.bool(forKey: "autoplay_videos")
        }
    }
}

#Preview {
    AIPreferencesPane()
        .frame(width: 500)
}