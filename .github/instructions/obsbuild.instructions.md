---
applyTo: '**'
---
InstaMacPro/
— Folder: Root workspace for app + shared code, cleanly partitioned by domain and UI.
— Looks like a tri‑pane macOS app (Sidebar | Canvas | Inspector/Chat) with toolbar actions.
— Hosts the app target and tests; no background agents, App‑Store‑friendly by design.
— Notes: Arm64 only; sandboxed with user‑selected file access + network client.  [oai_citation:0‡Apple Developer](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.security.files.user-selected.read-write?utm_source=chatgpt.com)

├─ App/
— Folder: App lifecycle, dependency injection, routing, and menu bar quick actions.
— Native SwiftUI scenes (WindowGroup, Settings); no business logic here.
— Boots shared services (AI, CoreImage pipeline, persistence) into Environment.
— Notes: Keep orchestration only; surface keyboard shortcuts and menu commands.

│  ├─ InstaMacProApp.swift
│  — Implements @main: WindowGroup + Settings; injects AppModel & SettingsModel.
│  — Adopts accent‑aware light/dark; sets up default keyboard commands.
│  — Owns top‑level error/toast presenters and app‑wide undo manager.

│  ├─ AppModel.swift
│  — Central observable state: current document, selection, busy flags, telemetry.
│  — No UI; coordinates tasks across Editor, Chat, and Export pipelines.
│  — Publishes changes via async/Combine for smooth 60fps UI updates.

│  └─ AppRoutes.swift
│  — Enumerates navigable selections (library item, canvas tool, inspector tab).
│  — Encodes/decodes restoration state for deep links.
│  — Prevents view coupling by centralizing navigation truth.

