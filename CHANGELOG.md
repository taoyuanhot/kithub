# Changelog

## 1.0.5+6 - 2026-08-02

- Froze email notifications until Kithub has a verified sender domain.
- Removed Firebase Functions from deploy configuration so normal deploys do not publish email triggers.
- Removed client-side Firebase Extension mail queueing from app services and Firestore rules.
- Documented that friendships, bookings, notices, and reports should continue without email delivery.

## 1.0.4+5 - 2026-08-02

- Added Firebase Trigger Email extension support through a `mail` Firestore queue.
- Queued email notifications for borrow requests, booking approvals, and submitted issue reports.
- Added client-side Firestore rules for creating allowed Kithub email queue documents.
- Documented the Firebase Email Extension setup in README.

## 1.0.3+4 - 2026-08-02

- Added report issue attachment support with multi-photo selection and Firebase Storage uploads.
- Added `isReplied` and `isFixed` flags to new `report_issues` documents, both defaulting to `false`.
- Bumped the visible web version to `v1.0.3+4`.

## 1.0.2+3 - 2026-07-31

- Fixed Market visibility so public items are readable and shown to signed-in users who are not friends with the owner.
- Fixed in-app Kithub logo rendering for Firebase Hosting web builds by using bundled web logo assets consistently.
- Documented the required logo asset layout and generation notes in README.
- Refined share catalog PNG export with a cleaner black, white, and grey product-catalog layout.
- Added share export progress and clearer failure messaging for image/CORS issues.
- Improved share catalog sizing so the item count badge and selected gear rows have enough breathing room.
- Updated item detail visibility display to prefer readable group and user names over raw IDs.
- Polished form textarea styling and spacing across booking requests, item editing, profile editing, and reports.

## 1.0.1+2 - 2026-06-25

- Added Firebase Hosting configuration for Flutter web deployment.
- Updated web favicon and PWA icons to Kithub branding.
- Added no-cache headers for web entry files, logo assets, and Flutter service worker.
- Added startup cleanup for old Flutter web service workers and caches.
- Added web-optimized logo assets to avoid missing logos in Firebase Hosting release builds.
- Switched web logo rendering to browser-native image loading with a fallback.
- Restored rounded grey section backgrounds and unified page spacing/typography.
- Added app version display to report buttons.
- Added app version metadata to issue report payloads and upload preview.

## 1.0.0+1 - 2026-06-24

- Initial Flutter + Firebase Kithub app version.
- Google and guest authentication.
- Friend, group, item, booking, profile, address, notice, and report flows.
