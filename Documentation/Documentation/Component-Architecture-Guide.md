# Component Architecture & Patterns Guide

## Architecture Overview

The Terminal Mission Control application follows a modular, performance-optimized component architecture designed for scalability, maintainability, and exceptional user experience.

```mermaid
graph TD
    A[App Layer] --> B[Scene Management]
    A --> C[Global State]
    
    B --> B1[Window Groups]
    B --> B2[Navigation Flow]
    B --> B3[View Hierarchy]
    
    C --> C1[Session Manager]
    C --> C2[Performance Monitor]
    C --> C3[Attention Manager]
    C --> C4[Animation Manager]
    
    D[Component Layer] --> D1[Liquid UI Components]
    D --> D2[Terminal Components]
    D --> D3[Inspector Components]
    D --> D4[Sidebar Components]
    
    E[Foundation Layer] --> E1[Performance Primitives]
    E --> E2[Animation Framework]
    E --> E3[Material System]
    E --> E4[Accessibility Support]
```

## Core Architectural Principles

### 1. Separation of Concerns

```swift
// Clean separation between data, business logic, and presentation
protocol SessionManaging {
    var sessions: [TerminalSession] { get }
    func createSession(type: ProcessType) -> TerminalSession
    func terminateSession(_ id: UUID)
    func executeCommand(_ command: String, in sessionId: UUID?)
}

protocol PerformanceMonitoring {
    var metrics: SystemMetrics { get }
    var frameRate: Double { get }
    var isPerformanceOptimal: Bool { get }
}

protocol AttentionManaging {
    var sessionAttentionLevels: [UUID: AttentionLevel] { get }
    var attentionQueue: [AttentionEvent] { get }
    func startMonitoring(sessions: [TerminalSession])
}
```

### 2. Reactive State Management

```swift
// Observable state pattern for reactive UI updates
@MainActor
class ApplicationState: ObservableObject {
    @Published var sessionManager = TerminalSessionManager()
    @Published var performanceMonitor = PerformanceMonitor()
    @Published var attentionManager = IntelligentAttentionManager()
    @Published var animationManager: AnimationManager
    
    @Published var selectedSession: UUID?
    @Published var showingInspector: Bool = true
    @Published var currentView: ApplicationView = .main
    
    init() {
        self.animationManager = AnimationManager(performanceMonitor: performanceMonitor)
        setupBindings()
    }
    
    private func setupBindings() {
        // Reactive connections between managers
        sessionManager.$sessions
            .sink { [weak self] sessions in
                self?.attentionManager.startMonitoring(sessions: sessions)
            }
            .store(in: &cancellables)
        
        performanceMonitor.$metrics
            .sink { [weak self] metrics in
                self?.animationManager.adaptToPerformance(metrics: metrics)
            }
            .store(in: &cancellables)
    }
    
    private var cancellables = Set<AnyCancellable>()
}
```

### 3. Performance-First Design

```swift
// All components designed with performance considerations
struct PerformanceOptimizedComponent: View {
    @EnvironmentObject private var performanceMonitor: PerformanceMonitor
    @State private var renderQuality: RenderQuality = .high
    
    var body: some View {
        content
            .onReceive(performanceMonitor.$isPerformanceOptimal) { isOptimal in
                renderQuality = isOptimal ? .high : .medium
            }
    }
    
    @ViewBuilder
    private var content: some View {
        switch renderQuality {
        case .high:
            HighQualityContent()
        case .medium:
            OptimizedContent()
        case .low:
            MinimalContent()
        }
    }
}
```

## Component Hierarchy

### Level 1: Application Foundation

#### App & Scene Management

```swift
@main
struct TerminalMissionControlApp: App {
    @StateObject private var appState = ApplicationState()
    
    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(appState)
                .environmentObject(appState.sessionManager)
                .environmentObject(appState.performanceMonitor)
                .environmentObject(appState.attentionManager)
                .environmentObject(appState.animationManager)
        }
        .windowStyle(.hiddenTitleBar)
        .windowToolbarStyle(.unified)
        .commands {
            ApplicationCommands()
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var appState: ApplicationState
    
    var body: some View {
        NavigationSplitView {
            // Will be handled by child components
            EmptyView()
        } content: {
            MainContentView()
        } detail: {
            if appState.showingInspector {
                InspectorView()
            }
        }
        .navigationSplitViewStyle(.balanced)
    }
}
```

