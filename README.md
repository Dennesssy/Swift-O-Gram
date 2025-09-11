# Swift-O-Gram

A macOS Instagram client built with SwiftUI.

## Overview

Swift-O-Gram is a macOS application that implements a simplified version of Instagram's core functionality. It demonstrates how to build a social media application using SwiftUI with a focus on macOS platform conventions.

## Features

### Implemented Features
- User authentication (simulated)
- Feed view with posts
- Post creation with image selection
- Like functionality
- Comment system
- Profile view
- Basic search and filtering
- Image export functionality
- Basic persistence

### UI Components
- Tab-based navigation (Feed, Create, Profile)
- Post cards with image display
- User avatars
- Searchable feed with filtering options
- Settings panel with AI and Instagram configuration

## Technical Architecture

### Core Components
- `AppState`: Central state management using ObservableObject
- `ContentView`: Main view structure
- `Views.swift`: UI components and views
- `Models.swift`: Data models (User, Post, Comment)

### Services
- `InstagramService`: Interface for Instagram integration (stub implementation)
- `ExportService`: Image export functionality
- `AIChatService`: AI features (stub implementation)
- `ImageGenerationService`: Image generation (stub implementation)

### Data Models
- `User`: User information
- `Post`: Social media post with image and metadata
- `Comment`: Comments on posts

## Project Structure

```
Swift-O-Gram/
├── App/                 # App-level components
├── Core/                # Services and utilities
│   ├── Services/        # Various service implementations
│   └── Utils/           # Utility functions
├── Features/            # Feature-specific code
├── Settings/            # Settings views
└── UI/                  # UI components (empty in current implementation)
```

## Current Limitations

This is a simplified prototype and lacks many features of a full Instagram client. See [instagram-audit.md](Documentation/instagram-audit.md) for a detailed comparison with actual Instagram functionality.

## Requirements

- macOS 12.0 or later
- Xcode 13.0 or later

## Getting Started

1. Clone the repository
2. Open `Swift-O-Gram.xcodeproj` in Xcode
3. Build and run the project

## Contributing

This project serves as a learning example for SwiftUI development. Contributions to improve the implementation or add features are welcome.

## License

This project is available as a learning example for SwiftUI development.

## Instagram OAuth (Server-Assisted)

Swift-O-Gram implements a production-style, server-assisted OAuth flow for Instagram Graph API publishing.

### Flow Summary
1. User clicks **Sign In** in Instagram Preferences.
2. App launches `ASWebAuthenticationSession` to the local or deployed auth server `/auth/start` endpoint.
3. Server redirects user to Facebook/Instagram OAuth dialog with required scopes.
4. After approval, Facebook redirects back to the server `/auth/callback`.
5. Server exchanges the authorization `code` for a short-lived token, upgrades to a long-lived token, fetches the Instagram Business Account ID, and issues a one-time OTP.
6. Server redirects to custom URL scheme: `swiftogram://auth-complete?ot=OTP&state=STATE`.
7. App receives callback, calls `/auth/token?ot=OTP`, stores the `access_token` in Keychain and Business ID in `UserDefaults`.

### Local Auth Server
Path: `tools/instagram-auth-server/`

Run locally:
```bash
cd tools/instagram-auth-server
npm install
APP_ID=YOUR_APP_ID APP_SECRET=YOUR_APP_SECRET npm start
```

Environment variables:
```
PORT=3000
APP_ID=123456789012345
APP_SECRET=xxxx
REDIRECT_URI=http://localhost:3000/auth/callback
SCOPES=instagram_basic,instagram_content_publish,pages_show_list,pages_read_engagement
GRAPH_VERSION=v20.0
```

### Custom URL Scheme
The app registers the `swiftogram` scheme (see `Config/URLSchemes.plist`). Ensure Xcode project includes this plist or manually add **URL Types** in target settings with `swiftogram`.

### Security Notes
- Client never stores `APP_SECRET`.
- Single-use OTP prevents tokens appearing directly in the redirect URL.
- Replace in-memory OTP/state stores with Redis or other secure storage for production.
- Use HTTPS in production and add rate limiting, CSRF persistence, and logging.

### Required Facebook/Instagram Permissions
`instagram_basic`, `instagram_content_publish`, `pages_show_list`, `pages_read_engagement` (adjust based on actual needs). App Review is required for publish scopes.

### Token Refresh
Long-lived tokens (~60 days) can be refreshed server-side via the `fb_exchange_token` flow before expiry. Automate rotation and update the user's stored token via a secure channel.

### Failure Handling
- Network errors surface as user notifications.
- State/OTP mismatch triggers a safe failure; user can retry.
- Add exponential backoff and more granular error parsing for production.

### Next Enhancements (Optional)
- Redis-backed OTP and state store
- Scheduled token refresh service
- Multi-account management UI
- Post scheduling & draft support
- Insights dashboard using the Graph API

