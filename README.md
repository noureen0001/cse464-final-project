# EventNest

A simple campus event app built with Flutter, Firebase Authentication, Cloud Firestore, and Provider.

## Requirements

- Flutter stable and a configured Android or iOS development target
- A Firebase project with a billing-appropriate Cloud Firestore location
- Node.js/npm (for Firebase CLI) and FlutterFire CLI

## Configure Firebase

1. Create a project in the [Firebase console](https://console.firebase.google.com/).
2. In **Authentication → Sign-in method**, enable **Email/Password**.
3. Create a Cloud Firestore database in the project.
4. Install the Firebase CLI if needed: `npm install -g firebase-tools`, then run `firebase login`.
5. Install FlutterFire CLI: `dart pub global activate flutterfire_cli`.
6. From this project directory run `flutterfire configure`. On Windows, if the command is not on `PATH`, use `& "$env:LOCALAPPDATA\Pub\Cache\bin\flutterfire.bat" configure` in PowerShell. Select your Firebase project and target platforms; this generates `lib/firebase_options.dart`.
7. Deploy rules and indexes: `firebase deploy --only firestore:rules,firestore:indexes`. If prompted, associate this directory with the Firebase project using `firebase use --add`.
8. Run `flutter pub get`, then `flutter run` with a connected emulator/device.

## Deploy the web app

Firebase Hosting is configured to serve the Flutter release build from `build/web` and route app paths to `index.html`.

```sh
flutter build web --release
firebase deploy --only hosting
```

The current deployment is available at <https://campus-event-hub-cse464.web.app>.

`lib/firebase_options.dart` now contains the public client configuration generated for the selected Firebase project. Do not commit private service-account keys.

## Run

```sh
flutter pub get
flutter run
```

The app provides registration/login, Discover search and category/date filters, agenda/list views, RSVP and waiting lists, My Events, event create/edit/cancel, organizer check-in, and profile/logout. RSVP counts and promotions use Firestore transactions. Firebase streams provide live screen updates.

## Data and indexes

The app uses `/users/{uid}`, `/users/{uid}/myEvents/{eventId}`, `/events/{eventId}`, and `/events/{eventId}/attendees/{uid}`. Waiting list positions are sequential and updated transactionally. Event capacity and total RSVP count are capped at 200 so leave/edit transactions stay within Firestore's document transaction limit for this academic-scale app. A `lastCheckInEventId` profile field records the latest organizer check-in so the rules can validate attended-count changes. The attendee composite index is described in `firestore.indexes.json`.

The provided rules require authentication and scope profiles to their owners and event management to the organizer. As with any client-side Firestore academic app, review the rules against your Firebase emulator test cases before deployment; Firestore rules cannot independently prove every multi-document invariant enforced by the client transactions.