### Level 2: Layout Containers

#### Three-Panel Layout System

```swift
struct MainContentView: View {
    @EnvironmentObject private var appState: ApplicationState
    @State private var sidebarWidth: CGFloat = 240
    @State private var inspectorWidth: CGFloat = 300
    
    var body: some View {
        GeometryReader { geometry in
            HStack(spacing: 0) {
                // Left Panel: Process Sidebar
                SidebarContainer(width: $sidebarWidth)
                
                ResizeHandle(
                    width: $sidebarWidth,
                    minWidth: 200,
                    maxWidth: 400,
                    direction: .horizontal
                )
                
                // Center Panel: Terminal Grid
                TerminalGridContainer()
                
                if appState.showingInspector {
                    ResizeHandle(
                        width: $inspectorWidth,
                        minWidth: 280,
                        maxWidth: 500,
                        direction: .horizontal
                    )
                    
                    // Right Panel: Inspector
                    InspectorContainer(width: $inspectorWidth)
                }
            }
            .onAppear {
                optimizeLayoutForScreen(geometry.size)
            }
        }
    }
    
    private func optimizeLayoutForScreen(_ size: CGSize) {
        // Adaptive layout based on screen size
        if size.width < 1200 {
            sidebarWidth = 200
            inspectorWidth = 280
        } else if size.width > 1800 {
            sidebarWidth = 280
            inspectorWidth = 360
        }
    }
}
```

#### Responsive Container Components

```swift
struct ResponsiveContainer<Content: View>: View {
    let content: Content
    let minWidth: CGFloat?
    let maxWidth: CGFloat?
    let adaptiveBehavior: AdaptiveBehavior
    
    @EnvironmentObject private var performanceMonitor: PerformanceMonitor
    @State private var currentWidth: CGFloat = 0
    
    enum AdaptiveBehavior {
        case flexible, fixed, collapsible
    }
    
    init(
        minWidth: CGFloat? = nil,
        maxWidth: CGFloat? = nil,
        behavior: AdaptiveBehavior = .flexible,
        @ViewBuilder content: () -> Content
    ) {
        self.content = content()
        self.minWidth = minWidth
        self.maxWidth = maxWidth
        self.adaptiveBehavior = behavior
    }
    
    var body: some View {
        GeometryReader { geometry in
            content
                .frame(
                    minWidth: effectiveMinWidth,
                    maxWidth: effectiveMaxWidth
                )
                .onAppear {
                    currentWidth = geometry.size.width
                }
                .onChange(of: geometry.size.width) { newWidth in
                    handleWidthChange(newWidth)
                }
        }
    }
    
    private var effectiveMinWidth: CGFloat? {
        guard performanceMonitor.isPerformanceOptimal else {
            return (minWidth ?? 0) * 0.8 // Reduce minimum width under load
        }
        return minWidth
    }
    
    private var effectiveMaxWidth: CGFloat? {
        return maxWidth
    }
    
    private func handleWidthChange(_ newWidth: CGFloat) {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            currentWidth = newWidth
        }
    }
}
```

### Level 3: Feature Components

#### Terminal Grid System

```swift
struct TerminalGridContainer: View {
    @EnvironmentObject private var sessionManager: TerminalSessionManager
    @EnvironmentObject private var attentionManager: IntelligentAttentionManager
    @EnvironmentObject private var appState: ApplicationState
    
    @State private var gridConfiguration: GridConfiguration = .adaptive
    @State private var isTransitioning = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Grid Controls
            TerminalGridToolbar(
                configuration: $gridConfiguration,
                sessionCount: sessionManager.sessions.count,
                isTransitioning: $isTransitioning
            )
            
            Divider()
            
            // Main Grid Content
            AdaptiveTerminalGrid(
                sessions: sessionManager.sessions,
                configuration: gridConfiguration,
                selectedSession: $appState.selectedSession,
                attentionLevels: attentionManager.sessionAttentionLevels,
                isTransitioning: $isTransitioning
            )
        }
        .background(.regularMaterial)
    }
}

struct AdaptiveTerminalGrid: View {
    let sessions: [TerminalSession]
    let configuration: GridConfiguration
    @Binding var selectedSession: UUID?
    let attentionLevels: [UUID: AttentionLevel]
    @Binding var isTransitioning: Bool
    
    @EnvironmentObject private var animationManager: AnimationManager
    @Namespace private var terminalNamespace
    
    var activeSessions: [TerminalSession] {
        sessions.filter { session in
            session.state == .running || 
            session.state == .initializing || 
            attentionLevels[session.id] != .normal
        }
    }
    
    var body: some View {
        ScrollView {
            if activeSessions.isEmpty {
                EmptyStateView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                LazyVGrid(columns: configuration.columns, spacing: 16) {
                    ForEach(activeSessions) { session in
                        TerminalCard(
                            session: session,
                            attentionLevel: attentionLevels[session.id] ?? .normal,
                            isSelected: selectedSession == session.id,
                            namespace: terminalNamespace
                        ) {
                            selectedSession = session.id
                        }
                        .aspectRatio(configuration.aspectRatio, contentMode: .fit)
                    }
                }
                .padding(16)
                .animation(
                    animationManager.animation(for: .layoutTransitions),
                    value: configuration
                )
            }
        }
    }
}
```

