# Kithub

Kithub is a Flutter + Firebase app for lending and borrowing everyday gear with trusted people.

Current version: `1.0.4+5`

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

## Logo Assets

The app logo is rendered from fixed PNG assets under `assets/logo/web/`.

Required files:

- `assets/logo/web/kithub_ico.png`: icon-only logo, 256 x 256, transparent PNG, RGBA, non-interlaced.
- `assets/logo/web/kithub_cap.png`: wordmark/caption logo, 600 x 180, transparent PNG, RGBA, non-interlaced.

When regenerating the logo:

- Export as PNG with transparency preserved.
- Keep the exact filenames and paths above.
- Avoid indexed-color, CMYK, progressive/interlaced, or color-profile-heavy exports.
- Rebuild with `flutter build web`; Flutter bundles these files as `/assets/assets/logo/web/...`.
- The app uses a web-native image renderer for these logo files on Flutter Web, which avoids CanvasKit image-painting differences seen on Firebase Hosting.

## Firebase

Firebase app configuration is included for the current project. Before production use, deploy the included security rules and indexes:

```sh
firebase deploy --only firestore:rules,firestore:indexes,storage
```

## Email Notifications

Kithub queues email through the official Firebase Extension **Trigger Email from Firestore**.

Install the extension from Firebase Console and configure:

- Collection: `mail`
- SMTP provider: your chosen email provider
- Sender address: the address you want users to see

The app writes mail documents for:

- New friend requests, sent to the addressee
- Accepted friend requests, sent to the original requester
- New borrow requests, sent to the item owner
- Approved bookings, sent to the borrower
- Rejected bookings, sent to the borrower
- New issue reports, sent back to the reporter as a receipt

Email queueing is best-effort. If the extension or SMTP provider is not configured yet, the app still completes the booking or report flow.

## Notes

- Build output, debug logs, generated local files, and personal test notes are intentionally ignored.
- Mapbox tokens are not committed; pass them at runtime with `--dart-define`.
