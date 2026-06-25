# Changelog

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
