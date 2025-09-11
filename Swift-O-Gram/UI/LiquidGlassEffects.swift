//
//  LiquidGlassEffects.swift
//  Swift-O-Gram
//
//  SwiftUI integration layer for Metal liquid glass effects
//

import SwiftUI
import Metal
import MetalKit

// MARK: - Liquid Glass Material Properties

struct LiquidGlassMaterial {
    var opacity: Double = 0.85
    var blurRadius: CGFloat = 20.0
    var refractionIndex: Float = 1.33
    var thickness: Float = 0.05
    var distortionStrength: Float = 0.02
    var causticEffects: Bool = true
    var backgroundBlur: Bool = true
    
    // SwiftUI material integration
    var swiftUIMaterial: Material = .regularMaterial
}

// MARK: - Glass Effect Modifiers

struct LiquidGlassEffect: ViewModifier {
    let material: LiquidGlassMaterial
    @State private var time: Double = 0
    
    func body(content: Content) -> some View {
        content
            .background(material.swiftUIMaterial)
            .overlay(
                // Glass distortion overlay using Metal shader
                Rectangle()
                    .fill(.clear)
                    .overlay(
                        // Simple distortion effect using built-in SwiftUI
                        Rectangle()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(0.1),
                                        Color.clear,
                                        Color.white.opacity(0.05)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .blendMode(.overlay)
                    )
            )
            .onAppear {
                withAnimation(.linear(duration: 10).repeatForever(autoreverses: false)) {
                    time = 2 * .pi
                }
            }
    }
}

struct GlassRippleEffect: ViewModifier {
    let intensity: CGFloat
    @State private var rippleTime: Double = 0
    
    func body(content: Content) -> some View {
        content
            .overlay(
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color.white.opacity(0.3),
                                Color.white.opacity(0.1),
                                Color.clear
                            ],
                            center: .center,
                            startRadius: 0,
                            endRadius: 50
                        )
                    )
                    .scaleEffect(intensity)
                    .opacity(intensity > 0 ? 1 : 0)
                    .blendMode(.overlay)
            )
    }
}

// MARK: - Glass Background Views

struct GlassBackgroundView: View {
    let material: LiquidGlassMaterial
    
    init(material: LiquidGlassMaterial = LiquidGlassMaterial()) {
        self.material = material
    }
    
    var body: some View {
        Rectangle()
            .fill(material.swiftUIMaterial)
            .overlay(
                // Caustic effect simulation
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.blue.opacity(0.1),
                                Color.cyan.opacity(0.05),
                                Color.clear,
                                Color.blue.opacity(0.03)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .blendMode(.overlay)
            )
    }
}

struct AnimatedGlassBackground: View {
    @State private var animationTime: Double = 0
    
    var body: some View {
        TimelineView(.animation) { timeline in
            Rectangle()
                .fill(.ultraThinMaterial)
                .overlay(
                    // Animated caustic patterns
                    Canvas { context, size in
                        let time = timeline.date.timeIntervalSinceReferenceDate
                        
                        // Create multiple sine wave patterns for caustic effect
                        for i in 0..<5 {
                            let offset = Double(i) * 0.5
                            let wave = sin(time + offset) * 20
                            let path = Path { path in
                                path.move(to: CGPoint(x: 0, y: size.height / 2 + wave))
                                for x in stride(from: 0, through: size.width, by: 1) {
                                    let y = size.height / 2 + sin(time + Double(x) * 0.02 + offset) * 20
                                    path.addLine(to: CGPoint(x: x, y: y))
                                }
                            }
                            
                            context.stroke(
                                path,
                                with: .color(.blue.opacity(0.1)),
                                lineWidth: 2
                            )
                        }
                    }
                    .blendMode(.overlay)
                )
        }
    }
}

// MARK: - Glass Component Wrappers

struct GlassContainer<Content: View>: View {
    let content: Content
    let material: LiquidGlassMaterial
    let cornerRadius: CGFloat
    
    init(material: LiquidGlassMaterial = LiquidGlassMaterial(), cornerRadius: CGFloat = 12, @ViewBuilder content: () -> Content) {
        self.content = content()
        self.material = material
        self.cornerRadius = cornerRadius
    }
    
    var body: some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(material.swiftUIMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius)
                            .stroke(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(0.2),
                                        Color.clear,
                                        Color.white.opacity(0.1)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    )
            )
    }
}

struct GlassButton<Content: View>: View {
    let action: () -> Void
    let content: Content
    @State private var isPressed = false
    @State private var rippleIntensity: CGFloat = 0
    
    init(action: @escaping () -> Void, @ViewBuilder content: () -> Content) {
        self.action = action
        self.content = content()
    }
    
    var body: some View {
        Button(action: {
            // Trigger ripple effect
            withAnimation(.easeOut(duration: 0.3)) {
                rippleIntensity = 1.5
            }
            withAnimation(.easeOut(duration: 0.6).delay(0.1)) {
                rippleIntensity = 0
            }
            action()
        }) {
            content
                .modifier(GlassRippleEffect(intensity: rippleIntensity))
        }
        .buttonStyle(GlassButtonStyle())
    }
}

struct GlassButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .opacity(configuration.isPressed ? 0.8 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

// MARK: - Glass Navigation Elements

struct GlassNavigationBar<Content: View>: View {
    let title: String
    let content: Content
    
    init(title: String, @ViewBuilder content: () -> Content = { EmptyView() }) {
        self.title = title
        self.content = content()
    }
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                
                Spacer()
                
                content
            }
            .padding(.horizontal)
            .padding(.vertical, 12)
            .background(.ultraThinMaterial)
            .overlay(
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.1),
                                Color.clear
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(height: 1),
                alignment: .bottom
            )
        }
    }
}

// MARK: - View Extensions

extension View {
    func liquidGlass(material: LiquidGlassMaterial = LiquidGlassMaterial()) -> some View {
        modifier(LiquidGlassEffect(material: material))
    }
    
    func glassContainer(material: LiquidGlassMaterial = LiquidGlassMaterial(), cornerRadius: CGFloat = 12) -> some View {
        GlassContainer(material: material, cornerRadius: cornerRadius) {
            self
        }
    }
    
    func glassBackground() -> some View {
        background(GlassBackgroundView())
    }
    
    func animatedGlassBackground() -> some View {
        background(AnimatedGlassBackground())
    }
}

// MARK: - Metal Shader Integration (Future Enhancement)

#if canImport(MetalKit)
// Placeholder for Metal shader integration
// This would integrate with the LiquidGlassShaders.metal file
struct MetalGlassEffectView: NSViewRepresentable {
    let material: LiquidGlassMaterial
    
    func makeNSView(context: Context) -> MTKView {
        let mtkView = MTKView()
        // Configure Metal rendering
        return mtkView
    }
    
    func updateNSView(_ nsView: MTKView, context: Context) {
        // Update Metal shader uniforms
    }
}
#endif