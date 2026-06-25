# Kithub

Kithub is a Flutter + Firebase app for lending and borrowing everyday gear with trusted people.

Current version: `1.0.1+2`

## Current scope

- Google sign-in and Firebase Auth
- Friend, group, and visibility management
- Item listing with photos, category taxonomy, address selection, and availability blocks
- Borrowing requests and lending management
- Booking calendars with pending and unavailable dates
- Profile, avatar, address book, notices, and share image export

## Tech stack

- Flutter
- Firebase Auth
- Cloud Firestore
- Firebase Storage
- Mapbox Search API via `--dart-define`

## Run locally

```sh
flutter pub get
flutter run -d chrome --dart-define=MAPBOX_ACCESS_TOKEN=your_mapbox_token
```

## Firebase

Firebase app configuration is included for the current project. Before production use, deploy the included security rules and indexes:

```sh
firebase deploy --only firestore:rules,firestore:indexes,storage
```

## Notes

- Build output, debug logs, generated local files, and personal test notes are intentionally ignored.
- Mapbox tokens are not committed; pass them at runtime with `--dart-define`.
