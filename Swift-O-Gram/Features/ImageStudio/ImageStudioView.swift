//
//  ImageStudioView.swift
//  Swift-O-Gram
//
//  Created by AI Assistant on 8/22/25.
//

import SwiftUI
import AppKit
import CoreImage
import CoreImage.CIFilterBuiltins
import UniformTypeIdentifiers
import Combine

struct ImageStudioView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var notifications: AppNotifications
    @State private var originalImage: NSImage?
    @State private var editedImage: NSImage?
    @State private var prompt: String = ""
    @State private var isGenerating: Bool = false
    @State private var showingTextEditor: Bool = false
    @State private var textOverlay: String = ""
    @State private var textSize: CGFloat = 24
    @State private var textColor: Color = .white
    @State private var textPosition: CGPoint = CGPoint(x: 0.5, y: 0.5)
    @State private var showingColorPicker: Bool = false
    @State private var showingFileImporter: Bool = false
    @State private var showingSavePanel: Bool = false
    @State private var exportFormat: ExportFormat = .png
    @State private var jpegQuality: Double = 0.9
    
    // Add image cache for performance
    @StateObject private var imageCache = ImageCache()
    
    enum ExportFormat: String, CaseIterable {
        case png = "PNG"
        case jpeg = "JPEG"
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Toolbar
            HStack {
                Button(action: { showingFileImporter = true }) {
                    Label("Open Image", systemImage: "photo")
                }
                .accessibilityLabel("Open Image")
                
                Button(action: { 
                    pasteImageFromPasteboard()
                }) {
                    Label("Paste", systemImage: "doc.on.clipboard")
                }
                .accessibilityLabel("Paste Image from Clipboard")
                
                Button(action: { 
                    showingTextEditor = true
                }) {
                    Label("Add Text", systemImage: "textformat")
                }
                .accessibilityLabel("Add Text Overlay")
                .disabled(originalImage == nil)
                
                Button(action: {
                    generateImageWithAI()
                }) {
                    Label("Generate with AI", systemImage: "brain.head.profile")
                }
                .accessibilityLabel("Generate Image with AI")
                
                Spacer()
                
                Button(action: {
                    saveImage()
                }) {
                    Label("Save", systemImage: "square.and.arrow.down")
                }
                .accessibilityLabel("Save Image")
                .disabled(editedImage == nil)
            }
            .padding()
            .background(Color(NSColor.controlBackgroundColor))
            
            Divider()
            
            // Main content area
            HStack {
                // Image display area
                Group {
                    if let image = editedImage ?? originalImage {
                        GeometryReader { geometry in
                            ImageViewer(image: image, 
                                       textOverlay: showingTextEditor ? textOverlay : "",
                                       textSize: textSize,
                                       textColor: textColor,
                                       textPosition: textPosition)
                        }
                    } else {
                        VStack {
                            Image(systemName: "photo")
                                .font(.system(size: 50))
                                .foregroundColor(.secondary)
                            Text("Open an image or generate one with AI")
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                
                Divider()
                
                // Tools panel
                VStack(alignment: .leading, spacing: 16) {
                    Text("Image Studio")
                        .font(.title2)
                        .bold()
                    
                    GroupBox("AI Image Generation") {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Enter a prompt to generate an image with AI")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            TextEditor(text: $prompt)
                                .frame(height: 80)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 4)
                                        .stroke(Color.gray.opacity(0.3))
                                )
                            
                            Button(action: {
                                generateImageWithAI()
                            }) {
                                HStack {
                                    if isGenerating {
                                        ProgressView()
                                            .scaleEffect(0.5)
                                            .frame(width: 20, height: 20)
                                    }
                                    Text("Generate Image")
                                }
                                .frame(maxWidth: .infinity)
                            }
                            .accessibilityLabel("Generate Image")
                            .disabled(prompt.isEmpty || isGenerating)
                        }
                        .padding(8)
                    }
                    
                    if showingTextEditor {
                        GroupBox("Text Overlay") {
                            VStack(alignment: .leading, spacing: 8) {
                                TextField("Enter text", text: $textOverlay)
                                    .accessibilityLabel("Text Overlay Content")
                                
                                HStack {
                                    Text("Size: \(Int(textSize))")
                                    Slider(value: $textSize, in: 12...72, step: 1)
                                        .accessibilityLabel("Text Size")
                                }
                                
                                HStack {
                                    Text("Color:")
                                    Button(action: {
                                        showingColorPicker = true
                                    }) {
                                        Circle()
                                            .fill(textColor)
                                            .frame(width: 20, height: 20)
                                            .overlay(
                                                Circle()
                                                    .stroke(Color.gray, lineWidth: 1)
                                            )
                                    }
                                    .accessibilityLabel("Text Color")
                                    .popover(isPresented: $showingColorPicker) {
                                        ColorPicker("Text Color", selection: $textColor)
                                            .padding()
                                    }
                                }
                                
                                Button("Apply Text") {
                                    applyTextToImage()
                                    showingTextEditor = false
                                }
                                .accessibilityLabel("Apply Text Overlay")
                                .frame(maxWidth: .infinity)
                            }
                            .padding(8)
                        }
                    }
                    
                    GroupBox("Export Settings") {
                        VStack(alignment: .leading, spacing: 8) {
                            Picker("Format", selection: $exportFormat) {
                                ForEach(ExportFormat.allCases, id: \.self) { format in
                                    Text(format.rawValue)
                                }
                            }
                            .pickerStyle(.segmented)
                            .accessibilityLabel("Export Format")
                            
                            if exportFormat == .jpeg {
                                HStack {
                                    Text("Quality: \(Int(jpegQuality * 100))%")
                                    Slider(value: $jpegQuality, in: 0.1...1.0, step: 0.1)
                                        .accessibilityLabel("JPEG Quality")
                                }
                            }
                        }
                        .padding(8)
                    }
                    
                    Spacer()
                }
                .frame(width: 250)
                .padding()
            }
        }
        .onAppear {
            NSEvent.addLocalMonitorForEvents(matching: .keyDown) { e in
                guard !textOverlay.isEmpty else { return e }
                let step: CGFloat = e.modifierFlags.contains(.shift) ? 0.02 : 0.005
                switch e.keyCode {
                  case 123: textPosition.x = max(0, textPosition.x - step) // ←
                  case 124: textPosition.x = min(1, textPosition.x + step) // →
                  case 125: textPosition.y = max(0, textPosition.y - step) // ↓
                  case 126: textPosition.y = min(1, textPosition.y + step) // ↑
                  default: break
                }
                return nil
            }
        }
        .onDisappear { }
        .fileImporter(
            isPresented: $showingFileImporter,
            allowedContentTypes: [.image],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                loadImage(from: url)
            case .failure(let error):
                notifications.error("Failed to import image: \(error.localizedDescription)")
            }
        }
    }
    
    private func loadImage(from url: URL) {
        // Check cache first
        if let cachedImage = imageCache.getImage(forKey: url.absoluteString) {
            originalImage = cachedImage
            editedImage = nil
            notifications.success("Loaded image from cache")
            return
        }
        
        guard let image = NSImage(contentsOf: url) else {
            notifications.error("Failed to load image")
            return
        }
        
        // Downsample large images for performance
        let downsampledImage = downsampleImage(image, toMaxDimension: 2048)
        
        // Cache the loaded image
        imageCache.setImage(downsampledImage, forKey: url.absoluteString)
        originalImage = downsampledImage
        editedImage = nil
        notifications.success("Image loaded successfully")
    }
    
    // Add image downsampling for performance
    private func downsampleImage(_ image: NSImage, toMaxDimension maxDimension: CGFloat) -> NSImage {
        #if os(macOS)
        guard let imageData = image.tiffRepresentation,
        #else
        guard let imageData = image.pngData(),
        #endif
              let imageSource = CGImageSourceCreateWithData(imageData as CFData, nil) else {
            return image
        }
        
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageIfAbsent: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxDimension
        ]
        
        guard let downsampledImage = CGImageSourceCreateThumbnailAtIndex(imageSource, 0, options as CFDictionary) else {
            return image
        }
        
        return NSImage(cgImage: downsampledImage, size: .zero)
    }
    
    private func pasteImageFromPasteboard() {
        let pb = NSPasteboard.general
        if let data = pb.data(forType: .tiff), let img = NSImage(data: data) {
            // Downsample pasted image
            let downsampledImage = downsampleImage(img, toMaxDimension: 2048)
            
            // Generate a unique key for the pasted image
            let key = "pasted_image_\(UUID().uuidString)"
            imageCache.setImage(downsampledImage, forKey: key)
            originalImage = downsampledImage
            editedImage = nil
            notifications.success("Pasted image from clipboard")
        }
    }
    
    private func generateImageWithAI() {
        guard !prompt.isEmpty, !isGenerating else { return }
        
        isGenerating = true
        
        Task {
            do {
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
                    await MainActor.run {
                        isGenerating = false
                        notifications.error("API key not configured. Please add your API key in Settings.")
                    }
                    return
                }
                
                // Create image generation service based on selected model
                let service: ImageGenerationService
                if imageModel.contains("gemini") {
                    service = GeminiImageGenerationService()
                } else {
                    service = OpenAIImageGenerationService()
                }
                
                // Create generation request
                let request = GenerationRequest(mode: .textToImage, prompt: prompt, width: 512, height: 512)
                
                // Generate image
                let result = try await service.generate(request, apiKey: apiKey)
                
                await MainActor.run {
                    isGenerating = false
                    
                    // Cache the generated image
                    let key = "generated_image_\(prompt.hashValue)"
                    imageCache.setImage(result.image, forKey: key)
                    
                    originalImage = result.image
                    editedImage = nil
                    notifications.success("Image generated with AI")
                }
            } catch {
                await MainActor.run {
                    isGenerating = false
                    notifications.error("Failed to generate image: \(error.localizedDescription)")
                }
            }
        }
    }
    
    private func applyTextToImage() {
        guard let original = originalImage else { return }
        
        // Apply text overlay to image
        editedImage = addTextToImage(original, 
                                   text: textOverlay, 
                                   size: textSize, 
                                   color: textColor, 
                                   position: textPosition)
    }
    
    private func addTextToImage(_ image: NSImage, text: String, size: CGFloat, color: Color, position: CGPoint) -> NSImage {
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return image
        }
        
        let width = Int(image.size.width)
        let height = Int(image.size.height)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bytesPerPixel = 4
        let bytesPerRow = bytesPerPixel * width
        let bitsPerComponent = 8
        // Fix: Use explicit bitmapInfo combining byte order and alpha
        let bitmapInfo = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue
        let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: bitsPerComponent,
            bytesPerRow: bytesPerRow,
            space: colorSpace,
            bitmapInfo: bitmapInfo
        )
        
        guard let context = context else { return image }
        
        // Draw the original image
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        
        // Prepare text attributes
        let nsColor = NSColor(color)
        let font = NSFont.systemFont(ofSize: size, weight: .bold)
        // Improvement: Add text stroke for better contrast
        let strokeAttrs: [NSAttributedString.Key: Any] = [
            .strokeColor: NSColor.black,
            .strokeWidth: -3, // negative = fill + stroke
            .foregroundColor: nsColor,
            .font: font
        ]
        
        // Calculate text position
        let textSize = text.size(withAttributes: strokeAttrs)
        let x = CGFloat(position.x) * CGFloat(width) - textSize.width / 2
        let y = CGFloat(position.y) * CGFloat(height) - textSize.height / 2
        
        // Fix: Bridge CG to NS so AppKit text drawing works
        let nsctx = NSGraphicsContext(cgContext: context, flipped: false)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = nsctx
        
        // Draw text
        context.saveGState()
        let textRect = CGRect(x: x, y: y, width: textSize.width, height: textSize.height)
        text.draw(with: textRect, options: .usesLineFragmentOrigin, attributes: strokeAttrs, context: nil)
        context.restoreGState()
        
        NSGraphicsContext.restoreGraphicsState()
        
        // Create new image
        guard let newCGImage = context.makeImage() else { return image }
        let resultImage = NSImage(cgImage: newCGImage, size: image.size)
        
        // Cache the edited image
        let key = "edited_image_\(UUID().uuidString)"
        imageCache.setImage(resultImage, forKey: key)
        
        return resultImage
    }
    
    private func saveImage() {
        guard let image = editedImage ?? originalImage else { return }
        
        let panel = NSSavePanel()
        panel.allowedContentTypes = exportFormat == .png ? [.png] : [.jpeg]
        panel.canCreateDirectories = true
        panel.nameFieldStringValue = "image." + exportFormat.rawValue.lowercased()
        
        Task {
            let response = await panel.begin()
            if response == .OK, let url = panel.url {
                await MainActor.run {
                    saveImageToFile(image, url: url)
                }
            }
        }
    }
    
    private func saveImageToFile(_ image: NSImage, url: URL) {
        #if os(macOS)
        guard let tiffData = image.tiffRepresentation,
        #else
        guard let tiffData = image.pngData(),
        #endif
              let bitmapImage = NSBitmapImageRep(data: tiffData) else {
            notifications.error("Failed to convert image")
            return
        }
        
        let imageData: Data?
        if url.pathExtension.lowercased() == "png" {
            imageData = bitmapImage.representation(using: .png, properties: [:])
        } else {
            imageData = bitmapImage.representation(using: .jpeg, properties: [.compressionFactor: jpegQuality])
        }
        
        guard let data = imageData else {
            notifications.error("Failed to generate image data")
            return
        }
        
        do {
            try data.write(to: url)
            notifications.success("Image saved successfully")
        } catch {
            notifications.error("Failed to save image: \(error.localizedDescription)")
        }
    }
}

// Add ImageCache class for proper memory management
@MainActor
class ImageCache: ObservableObject {
    private let cache = NSCache<NSString, NSImage>()
    
    init() {
        // Set cache limits
        cache.countLimit = 50 // Limit number of images
        cache.totalCostLimit = 50 * 1024 * 1024 // ~50MB limit
    }
    
    func setImage(_ image: NSImage, forKey key: String) {
        cache.setObject(image, forKey: key as NSString)
    }
    
    func getImage(forKey key: String) -> NSImage? {
        return cache.object(forKey: key as NSString)
    }
    
    func clearCache() {
        cache.removeAllObjects()
    }
}

struct ImageViewer: View {
    let image: NSImage
    let textOverlay: String
    let textSize: CGFloat
    let textColor: Color
    let textPosition: CGPoint
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .clipped()
                
                if !textOverlay.isEmpty {
                    Text(textOverlay)
                        .font(.system(size: textSize, weight: .bold))
                        .foregroundColor(textColor)
                        .position(
                            x: geometry.size.width * CGFloat(textPosition.x),
                            y: geometry.size.height * CGFloat(textPosition.y)
                        )
                        .shadow(color: .black.opacity(0.7), radius: 2, x: 1, y: 1)
                }
            }
        }
    }
}
