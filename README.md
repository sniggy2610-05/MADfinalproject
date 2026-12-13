# FlowState — Firebase integration (Lakshmi Mokshagna Annam)

## Status
**Implementation starter; NOT deployed or verified against a live Firebase project.** The supplied repository was empty as viewed Dec 12, 2026. This bundle is intentionally standalone and should be added on a new branch after coordination with teammates. No credentials or Firebase project IDs are included. Flutter SDK is not installed in the author's environment, so `flutter analyze` and runtime tests could not be executed.

## Requirements mapped

| Screenshot item | Implementation | Live evidence still needed |
|---|---|---|
| 1 Authentication | Email/password sign in, create, reset + Google Sign-in | Enable providers, Android SHA signatures, iOS client setup, demonstrate role rules |
| 2 Firestore | Per-user tasks and focus sessions; real-time streams; CRUD; composite indexes/rules | Deploy rules/indexes, prove live updates and denied cross-user access |
| 3 Storage | Image picker upload UI, progress indicator, image preview and private Storage rules | Demo upload/download on a configured Firebase project |
| 4 Cloud Messaging | Permission, device token storage, completion push, in-app notifications | Configure platform credentials, foreground presentation/deep links, device test |
| 5 Cloud Functions | Two Firestore-triggered functions: task created and completed | Deploy functions, inspect logs; requires billing for deployment in many projects |
| 6 Remote Config | focus_enabled, focus_theme, focus_length; fetch and live refresh | Publish two variants in console, demonstrate toggle |
| 7 Analytics | Sign-in, task, focus and demo custom events | Show DebugView + actual funnel in console |
| 8 Crashlytics | Global Flutter error hook and deliberate debug-only crash action | Configure native apps, force debug crash and verify symbolicated console record |
| 9 App Check (stretch) | Not implemented | Optional; set up attestation for Android/iOS/web |
| 10 Featured AI | Local explainable focus suggestion with baseline and overrides | Gather real evaluation cases, demo counterexample and usability |

**Important:** This is not 10/10 finished. The starter covers most app code paths, but the items above require configuration, platform setup, integration, and live demonstrations. Do not mark services complete based on this bundle alone.

## Required setup

