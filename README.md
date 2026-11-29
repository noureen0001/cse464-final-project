# EventNest

EventNest is a Flutter application for discovering and managing campus events. It uses Firebase Authentication for accounts, Cloud Firestore for event and attendee data, Provider for app state, and Firebase Hosting for its web deployment.

**Live web app:** <https://campus-event-hub-cse464.web.app>  
**Firebase project:** `campus-event-hub-cse464`

## Features

- Email and password registration, login, and logout.
- Live event discovery with search, category and time filters, and list or calendar-style agenda views.
- Event detail pages with availability and RSVP actions.
- RSVP and waiting-list management, including transactional promotion when a place opens.
- A personal My Events view for registered and attended events.
- Event creation, editing, and cancellation for organizers.
- Organizer attendee lists and check-in controls.
- Profile information and attendance count.
- Responsive Material 3 interface using a shared theme and Inter typography.

## Technology

| Area | Implementation |
| --- | --- |
| App | Flutter / Dart |
| Authentication | Firebase Authentication (Email/Password) |
| Database | Cloud Firestore |
| State and live updates | Provider, Firestore streams |
| Web hosting | Firebase Hosting |
| Web routing | Hosting rewrite to `index.html` |

## Project layout

```text
lib/
  main.dart                    Screens, navigation, and app entry point
  firebase_options.dart        Generated Firebase client configuration
  models/models.dart            Event and attendee data models
  providers/providers.dart      Authentication, discovery, RSVP, organizer state
  services/firebase_service.dart Firebase operations and transactions
  theme/                        Shared colors and Material theme
  widgets/app_widgets.dart      Reusable presentation components
android/                        Android app and generated Firebase config
firestore.rules                 Firestore access rules
firestore.indexes.json          Firestore composite indexes
firebase.json                   Firebase Hosting and Firestore CLI configuration
.firebaserc                     Firebase project alias
web/                            Flutter web shell and icons
test/                           Flutter widget tests
```

## Requirements

- Flutter SDK on the stable channel with Dart SDK `>=3.4.0 <4.0.0`.
- Android Studio/Android SDK for Android development, or Xcode on macOS for iOS development.
- A Firebase project with Authentication and Cloud Firestore enabled.
- Node.js/npm for Firebase CLI installation and Firebase deployment.
- Dart/Flutter on `PATH`. On Windows, add the Dart Pub cache `bin` directory to `PATH` if you want to run the `flutterfire` executable directly.

## Local setup

### 1. Get the source and dependencies

Open a terminal in the project root (the directory containing `pubspec.yaml`):

```powershell
flutter doctor
flutter pub get
```

`flutter doctor` reports missing SDKs and platform tooling. `flutter pub get` resolves the packages declared by the project and writes/updates `pubspec.lock`.

### 2. Configure Firebase