#### Intelligent Terminal Card

```swift
struct TerminalCard: View {
    let session: TerminalSession
    let attentionLevel: AttentionLevel
    let isSelected: Bool
    let namespace: Namespace.ID
    let onSelect: () -> Void
    
    @EnvironmentObject private var animationManager: AnimationManager
    @State private var isHovered = false
    @State private var isPulsing = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            TerminalCardHeader(
                session: session,
                attentionLevel: attentionLevel,
                isSelected: isSelected
            )
            
            // Content
            TerminalCardContent(
                session: session,
                isSelected: isSelected
            )
            
            // Footer
            TerminalCardFooter(
                session: session,
                isSelected: isSelected
            )
        }
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            AttentionOverlay(
                level: attentionLevel,
                isSelected: isSelected,
                isPulsing: $isPulsing
            )
        )
        .matchedGeometryEffect(
            id: session.id,
            in: namespace,
            properties: .frame
        )
        .scaleEffect(
            isSelected ? 1.02 : (isHovered ? 1.01 : 1.0)
        )
        .shadow(
            color: attentionLevel.glowColor.opacity(0.3),
            radius: isSelected ? 12 : (isHovered ? 6 : 4),
            x: 0,
            y: 2
        )
        .animation(
            animationManager.animation(for: .microInteractions),
            value: isSelected
        )
        .animation(
            animationManager.animation(for: .microInteractions),
            value: isHovered
        )
        .onTapGesture {
            onSelect()
        }
        .onHover { hovering in
            isHovered = hovering
        }
        .onAppear {
            if attentionLevel == .critical {
                isPulsing = true
            }
        }
        .onChange(of: attentionLevel) { level in
            isPulsing = level == .critical
        }
    }
}
```

### Level 4: Atomic Components

#### Reusable UI Primitives

```swift
// Material-aware button component
struct LiquidButton: View {
    let title: String
    let icon: String?
    let style: ButtonStyle
    let size: ButtonSize
    let action: () -> Void
    
    @EnvironmentObject private var animationManager: AnimationManager
    @State private var isPressed = false
    @State private var isHovered = false
    
    enum ButtonStyle {
        case primary, secondary, destructive, ghost
        
        var colors: ButtonColors {
            switch self {
            case .primary:
                return ButtonColors(
                    background: .accentColor,
                    foreground: .white,
                    pressedBackground: .accentColor.opacity(0.8)
                )
            case .secondary:
                return ButtonColors(
                    background: .secondary.opacity(0.2),
                    foreground: .primary,
                    pressedBackground: .secondary.opacity(0.3)
                )
            case .destructive:
                return ButtonColors(
                    background: .red,
                    foreground: .white,
                    pressedBackground: .red.opacity(0.8)
                )
            case .ghost:
                return ButtonColors(
                    background: .clear,
                    foreground: .accentColor,
                    pressedBackground: .accentColor.opacity(0.1)
                )
            }
        }
    }
    
    enum ButtonSize {
        case small, medium, large
        
        var padding: EdgeInsets {
            switch self {
            case .small: return EdgeInsets(top: 6, leading: 12, bottom: 6, trailing: 12)
            case .medium: return EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16)
            case .large: return EdgeInsets(top: 12, leading: 20, bottom: 12, trailing: 20)
            }
        }
        
        var font: Font {
            switch self {
            case .small: return .caption.weight(.medium)
            case .medium: return .body.weight(.medium)
            case .large: return .title3.weight(.semibold)
            }
        }
        
        var cornerRadius: CGFloat {
            switch self {
            case .small: return 6
            case .medium: return 8
            case .large: return 12
            }
        }
    }
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(size.font)
                }
                
                Text(title)
                    .font(size.font)
            }
            .foregroundColor(
                isPressed ? style.colors.foreground.opacity(0.8) : style.colors.foreground
            )
            .padding(size.padding)
            .background(
                RoundedRectangle(cornerRadius: size.cornerRadius)
                    .fill(isPressed ? style.colors.pressedBackground : style.colors.background)
            )
        }
        .buttonStyle(PlainButtonStyle())
        .scaleEffect(isPressed ? 0.96 : (isHovered ? 1.02 : 1.0))
        .animation(
            animationManager.animation(for: .microInteractions),
            value: isPressed
        )
        .animation(
            animationManager.animation(for: .microInteractions),
            value: isHovered
        )
        .onHover { hovering in
            isHovered = hovering
        }
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in isPressed = true }
                .onEnded { _ in isPressed = false }
        )
    }
}

struct ButtonColors {
    let background: Color
    let foreground: Color
    let pressedBackground: Color
}
```