1. Get approval from the instructor to use Firestore/Storage. The proposal PDF explicitly prohibits cloud-based app storage and instead requires SQLite/SharedPreferences. The Firebase checklist contradicts that. If the rule still applies, use SQLite for authoritative task/session storage and Firestore only for instructor-approved demonstration data.
2. Install Flutter stable, Dart, Node.js 22, Firebase CLI and FlutterFire CLI.
3. Create a Firebase project. Choose **Android and/or iOS** as target; Flutter's `Crashlytics` and mobile FCM require native platform configuration. Download any Google services files through the console; never commit private admin keys.
4. Initialize this app as a Flutter project (or place its `lib`, `pubspec.yaml` and Firebase files into the team's existing Flutter app). From the package root run `flutter create . --platforms android,ios`, `flutter pub get`, `dart pub global activate flutterfire_cli`, `flutterfire configure` to generate `lib/firebase_options.dart`.
5. In Firebase Authentication > Sign-in method enable Email/Password and Google. For Google login, add Android debug/release SHA-1 and SHA-256 fingerprints and properly configure iOS URL schemes and bundle IDs.
6. In Firebase console create Firestore database, default Storage bucket, and register platform apps. Choose safe test rules, then deploy the rules provided here: `firebase login`, `firebase use --add`, `firebase deploy --only firestore,storage`.
7. Cloud Functions: `cd functions && npm install && npm run lint && cd .. && firebase deploy --only functions`. Verify that the Firebase project is on a plan that permits required services and install permissions are available.
8. In Remote Config create `focus_enabled` (boolean), `focus_theme` (string), `focus_length` (number). Publish a change and tap **Fetch updated settings** in the demo app.
9. Turn on Analytics and Crashlytics for your Firebase platform apps; wire up platform dSYM / ProGuard mapping where appropriate. Use DebugView for custom events. Wait until a deliberate debug crash appears in the console and show the crash report with symbols. **Never crash an end-user production build to demo.**
10. Test FCM on a real device and configure Android 13+ notification runtime permission, APNs for iOS, and foreground/background click handling. An in-app notification is written by Cloud Functions but mobile push must be verified separately.
11. Integrate the Storage upload UI is provided in task details. Verify JPEG/PNG/WebP selection and permission behavior on the intended device. Image Picker platform permission and native app setup may be required.
12. Review the team’s existing app, add navigation/deep links, offline/local data requirements, and perform `flutter analyze`, `flutter test`, `flutter run` on both platforms before merge.

## Architecture and privacy

- Firestore hierarchy: `/users/{uid}/tasks/{taskId}`, `/sessions/{sessionId}`, `/devices/{deviceId}`, `/notifications/{notificationId}`.
- Storage: `/users/{uid}/task_photos/{uuid}.jpg`; files restricted to the owner, mime types and 5 MB.
- Triggered Cloud Functions use Admin SDK to create in-app alerts and send push notifications. Client writes to notification collection are rejected.
- Client-side rule helper provides explainability; does not claim use of a trained model or generative model.
- Firestore's SDK offline cache may work on mobile, but **it does not meet** a strict SQLite/SharedPreferences-only requirement or replace comprehensive restart/offline acceptance testing.
- Do not commit `serviceAccountKey.json`, `.env`, credentials, APNs keys or Firebase admin credentials. Firebase client configuration IDs in `firebase_options.dart` are public identifiers, but still review project policy before committing.

## Evaluation plan for Featured AI Logic

Inputs: task time estimate (minutes; 1–480), energy (1–5), number of completed tasks (integer >= 0). Baseline: suggest 25 minutes to everybody. Rules: low energy -> 15, medium -> 25, high -> 40; reduce by five minutes after four completed tasks; cap by estimated task time. Explanations are shown and the user can override via slider. Method label: **Local rules v1**, not trained AI.

Five test types: low-energy user, mid-energy baseline, high-energy user, very short task, fatigue after many completed tasks. Counterexample: a low-energy student with an urgent hard deadline may want a longer session; override must allow it. Alternative considered: ML prediction from session history; rejected because cold-start data is insufficient and privacy/complexity are disproportionate for a course demo. Evaluate suggestion relevance with five scripted cases and a small usability sample; record chosen overrides and reasons. Compare against constant 25-minute baseline by usefulness ratings, not unsupported claims of objective AI accuracy.

## Acceptance checklist for team demo

- [ ] Reproduce email registration, Google OAuth login, password-reset email and per-user security rule denial
- [ ] Add/edit/delete tasks and sessions, show live Firestore console updates, confirm compound query index
- [ ] Upload a photo with visible percentage and retrieve on another launch; reject disallowed media
- [ ] Complete a task; verify **both** onTaskCompleted function logs and actual device push
- [ ] Create a task; verify onTaskCreated function logs and in-app notification
- [ ] Publish Remote Config change then refresh without rebuilding app
- [ ] Send Analytics custom events; show configured funnel in Analytics console
- [ ] Force a **debug** test crash; verify captured and symbolicated Crashlytics event
- [ ] Explain rule-based AI recommendation, compare with baseline, demonstrate override and counterexample
- [ ] Test signed-out, offline, restart, empty state, validation errors, and user-data separation

## GitHub integration

Do not force-push or overwrite teammates' work. Create a feature branch `feature/lakshmi-firebase-integration`, copy only relevant files, run checks, open a pull request against `main`, obtain team review, and merge. This package has NOT been pushed to GitHub.

## Changes in locally reviewed revision

- Added an image picker, storage upload progress and photo preview to task details.
- Added validation for supported image format and maximum 5 MB size before upload.
- Restricted in-app notifications so users can only toggle their own `read` flag.
- Restricted client writes to the unused parent user document; added immutable creation timestamps and per-user task references in rules.
- Limited FCM sends to batches of 500 and cleaned up invalid tokens.
- Added session-update API for edit operations. A complete edit-screen UI and device push/navigation tests are still needed.
- Repository access was checked with `Moksha2609`: read allowed, push denied. Owner must grant write access before commits or PR creation.
