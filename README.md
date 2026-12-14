# GitHub DevHub — Neon Dark Flutter App

A bilingual (English/Arabic RTL) GitHub developer discovery and analytics app built with Flutter, Provider, GitHub REST API and Firebase-ready services. Neon gradients, glass cards, animated page transitions, animated statistics and responsive layouts are included.

## Included
- Email/password Firebase Authentication with sign-up and password-reset service support.
- Local demo entry so the UI and public GitHub API can be explored before Firebase credentials are added.
- GitHub user and repository lookup, typed `fromJson` models, timeout/status handling and retry UI.
- Developer bookmarks persisted locally and synchronized to Firestore when signed in.
- Profile analytics: followers/following/repositories/stars, language distribution and top repositories.
- Side-by-side developer comparison.
- Firestore real-time public lobby chat (local-only preview when Firebase is not configured).
- On-device rule-based profile insights (clearly labeled; not a generative AI service).
- PDF developer report export via the system print/share dialog.
- Firebase Storage profile-media upload service and settings screen.
- Cached last-searched profile/repositories for offline viewing after a previous successful lookup.
- Theme and language preferences persisted with SharedPreferences.
- Local notification service scaffold, FCM Cloud Function trigger, Firestore and Storage rules.
- Video-room entry UI and a separate provider setup guide; real calls require a configured provider.

## Requirements
- Flutter stable (Dart 3.4+)
- Android Studio / Android SDK or Xcode for iOS
- Firebase project for cloud functionality

## Run locally
```bash
flutter pub get
flutter run
```
The app catches Firebase initialization errors and opens in local demo mode. After a successful lookup, the last profile and fetched repositories are cached locally for offline viewing. GitHub's unauthenticated API limit is normally 60 requests/hour per public IP; a server-side token can increase the limit. Never embed a private GitHub token in a distributed app.

## Enable Firebase
1. Create a Firebase project and register Android app using application ID `com.example.github_devhub` (or change the Android application ID to your chosen one).
2. Run `dart pub global activate flutterfire_cli` then `flutterfire configure`.
3. Keep the generated `lib/firebase_options.dart` and update `main.dart` to call `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)` if you choose generated options. Alternatively configure native platform files and keep the current initialization.
4. Enable Email/Password in Firebase Authentication.
5. Create Firestore database and deploy `firestore.rules`.
6. Enable Storage and deploy `storage.rules`.
7. Deploy Cloud Functions from `functions/` using Firebase CLI. Billing/plan requirements may apply to Cloud Functions, Storage and FCM features.
8. Add FCM Android notification permission/channel handling and upload device tokens to `users/{uid}/devices/{deviceId}` from an authenticated device-registration flow before expecting push notifications.

## Important external integrations
- **Video calling:** not connected to a provider yet. Follow `docs/VIDEO_CALLING_SETUP.md`; provider credentials and a trusted token endpoint are required.
- **Generative AI:** current insights are rule-based and on-device. Follow `docs/AI_INSIGHTS.md` for a secure backend integration path.
- **FCM:** Cloud Function trigger is included; device-token registration and recipient membership management must be connected to your product flow before end-to-end notifications work.
- **Firebase Storage:** security rules are included; media upload UI/flows are not enabled in this baseline.

## Architecture
```text
lib/
  models/       strongly typed GitHub user and repository models
  providers/    Provider state and preferences
  screens/      auth, discover, profile, compare, bookmarks, chat, insights, video room
  services/     GitHub, Firebase, PDF reports, notifications
  theme/        dark/light neon theme
  widgets/      reusable glass/neon components
functions/      FCM message trigger
firestore.rules / storage.rules
```

## Tests and validation
Run `flutter analyze` and `flutter test`. Verify:
- Existing username, unknown username, empty input, offline/timeout and GitHub rate limit.
- Bookmark add/remove with and without Firebase.
- Sign-up/sign-in and Firestore access after Firebase setup.
- Chat on two signed-in devices after room membership and device tokens are configured.
- PDF export on Android/iOS.
- RTL Arabic, English LTR, dark/light and narrow-screen layouts.

See `docs/PROJECT_REPORT.md` for the technical report draft and `docs/DEMO_SCRIPT.md` for a five-minute presentation plan.
