# SRBS International School — Full Audit Report

Date: 2026-11-08

## Validation completed

- `flutter test`: 17 tests passed.
- `flutter build appbundle --release`: passed.
- `flutter build apk --release`: passed.
- Asset audit: every referenced asset exists and every listed asset is declared.
- Route audit: literal nested shell paths are valid child routes; no unresolved top-level route was found.
- `git diff --check`: passed.
- Trip creation uses a per-bus Firestore transaction lock and the lock is released when a trip ends.
- App lock is loaded globally and supports device authentication or biometric mode.
- Notifications initialize FCM permission, foreground local notifications, token registration, refresh handling, and logout token removal.

## Fixes made during this audit

1. Library `audioUrl` is now optional in Firestore rules, so readable-only books can be published.
2. Stale Dress Shop Firestore rules were removed because the Dress Shop module was removed.
3. The Android home-widget label was changed from the old product name to `SRBS International School`.
4. Remaining platform error text was updated to the current school name.

## Analyzer result

The analyzer exits non-zero because the project currently has 784 lint/info findings, mostly `require_trailing_commas`, `prefer_const_constructors`, and similar style rules. No Dart compile error was reported. These findings do not block APK/AAB compilation, but should be cleaned in a dedicated formatting pass.

## External checks still requiring project credentials/tools

- Firestore rules emulator validation was not available because Firebase CLI is not installed in this sandbox.
- Actual Firebase permission behavior requires a deployed Firebase project and test accounts for admin, teacher, driver, and student roles.
- Runtime map, FCM delivery, biometric prompts, screen recording, and background location require physical-device testing.
- Play Store upload still requires a private release keystore and Play Console configuration.
- iOS requires macOS/Xcode, Apple signing, and Firebase iOS registration.
- Windows requires Windows/Visual Studio and desktop-specific adaptations.