The repository is associated with the Firebase project `campus-event-hub-cse464`. To connect your own Firebase project, create it in the [Firebase console](https://console.firebase.google.com/), enable **Authentication → Email/Password**, and create a Cloud Firestore database.

Install and sign into the Firebase CLI, then install FlutterFire CLI:

```powershell
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
```

The `dart` command above installs FlutterFire CLI for the current user. Configure the app from the project root:

```powershell
flutterfire configure
```

Select your Firebase project and the platforms you intend to run. FlutterFire generates `lib/firebase_options.dart` and platform-specific configuration such as `android/app/google-services.json`. If `flutterfire` is not on `PATH` in Windows PowerShell, invoke it directly:

```powershell
& "$env:LOCALAPPDATA\Pub\Cache\bin\flutterfire.bat" configure
```

If using this repository's existing Firebase project, `firebase.json` and `.firebaserc` already identify it. Confirm or select the project alias before deploying:

```powershell
firebase use
firebase use --add
```

`firebase use --add` is for associating a project and creating an alias; select `campus-event-hub-cse464` and the existing `eventnest` alias when appropriate. `firebase use eventnest` switches the current CLI directory to that alias. Do not add a second alias unless needed.

### 3. Deploy Firestore rules and indexes

```powershell
firebase deploy --only firestore:rules,firestore:indexes
```

This publishes `firestore.rules` and `firestore.indexes.json`. Wait for the composite index to finish building before relying on queries that need it. Rules and indexes are deployed separately from the app bundle.

### 4. Run the app

List available devices, then run on a selected device or browser:

```powershell
flutter devices
flutter run
flutter run -d chrome
flutter run -d edge
```

`flutter run` starts a debug session with hot reload. Use a device ID from `flutter devices` with `flutter run -d <device-id>` when there are multiple targets. Firebase must be configured for the chosen platform.

## Firebase data model

The app uses the following Firestore paths:

| Path | Purpose |
| --- | --- |
| `/users/{uid}` | User profile and attendance-related profile fields |
| `/users/{uid}/myEvents/{eventId}` | User's denormalized event registration/attendance record |
| `/events/{eventId}` | Event details, organizer, schedule, capacity, and counts |
| `/events/{eventId}/attendees/{uid}` | Per-event attendee state and waiting-list position |

RSVP, leaving, waiting-list promotion, capacity adjustments, cancellation, and check-in use Firestore transactions or batches in `firebase_service.dart`. Event capacity and total RSVP count are limited to 200 by the current transaction strategy. The attendee index supports queries by `state` and `waitPosition`; its definition is in `firestore.indexes.json`.

The Firestore rules require authentication, restrict profile access to the owner, and scope organizer operations to the event organizer. Review `firestore.rules` and test authorization behavior in a Firebase Emulator or a separate test project before adapting the rules for a production deployment. Rules enforce access boundaries; they do not independently guarantee every multi-document consistency invariant maintained by the app's transaction code.

## Development commands

Run these from the project root:

| Command | Purpose |
| --- | --- |
| `flutter pub get` | Install/resolve Dart and Flutter dependencies from `pubspec.yaml`. |
| `flutter pub outdated` | Show dependencies that have newer versions and whether constraints allow them. |
| `dart format lib test` | Format application and test Dart files. |
| `flutter analyze` | Run Dart/Flutter static analysis and lint checks. |
| `flutter test` | Run the widget/unit tests in `test/`. The current test verifies the unconfigured Firebase setup screen. |
| `flutter devices` | List connected devices and available desktop/browser targets. |
| `flutter run` | Launch a debug build on the selected default device. |
| `flutter run -d chrome` | Launch the debug web app in Chrome. |
| `flutter build apk --release` | Build a signed-configurable Android release APK (release signing must be configured for publishing). |
| `flutter build appbundle --release` | Build an Android App Bundle for Play Console distribution (release signing must be configured). |
| `flutter build web --release` | Compile an optimized web version into `build/web`. |

## Firebase Hosting deployment

Build the web application and deploy the generated files:

```powershell
flutter build web --release
firebase deploy --only hosting
```

The Hosting configuration in `firebase.json` serves `build/web` and rewrites app routes to `index.html`. The Firebase CLI publishes the current contents of that directory. Rebuild after code changes before deploying. To deploy both Firestore configuration and Hosting in one operation, use:

```powershell
firebase deploy
```

Use the narrower `--only` options when you intend to deploy only Hosting or only Firestore rules/indexes. The current production URL is <https://campus-event-hub-cse464.web.app>.

## Other useful commands

| Command | Purpose |
| --- | --- |
| `npm install -g firebase-tools` | Install or update the Firebase command-line tool globally with npm. |
| `firebase --version` | Display the installed Firebase CLI version. |
| `firebase login` | Authenticate the Firebase CLI with a Google account. |
| `firebase projects:list` | List Firebase projects available to the signed-in account. |
| `firebase use` | Show the Firebase project currently selected for this directory. |
| `firebase use --add` | Associate a Firebase project and save a local alias in `.firebaserc`. |
| `firebase use eventnest` | Select the configured `eventnest` alias for subsequent Firebase CLI commands. |
| `dart pub global activate flutterfire_cli` | Install/update FlutterFire CLI for generating platform Firebase configuration. |
| `flutterfire configure` | Generate/update Firebase client configuration for selected app platforms. |
| `firebase deploy --only firestore:rules,firestore:indexes` | Publish Firestore security rules and composite indexes. |
| `firebase deploy --only hosting` | Publish the existing `build/web` output to Firebase Hosting. |
| `firebase deploy` | Deploy all configured Firebase resources in `firebase.json`. |

## Troubleshooting

- **`flutterfire` is not recognized on Windows:** add `%LOCALAPPDATA%\Pub\Cache\bin` to the user `PATH`, reopen the terminal, or use the direct PowerShell invocation shown above.
- **Firebase setup screen appears at startup:** regenerate the Firebase configuration with `flutterfire configure` for the target platform, then rebuild/run the app.
- **Firebase permission denied:** verify the signed-in account, selected Firebase project, deployed Firestore rules, and whether the current user is the event organizer for organizer actions.
- **A Firestore query asks for an index:** deploy `firestore.indexes.json` with `firebase deploy --only firestore:indexes` and wait until the index status is enabled.
- **Hosting does not show recent changes:** run `flutter build web --release` before `firebase deploy --only hosting`, then reload the site without a stale browser cache.

## Configuration and security notes

`lib/firebase_options.dart` and the client-side Firebase configuration identify the Firebase project; they are not substitutes for security rules. Never commit Firebase Admin SDK service-account keys, private signing keys, or other server credentials. Keep Firestore rules restrictive and deploy them intentionally. Configure release signing separately before distributing Android builds.

## License

No license file is currently included. Add a `LICENSE` file before distributing this project under an open-source license.