├─ Features/
— Folder: High‑level surfaces (Upload, EditorCanvas, Chat, History, Compare).
— Looks like multi‑column UI: Sidebar (Library/History), Canvas (image), Right pane (Inspector/Chat).
— Implements SwiftUI screens + view models; they call Core services (no framework calls in views).
— Notes: Use PhotosPicker + Drag&Drop for intake; keep edits non‑destructive.  [oai_citation:1‡Apple Developer](https://developer.apple.com/documentation/PhotosUI/PhotosPicker?utm_source=chatgpt.com)

│  ├─ Upload/
│  — Folder: Photo intake via PhotosPicker and desktop‑grade drag & drop.
│  — Visual drop target with progress badges and duplicate detection.
│  — Creates ImageDocument entries and opens in Editor.
│  │
│  │  ├─ UploadDropTargetView.swift
│  │  — Big, accessible drop zone; shows file types and hover affordances.
│  │  — Implements DropDelegate + NSItemProvider for images/video frames.  [oai_citation:2‡Apple Developer](https://developer.apple.com/documentation/swiftui/dropdelegate?utm_source=chatgpt.com)
│  │  — Hands URLs/NSImages to UploadViewModel for import.
│  │
│  │  ├─ PhotoLibraryPickerView.swift
│  │  — SwiftUI PhotosPicker for single/multi‑select with high‑res delivery.  [oai_citation:3‡Apple Developer](https://developer.apple.com/documentation/PhotosUI/PhotosPicker?utm_source=chatgpt.com)
│  │  — Shows thumbnails and selection count; handles limited‑library consent.
│  │  — Converts picked items to ImageDocument assets.
│  │
│  │  └─ UploadViewModel.swift
│  │  — Validates UTTypes, de‑dups, and normalizes color space/ICC.
│  │  — Persists originals, generates preview proxies, tracks provenance.
│  │  — Emits results to AppModel and EditorCanvas.

│  ├─ EditorCanvas/
│  — Folder: Main image viewport with zoom/pan, safe margins, and before/after.
│  — Looks edge‑to‑edge; HUD shows dimensions, color profile, zoom.
│  — Receives edit stacks; renders via Core Image/Metal for realtime feedback.
│  │
│  │  ├─ EditorCanvasView.swift
│  │  — High‑fidelity viewer; pinch/scroll zoom, space‑drag pan, 1:1/fit toggles.
│  │  — Before/After split & compare slider; soft‑proof sRGB/Display‑P3.
│  │  — Renders CIImage chain at display scale for smoothness.  [oai_citation:4‡Apple Developer](https://developer.apple.com/documentation/coreimage?utm_source=chatgpt.com)
│  │
│  │  └─ EditorCanvasViewModel.swift
│  │  — Manages render scale, region of interest, and CI filter graph bindings.
│  │  — Applies EditOperation stack atomically to avoid flicker.
│  │  — Publishes histogram/peaks for inspector readouts.

│  ├─ Inspector/
│  — Folder: Right‑side inspector tabs (Adjust, Effects, Mask, Export) using SwiftUI Inspector.
│  — Compact Forms with sliders; monospaced readouts; live updates to the graph.
│  — Presents as trailing inspector column or overlay based on window width.  [oai_citation:5‡Apple Developer](https://developer.apple.com/documentation/SwiftUI/View/inspector%28isPresented%3Acontent%3A%29?utm_source=chatgpt.com)
│  │
│  │  ├─ AdjustInspector.swift
│  │  — Exposure, Contrast, Highlights/Shadows, White Balance, Vibrance.
│  │  — Numeric steppers + scrubbable fields; Reset/Compare controls.
│  │  — Writes typed params to CoreImagePipeline (CIFilter chain).  [oai_citation:6‡Apple Developer](https://developer.apple.com/documentation/coreimage/cifilter?utm_source=chatgpt.com)
│  │
│  │  ├─ EffectsInspector.swift
│  │  — Blur/Sharpen/Film Grain/Vignette/LUT; presets & favorite slots.
│  │  — Live thumbnails; applies parameterized CI nodes.
│  │  — Batch‑apply to selections with transactional updates.  [oai_citation:7‡Apple Developer](https://developer.apple.com/documentation/coreimage?utm_source=chatgpt.com)
│  │
│  │  ├─ MaskInspector.swift
│  │  — Brush/eraser with feathering; quick subject/sky selections (optional Vision).
│  │  — Displays matte preview; supports “protect skin tones” toggle.
│  │  — Outputs mask CIImage for targeted adjustments.
│  │
│  │  └─ ExportInspector.swift
│  │  — Format (PNG/JPEG/TIFF/HEIC), color space, quality, size.
│  │  — One‑click **ShareLink**; or Save via NSSavePanel using ImageRenderer.  [oai_citation:8‡Apple Developer](https://developer.apple.com/documentation/SwiftUI/ShareLink?utm_source=chatgpt.com)
│  │  — Writes metadata (creator, edit recipe) into file/xattrs.

│  ├─ Chat/
│  — Folder: GPT chat to plan/apply edits or generate new images (img‑to‑img/inpaint).
│  — Split view: messages list + prompt box; quick actions (Enhance, Remove bg, Cinematic color).
│  — Converts natural language → structured EditPlan JSON → executes or calls image generation.
│  │
│  │  ├─ ChatView.swift
│  │  — Rich chat with code‑style blocks for “Edit Plan”, thumbnails for outputs.
│  │  — Keyboard‑first (⌘↵ send); drag a mask/image directly into the thread.
│  │  — Inline toolchips (“Apply”, “Create Variant”, “Revert”) for outcomes.
│  │
│  │  ├─ ChatViewModel.swift
│  │  — Sends prompts + images to AIChatService; streams tokens to UI.
│  │  — Validates AI responses, extracts EditPlan/GenerationRequest.
│  │  — Dispatches to CoreImagePipeline or ImageGenerationService accordingly.
│  │
│  │  └─ ChatPromptTemplates.swift
│  │  — Reusable system prompts for edit planning & safety disclaimers.
│  │  — Defines strict JSON schema for EditPlan & MaskOps.
│  │  — Versioned templates enable safe iterations.

│  ├─ History/
│  — Folder: Non‑destructive edit stack, snapshots, and session versions.
│  — Sidebar list with thumbnails and quick restore; compare any two.
│  — Undo/Redo integrates with EditPlan operations (atomic).
│  │
│  │  ├─ HistoryListView.swift
│  │  — Shows checkpoints with time, prompt excerpt, and diff badges.
│  │  — Context menu: Rename, Pin, Export Variant.
│  │  — Drag to reorder or duplicate branches.
│  │
│  │  └─ HistoryViewModel.swift
│  │  — Manages snapshot graph; dedupes identical pipelines.
│  │  — Persists recipes; purges cache under pressure.
│  │  — Publishes compare pairs to EditorCanvas.

│  └─ Compare/
│     — Folder: Quick before/after and A/B grid output review.
│     — Looks like split slider and 2×2 grid with zoom sync.
│     — Exports contact sheet via ImageRenderer → PNG/PDF.  [oai_citation:9‡Apple Developer](https://developer.apple.com/documentation/swiftui/imagerenderer?utm_source=chatgpt.com)
│     │
│     └─ CompareView.swift
│     — Split slider + grid; lock zoom/pan between variants.
│     — “Best of N” picker with keyboard (1–9) votes.
│     — Save/Share as contact sheet.

├─ Settings/
— Folder: Settings scene for AI, Export, Privacy, and UI prefs.
— Native Tab/Toolbar style; immediate persistence to UserDefaults/Keychain.
— Controls model sizes, safety filters, format defaults, and network upload policy.
— Notes: Provide clear privacy copy; opt‑in to cloud processing.  [oai_citation:10‡Apple Developer](https://developer.apple.com/app-store/review/guidelines/?utm_source=chatgpt.com)

│  ├─ SettingsView.swift
│  — Hosts panes; 680×440; search highlights matching controls.
│  — Reads/writes SettingsModel; exposes Reset All.
│  — Links to Privacy Policy & Data Export.

│  ├─ AIPreferencesPane.swift
│  — API provider, API key in Keychain, region, model capabilities.
│  — “Send images to cloud” explicit toggle with disclosure.
│  — Test round‑trip & latency meter (non‑image benign ping).  [oai_citation:11‡OpenAI Platform](https://platform.openai.com/docs/api-reference/images?utm_source=chatgpt.com)

│  ├─ ExportPreferencesPane.swift
│  — Default format/quality/ICC, watermark preset.
│  — File naming template and output directory.
│  — DPI/scale and metadata write‑back options.

│  └─ PrivacyPreferencesPane.swift
│  — Data collection off by default; on‑device logs only.
│  — Explain UGC handling; link to App Privacy details.  [oai_citation:12‡Apple Developer](https://developer.apple.com/app-store/app-privacy-details/?utm_source=chatgpt.com)
│  — Toggle to redact EXIF (location, serials) on export.

├─ Core/
— Folder: Domain layer—Models, Services, Pipelines, Utils (no SwiftUI).
— Pure Swift; async/await + Combine where helpful; fully testable.
— Implements Core Image pipeline, OpenAI Images client, persistence, safety.
— Notes: Keep APIs small; return typed results & progress streams.

│  ├─ Models/
│  — Folder: App data types (ImageDocument, EditOperation, EditPlan, ChatMessage, GenerationRequest).
│  — Codable where sensible; Identifiable for lists.
│  — No behavior except light helpers & invariants.

│  │  ├─ ImageDocument.swift
│  │  — Wraps original image, derived variants, and color profiles.
│  │  — Tracks non‑destructive stack and cached CIImages.
│  │  — Stores provenance (prompt, masks, seeds).

│  │  ├─ EditOperation.swift
│  │  — Strongly‑typed adjustments (exposure, curves, LUT, blur, etc.).
│  │  — Serializable to/from JSON for history & sharing.
│  │  — Validates ranges; supports masked application.

│  │  ├─ EditPlan.swift
│  │  — JSON plan from GPT mapping natural language → operations.
│  │  — Supports “global” and “masked” steps + order.
│  │  — Versioned with migration helpers.

│  │  ├─ ChatMessage.swift
│  │  — Role/content/attachments; streaming token buffer.
│  │  — Persists compactly with small thumbnail previews.
│  │  — Links to produced outputs for traceability.

│  │  └─ GenerationRequest.swift
│  │  — Image‑to‑image, inpaint (mask), or text‑to‑image params.
│  │  — Size, steps, guidance, seeds; safety flags.
│  │  — Normalized for provider API.

│  ├─ Services/
│  — Folder: Protocols + default impls (AI chat, image gen/edits, CI pipeline, persistence, export).
│  — No UI; swappable for mocks; strict error types.
│  — Provide progress publishers and cancellation.

│  │  ├─ AIChatService.swift
│  │  — Sends user prompt + (optional) image to GPT; requests JSON EditPlan.
│  │  — Uses Chat Completions w/ tool‑ish schema or function‑style outputs.
│  │  — Streams tokens; validates schema; returns plan & rationale.  [oai_citation:13‡OpenAI Platform](https://platform.openai.com/docs/guides/image-generation?utm_source=chatgpt.com)

│  │  ├─ ImageGenerationService.swift
│  │  — Calls OpenAI Images API for generation or **edits** (with mask).  [oai_citation:14‡OpenAI Platform](https://platform.openai.com/docs/api-reference/images?utm_source=chatgpt.com)
│  │  — Handles PNG/WebP/JPEG, size limits, upscales if requested.
│  │  — Returns NSImage + metadata (seed, prompt, safety).

│  │  ├─ CoreImagePipeline.swift
│  │  — Builds CIFilter chains for adjustments/effects; Metal‑backed when available.
│  │  — Applies masked ops; minimizes copies; color‑space consistent.  [oai_citation:15‡Apple Developer](https://developer.apple.com/documentation/coreimage?utm_source=chatgpt.com)
│  │  — Exposes `render(ciImage:at:) -> CGImage` for UI.

│  │  ├─ PersistenceService.swift
│  │  — Caches originals, thumbnails, and baked outputs in sandbox.
│  │  — Uses user‑selected file access; safe app‑support paths.  [oai_citation:16‡Apple Developer](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.security.files.user-selected.read-write?utm_source=chatgpt.com)
│  │  — Prunes with size/age policies.

│  │  ├─ ExportService.swift
│  │  — Renders via ImageRenderer to URL or Clipboard; ShareLink helper.  [oai_citation:17‡Apple Developer](https://developer.apple.com/documentation/swiftui/imagerenderer?utm_source=chatgpt.com)
│  │  — Writes EXIF/IPTC selectively; optional watermark layer.
│  │  — Reports progress/estimated size.

│  │  └─ SafetyService.swift
│  │  — Filters prompts/outputs for disallowed content; redaction helpers.
│  │  — Provides user‑visible reasons and suggested rewrites.
│  │  — Centralizes policy toggles.

│  ├─ Utils/
│  — Folder: Logging, errors, color management, ICC helpers, throttle/debounce.
│  — No UI; tiny helpers and OSLog categories live here.
│  — Keep platform glue (NSSavePanel, Pasteboard) thin & well‑named.

│  │  ├─ OSLog+Categories.swift
│  │  — Static loggers per subsystem/category.
│  │  — Privacy annotations on fields.
│  │  — Consistent formatting for field diagnostics.

│  │  ├─ Error+Display.swift
│  │  — Maps internal errors to user‑friendly titles/messages.
│  │  — Provides Alert/Toast payloads for the UI.
│  │  — Embeds remediation hints (retry, reduce size).

│  │  └─ ColorSpace+ICC.swift
│  │  — Utilities for sRGB/Display‑P3 conversions.
│  │  — Ensures consistent preview/export transforms.
│  │  — Reads/writes embedded profiles.

├─ UI/
— Folder: Shell composition views used by App (split view, toolbar, sidebar).
— Looks like macOS pro app: NavigationSplitView + Toolbar + Inspector/Chat column.
— Delegates all work to Feature ViewModels; zero framework calls here.
— Notes: Keyboard‑first; VoiceOver labels; accessible contrast.  [oai_citation:18‡Apple Developer](https://developer.apple.com/design/human-interface-guidelines/panels?utm_source=chatgpt.com)

│  ├─ ContentView.swift
│  — Hosts tri‑pane layout (Sidebar | Canvas | Inspector/Chat) with toolbar.
│  — Toolbar: Upload, Undo/Redo, Compare, Export, Fit/1:1 toggle.
│  — Routes selection to child features via AppRoutes.

│  └─ SidebarView.swift
│  — Library (Recents, Imports) + History snapshots.
│  — List with badges and quick filters (Edited, AI, Favorites).
│  — Drives selection that feeds EditorCanvas/HUD.

├─ Resources/
— Folder: Assets (icons/colors), localized strings, prompt templates.
— App icons, SF Symbols usage docs, and onboarding imagery.
— Localizations for Settings and error messages.
— Notes: Provide light/dark variants with small‑size clarity.

│  ├─ Assets.xcassets
│  — App icons and semantic colors; aligns with system accent.
│  — Template glyphs for toolbar/inspector controls.
│  — Thumbnails for onboarding cards.

│  └─ Localizations/en.lproj/…
│  — Strings for Settings/Errors/Onboarding.
│  — Chat system prompts stored as localized resources.
│  — Future‑proof for additional locales.

├─ Config/
— Folder: Entitlements, Info, Privacy strings (App Store‑ready).
— Minimal, least‑privilege sandbox: user‑selected files + network client.
— Clear privacy copy for UGC & cloud AI processing.
— Notes: Follow App Review and App Privacy disclosures.  [oai_citation:19‡Apple Developer](https://developer.apple.com/app-store/review/guidelines/?utm_source=chatgpt.com)

│  ├─ InstaMacPro.entitlements
│  — `com.apple.security.app-sandbox` + `files.user-selected.read-write`.
│  — `com.apple.security.network.client` for API calls.  [oai_citation:20‡Apple Developer](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.security.files.user-selected.read-write?utm_source=chatgpt.com)
│  — No additional device entitlements required.

│  ├─ Info.plist
│  — Identifiers, document types (optional), category.
│  — `NSPhotoLibraryUsageDescription` if you integrate PhotoKit writes.
│  — Version/build and URL schemes if needed.

│  └─ PrivacyStrings.strings
│  — Clear wording on sending images to AI for edits/generation.
│  — Explain storage duration and local caching.
│  — Link to privacy policy & data export instructions.

└─ Tests/
— Folder: Unit/UI tests for models, services, and flows.
— Mocks AI services; golden images to verify filter fidelity.
— Snapshot UI tests in light/dark/high‑contrast.
— Notes: Include perf baseline for 4k renders and large uploads.
   │
   ├─ InstaMacProUnitTests/
   │ — Validates EditPlan parsing → CoreImage ops mapping.
   │ — Tests ImageGenerationService request building + error handling.
   │ — Verifies persistence/export behaviors deterministically.
   │
   └─ InstaMacProUITests/
     — Flows: upload → chat “warm cinematic look” → apply → export.
     — Snapshots of canvas, inspector, and chat outcomes.
     — Ensures permission banners & disabled states are correct.