#### Smart Text Components

```swift
struct AdaptiveText: View {
    let content: String
    let style: TextStyle
    let maxLines: Int?
    let animation: Bool
    
    @EnvironmentObject private var performanceMonitor: PerformanceMonitor
    @State private var displayedContent: String = ""
    @State private var isAnimating = false
    
    enum TextStyle {
        case title, headline, body, caption
        
        var font: Font {
            switch self {
            case .title: return .title.weight(.bold)
            case .headline: return .headline.weight(.semibold)
            case .body: return .body
            case .caption: return .caption
            }
        }
        
        var lineLimit: Int? {
            switch self {
            case .title: return 2
            case .headline: return 3
            case .body: return nil
            case .caption: return 1
            }
        }
    }
    
    init(
        _ content: String,
        style: TextStyle = .body,
        maxLines: Int? = nil,
        animated: Bool = false
    ) {
        self.content = content
        self.style = style
        self.maxLines = maxLines ?? style.lineLimit
        self.animation = animated
    }
    
    var body: some View {
        Text(displayedContent)
            .font(style.font)
            .lineLimit(effectiveLineLimit)
            .onAppear {
                if animation && performanceMonitor.isPerformanceOptimal {
                    animateTextAppearance()
                } else {
                    displayedContent = content
                }
            }
            .onChange(of: content) { newContent in
                if animation && performanceMonitor.isPerformanceOptimal {
                    animateTextChange(to: newContent)
                } else {
                    displayedContent = newContent
                }
            }
    }
    
    private var effectiveLineLimit: Int? {
        guard performanceMonitor.isPerformanceOptimal else {
            return min(maxLines ?? 5, 3) // Limit lines under performance pressure
        }
        return maxLines
    }
    
    private func animateTextAppearance() {
        displayedContent = ""
        isAnimating = true
        
        let words = content.components(separatedBy: " ")
        var currentIndex = 0
        
        let timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { timer in
            guard currentIndex < words.count else {
                timer.invalidate()
                isAnimating = false
                return
            }
            
            if currentIndex == 0 {
                displayedContent = words[currentIndex]
            } else {
                displayedContent += " " + words[currentIndex]
            }
            currentIndex += 1
        }
    }
    
    private func animateTextChange(to newContent: String) {
        guard !isAnimating else { return }
        
        withAnimation(.easeInOut(duration: 0.3)) {
            displayedContent = newContent
        }
    }
}
```

## Performance-Optimized Patterns

### Virtual Scrolling for Large Lists

