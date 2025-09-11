//
//  CreateView.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 9/10/25.
//

import SwiftUI
import PhotosUI

struct CreateView: View {
    @EnvironmentObject var app: AppState
    @EnvironmentObject var notifications: AppNotifications
    @State private var caption: String = ""
    @State private var selection: PhotosPickerItem?
    @State private var pickedData: Data?
    @State private var exportPreset: ExportPreset = .square1080

    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                Group {
                    if let data = pickedData, let img = PlatformImage(data: data) {
                        #if os(macOS)
                        Image(nsImage: img).resizable().scaledToFit()
                        #else
                        Image(uiImage: img).resizable().scaledToFit()
                        #endif
                    } else {
                        GradientPlaceholder(seed: 42).aspectRatio(1, contentMode: .fit)
                            .overlay(Text("Pick a Photo").font(.headline).foregroundStyle(.white).shadow(radius: 4))
                    }
                }
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal)

                PhotosPicker(selection: $selection, matching: .images) {
                    Label("Choose Photo", systemImage: "photo")
                }

                Picker("Export Preset", selection: $exportPreset) {
                    ForEach(ExportPreset.allCases) { p in
                        Text(p.rawValue.replacingOccurrences(of: "_", with: " ")).tag(p)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                TextField("Write a caption", text: $caption)
                    .textFieldStyle(.roundedBorder)
                    .padding(.horizontal)

                HStack {
                    Button(action: {
                        app.createPost(imageData: pickedData, caption: caption)
                        caption = ""
                        pickedData = nil
                        notifications.success("Post Created")
                    }) { Text("Post").frame(maxWidth: .infinity) }
                    .buttonStyle(.borderedProminent)

                    Button("Export JPEG") {
                        guard let data = pickedData else { return }
                        let svc = ExportService()
                        if let jpeg = try? svc.exportJPEG(data, preset: exportPreset) {
                            #if os(macOS)
                            let panel = NSSavePanel()
                            panel.allowedContentTypes = [.jpeg]
                            panel.nameFieldStringValue = "swiftogram_\(exportPreset.rawValue).jpg"
                            if panel.runModal() == .OK, let url = panel.url {
                                try? jpeg.write(to: url)
                            }
                            #endif
                        }
                    }
                    .buttonStyle(.bordered)
                }
                .padding(.horizontal)

                Spacer()
            }
            .navigationTitle("Create")
        }
        .onChange(of: selection) { _, newItem in
            guard let newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self) {
                    await MainActor.run { pickedData = data }
                }
            }
        }
    }
}

#Preview {
    CreateView()
        .environmentObject(AppState.bootstrap())
        .environmentObject(AppNotifications())
}