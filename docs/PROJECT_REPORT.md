# GitHub DevHub — Technical Project Report

**Course:** Mobile Programming (Flutter & Dart)  
**Institution:** Alexandria National University — Faculty of Computer and Information  
**Project:** GitHub DevHub  
**Student:** [Add student name and ID]

## 1. Overview
GitHub DevHub is a bilingual Flutter application for discovering public GitHub developers, inspecting public profile statistics, comparing developers and saving profiles. It uses the GitHub REST API as its live external data source and Firebase services for account and cloud collaboration features.

## 2. Implemented features
- Authentication screen with Firebase email/password sign-in and account creation; local demo entry is available before Firebase setup.
- Search GitHub users and fetch public repositories.
- Strongly typed Dart models with JSON parsing.
- Profile statistics, language chart and top repositories.
- Developer comparison, local/Firestore bookmarks, recent searches.
- Real-time Firestore lobby chat when configured; local preview fallback otherwise.
- Rule-based on-device insights and PDF export.
- English/Arabic direction switching, dark/light themes, responsive cards and animated transitions.
- Firestore/Storage security-rule templates and a Cloud Function notification trigger.

## 3. Application flow
The user enters through authentication or demo preview, searches a GitHub username, opens the profile analysis, and can save the developer, compare the profile, inspect insights or export a PDF report. Bottom navigation provides Discover, Saved, Compare and Chat.

## 4. Architecture
The code is organized into `models`, `services`, `providers`, `screens`, `theme` and `widgets`. Provider exposes app state to screens. `GithubService` performs HTTP calls and maps JSON into typed models. `FirebaseService` encapsulates Auth, Firestore bookmarks and chat streams. SharedPreferences stores theme, language and local bookmarks.

## 5. API and error handling
The app uses `GET /users/{username}` and `GET /users/{username}/repos`. It handles invalid usernames (404), rate limiting (403), other HTTP errors, timeouts and network failures, with a Retry action in the search UI. GitHub's unauthenticated request quota is limited; production deployments should use a trusted backend for authenticated API access.

Language proportions are calculated from the language labels on the fetched repositories. For exact per-language byte counts, the GitHub repository languages endpoint should be queried for each repository; this baseline intentionally labels its calculation as repository-count distribution.

## 6. Firebase
Firebase Authentication provides email/password accounts. Firestore stores user-scoped bookmarks and chat messages. Security rules restrict bookmark/device access to the owner and require authenticated message authorship. A Cloud Function trigger demonstrates FCM delivery to registered recipient device tokens. Firebase Storage rules are provided for user-owned media paths.

## 7. Bonus features and integration status
- Compare Mode: implemented using live GitHub profile data.
- Real-time Chat: Firestore stream/send implemented; requires Firebase and room membership setup.
- Push Notifications: Cloud Function trigger included; token registration and recipient management remain configuration/integration steps.
- Advanced Firebase: rules and Cloud Function included.
- Offline Mode: local preferences/bookmarks and demo chat preview; full Firestore offline mutation synchronization is not claimed.
- AI Insights: on-device deterministic insights; generative AI provider is not connected.
- Video Calling: setup screen and provider integration guide; real calls are not connected.
- PDF Export: report generation and print/share flow implemented.
- Dark/Light and animations: implemented.

## 8. Testing plan and results to record
Run `flutter analyze`, `flutter test`, then verify the cases below on an emulator and physical device. Record actual device/OS and outcomes before submission.

| Test | Expected result | Actual result |
|---|---|---|
| Search known user | Profile and repos load | [Record] |
| Search unknown user | Friendly not-found + Retry | [Record] |
| Empty username | Validation message | [Record] |
| Offline / timeout | Network error + Retry | [Record] |
| GitHub rate limit | Rate-limit message | [Record] |
| Bookmark add/remove | Persists locally; syncs when Firebase is on | [Record] |
| Compare two users | Side-by-side statistics | [Record] |
| Chat with Firebase | New message streams to other clients | [Record] |
| PDF export | Native print/share sheet opens | [Record] |
| Arabic and themes | RTL and theme changes apply | [Record] |

## 9. Limitations
A Firebase project and platform configuration are required for cloud features. Push notifications require device token registration and recipient membership. Video calling requires a third-party media/signaling service and TURN credentials. Generative AI requires a secure backend and provider key. These integrations must be configured and tested before claiming end-to-end operation.

## 10. Conclusion
GitHub DevHub demonstrates a modular Flutter architecture, live REST API integration, typed JSON parsing, Provider state management, responsive UI, Firebase-ready cloud features and practical developer analytics. The project is designed to be extended with configured cloud and media providers.


## 11. Offline cache behavior
After a successful GitHub profile lookup, the profile and fetched repository list are cached in SharedPreferences. If a later lookup fails because of network/API access, the app attempts to restore the matching cached profile and labels it as offline cached data. This cache is device-local and is not a full Firestore offline synchronization engine.