```swift
struct VirtualizedList<Item: Identifiable, Content: View>: View {
    let items: [Item]
    let itemHeight: CGFloat
    let content: (Item) -> Content
    
    @State private var visibleRange: Range<Int> = 0..<0
    @State private var scrollOffset: CGFloat = 0
    
    private let bufferSize = 3 // Number of items to render outside visible area
    
    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                LazyVStack(spacing: 0) {
                    // Top spacer
                    Spacer()
                        .frame(height: CGFloat(visibleRange.lowerBound) * itemHeight)
                    
                    // Visible items
                    ForEach(visibleItems, id: \.id) { item in
                        content(item)
                            .frame(height: itemHeight)
                    }
                    
                    // Bottom spacer
                    Spacer()
                        .frame(height: CGFloat(items.count - visibleRange.upperBound) * itemHeight)
                }
                .background(
                    GeometryReader { scrollGeometry in
                        Color.clear
                            .onAppear {
                                updateVisibleRange(
                                    scrollGeometry: scrollGeometry,
                                    containerHeight: geometry.size.height
                                )
                            }
                            .onChange(of: scrollGeometry.frame(in: .global).minY) { _ in
                                updateVisibleRange(
                                    scrollGeometry: scrollGeometry,
                                    containerHeight: geometry.size.height
                                )
                            }
                    }
                )
            }
        }
    }
    
    private var visibleItems: ArraySlice<Item> {
        guard visibleRange.upperBound <= items.count else { return items[visibleRange.lowerBound..<items.count] }
        return items[visibleRange]
    }
    
    private func updateVisibleRange(scrollGeometry: GeometryProxy, containerHeight: CGFloat) {
        let scrollY = -scrollGeometry.frame(in: .global).minY
        
        let firstVisibleIndex = max(0, Int(scrollY / itemHeight) - bufferSize)
        let lastVisibleIndex = min(
            items.count,
            Int((scrollY + containerHeight) / itemHeight) + bufferSize
        )
        
        let newRange = firstVisibleIndex..<lastVisibleIndex
        
        if newRange != visibleRange {
            visibleRange = newRange
        }
    }
}
```

### Memory-Efficient Image Loading

```swift
struct OptimizedAsyncImage: View {
    let url: URL?
    let placeholder: Image?
    let maxSize: CGSize
    
    @StateObject private var imageLoader = ImageLoader()
    @State private var loadedImage: Image?
    
    var body: some View {
        Group {
            if let image = loadedImage {
                image
                    .resizable()
                    .aspectRatio(contentMode: .fit)
            } else {
                placeholder ?? Image(systemName: "photo")
                    .foregroundColor(.secondary)
            }
        }
        .onAppear {
            loadImage()
        }
        .onChange(of: url) { _ in
            loadImage()
        }
    }
    
    private func loadImage() {
        guard let url = url else { return }
        
        imageLoader.loadImage(from: url, maxSize: maxSize) { result in
            switch result {
            case .success(let image):
                loadedImage = image
            case .failure:
                loadedImage = placeholder
            }
        }
    }
}

class ImageLoader: ObservableObject {
    private let cache = NSCache<NSURL, UIImage>()
    private let session = URLSession.shared
    
    func loadImage(
        from url: URL,
        maxSize: CGSize,
        completion: @escaping (Result<Image, Error>) -> Void
    ) {
        // Check cache first
        if let cachedImage = cache.object(forKey: url as NSURL) {
            completion(.success(Image(uiImage: cachedImage)))
            return
        }
        
        // Load from network
        session.dataTask(with: url) { [weak self] data, _, error in
            DispatchQueue.main.async {
                if let error = error {
                    completion(.failure(error))
                    return
                }
                
                guard let data = data,
                      let uiImage = UIImage(data: data) else {
                    completion(.failure(ImageLoadingError.invalidData))
                    return
                }
                
                // Resize image to save memory
                let resizedImage = self?.resizeImage(uiImage, to: maxSize) ?? uiImage
                
                // Cache the resized image
                self?.cache.setObject(resizedImage, forKey: url as NSURL)
                
                completion(.success(Image(uiImage: resizedImage)))
            }
        }.resume()
    }
    
    private func resizeImage(_ image: UIImage, to maxSize: CGSize) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: maxSize)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: maxSize))
        }
    }
}

enum ImageLoadingError: Error {
    case invalidData
}
```

## Component Testing Strategies

### Component Unit Testing

