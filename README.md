# VibeStudio Mobile Demo

![Demo Video](assets/demo/whitelabel-demo.mov)

This repository is a **technical demonstration** of integrating a Flutter mobile application with the **PostPulse API**. 

> [!IMPORTANT]
> This is **not production-ready code**. It is intended to serve as a reference and estimation of the scope of work required to implement social media publishing features. There is no backend service; all integration logic is handled within the Flutter application for demo purposes.

## Core Integration Logic

The application demonstrates the full end-to-end flow of social media management through PostPulse:

### 1. Authentication (OAuth2 Client Credentials)
The app utilizes a **Client Credentials Grant** flow to interact with the PostPulse API securely.
- It fetches an M2M Access Token from `auth.post-pulse.com`.
- Tokens are cached in memory with automatic expiration tracking.

### 2. User Lifecycle
- **Provisioning**: Transparently creates or retrieves a PostPulse User UUID linked to the mobile user identity.
- **Account Connection**: Handles the OAuth flow for social platforms using custom URL schemes (`vibestudio://callback`) to ensure seamless browser-to-app redirection.

### 3. Media Management (Asynchronous Import)
To handle heavy video files (like Pexels URLs used in this demo), the app implements an asynchronous import flow:
- **Import Initiation**: Triggers a remote import from a source URL.
- **Status Polling**: Periodically checks processing status (`QUEUED`, `DOWNLOADING`, `READY`).
- **Progress Tracking**: Displays download progress via a linear progress indicator in the UI.

### 4. Publishing & Scheduling
Once media is "READY" in the PostPulse storage:
- The app constructs a `PostSchedule` object.
- It applies **platform-specific settings** (e.g., Publication Type: Reels for Instagram, Privacy Level for TikTok).
- Submits the final schedule to the `/posts` endpoint.

## Setup
1. Define your `clientId` and `clientSecret` in `lib/services/post_pulse_service.dart`.
2. Ensure you have the Flutter SDK installed (`3.19.0+`).
3. Registered URL schemes are configured in `ios/Runner/Info.plist`.

---
*For reference only. Developed by PostPulse.*