```swift
import XCTest
import SwiftUI
@testable import TerminalMissionControl

class ComponentArchitectureTests: XCTestCase {
    
    func testTerminalCardStateManagement() {
        let session = TerminalSession.mock(state: .running)
        let card = TerminalCard(
            session: session,
            attentionLevel: .normal,
            isSelected: false,
            namespace: Namespace().wrappedValue,
            onSelect: {}
        )
        
        // Test component initialization
        XCTAssertNotNil(card)
        
        // Test state changes
        // This would require ViewInspector or similar testing framework
    }
    
    func testPerformanceOptimizedComponentAdaptation() {
        let performanceMonitor = PerformanceMonitor()
        let component = PerformanceOptimizedComponent()
        
        // Simulate performance degradation
        performanceMonitor.metrics.cpuUsage = 85.0
        
        // Verify component adapts render quality
        // This would test the adaptive behavior
    }
    
    func testVirtualizedListPerformance() {
        let items = (0..<10000).map { MockItem(id: $0) }
        let list = VirtualizedList(
            items: items,
            itemHeight: 50
        ) { item in
            Text("Item \(item.id)")
        }
        
        // Verify only visible items are rendered
        // Performance benchmarking would go here
    }
}

struct MockItem: Identifiable {
    let id: Int
}

extension TerminalSession {
    static func mock(
        state: SessionState = .running,
        type: ProcessType = .custom
    ) -> TerminalSession {
        TerminalSession(
            title: "Mock Session",
            type: type,
            state: state,
            startTime: Date()
        )
    }
}
```

## Architecture Best Practices

### 1. Component Composition Over Inheritance

```swift
// Preferred: Composition with protocols
protocol Themeable {
    var theme: Theme { get }
}

protocol Animatable {
    var animationManager: AnimationManager { get }
}

protocol PerformanceAware {
    var performanceMonitor: PerformanceMonitor { get }
}

struct MyComponent: View, Themeable, Animatable, PerformanceAware {
    let theme: Theme
    let animationManager: AnimationManager
    let performanceMonitor: PerformanceMonitor
    
    var body: some View {
        // Implementation
    }
}
```

### 2. Environment-Based Dependency Injection

```swift
// Environment setup for clean dependency injection
extension EnvironmentValues {
    var performanceMonitor: PerformanceMonitor {
        get { self[PerformanceMonitorKey.self] }
        set { self[PerformanceMonitorKey.self] = newValue }
    }
    
    var animationManager: AnimationManager {
        get { self[AnimationManagerKey.self] }
        set { self[AnimationManagerKey.self] = newValue }
    }
}

struct PerformanceMonitorKey: EnvironmentKey {
    static let defaultValue = PerformanceMonitor()
}

struct AnimationManagerKey: EnvironmentKey {
    static let defaultValue = AnimationManager(performanceMonitor: PerformanceMonitor())
}
```

### 3. Reactive Data Flow

```swift
// Unidirectional data flow pattern
@MainActor
class ComponentStore<State, Action>: ObservableObject {
    @Published private(set) var state: State
    
    private let reducer: (State, Action) -> State
    private let middleware: [(State, Action) -> Void]
    
    init(
        initialState: State,
        reducer: @escaping (State, Action) -> State,
        middleware: [(State, Action) -> Void] = []
    ) {
        self.state = initialState
        self.reducer = reducer
        self.middleware = middleware
    }
    
    func dispatch(_ action: Action) {
        let newState = reducer(state, action)
        
        // Run middleware
        middleware.forEach { $0(state, action) }
        
        state = newState
    }
}

// Usage example
enum SessionAction {
    case createSession(ProcessType)
    case terminateSession(UUID)
    case updateOutput(UUID, String)
}

struct SessionState {
    var sessions: [TerminalSession] = []
    var selectedSession: UUID?
}

let sessionStore = ComponentStore(
    initialState: SessionState(),
    reducer: sessionReducer,
    middleware: [performanceMiddleware, loggingMiddleware]
)
```

## Implementation Checklist

### Foundation Components
- [ ] Material system implementation
- [ ] Animation framework
- [ ] Performance monitoring
- [ ] Accessibility support

### Layout System
- [ ] Responsive containers
- [ ] Three-panel layout
- [ ] Resize handles
- [ ] Adaptive behavior

### Feature Components
- [ ] Terminal grid system
- [ ] Terminal cards
- [ ] Sidebar components
- [ ] Inspector panels

### Atomic Components
- [ ] Button system
- [ ] Text components
- [ ] Form elements
- [ ] Icons and graphics

### Performance Optimization
- [ ] Virtual scrolling
- [ ] Image optimization
- [ ] Memory management
- [ ] Lazy loading

### Testing Infrastructure
- [ ] Component unit tests
- [ ] Integration tests
- [ ] Performance benchmarks
- [ ] Accessibility testing