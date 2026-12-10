# Retail POS (Flutter)

Version: **2.9.22+69**

This repository builds three Android application flavors:

- `owner` — Retail POS Owner
- `admin` — Retail POS Admin
- `customer` — Retail POS Customer Display

## Requirements

- Flutter **3.47.0** (Dart 3.13.4 or compatible)
- Java 17
- Android SDK / Android build tools installed and licensed
- Android 7.0 (API 24) or newer on target devices when using the current Firebase Android SDKs

## Build locally

From the repository root:

```bash
flutter doctor -v
flutter pub get
flutter analyze --no-fatal-infos
flutter test --reporter expanded
./build_release_apks.sh
```

The script creates the three APKs in `release-apks/`. Firebase is disabled by default so the app can be built without Firebase configuration.

To enable Firebase, place a valid `google-services.json` in each of:

```text
android/app/src/owner/google-services.json
android/app/src/admin/google-services.json
android/app/src/customer/google-services.json
```

Then build with:

```bash
FIREBASE_ENABLED=true ./build_release_apks.sh
```

Do not commit signing keys or private credentials. The included release build uses Android's debug signing configuration and is intended for CI validation and sideload testing; configure a protected production signing key before Play Store distribution.

## GitHub Actions

The workflow at `.github/workflows/android-build.yml` runs on pushes and pull requests to `main` / `master`, tags beginning with `v`, and manual dispatch.

It installs Flutter 3.47.0 and Java 17, runs dependency resolution, static analysis, regression tests, then builds all three APK flavors. The APKs are published as a workflow artifact named `retail-pos-android-apks-<commit-sha>`.

Firebase is optional. To enable it in GitHub Actions:

1. Add the repository variable `FIREBASE_ENABLED` with value `true`.
2. Add repository secrets `OWNER_FIREBASE_JSON_B64`, `ADMIN_FIREBASE_JSON_B64`, and `CUSTOMER_FIREBASE_JSON_B64`. Each secret must contain the base64-encoded contents of that flavor's `google-services.json`.
3. Push or manually run the workflow.

Example encoding command (run locally; do not paste the JSON into a public issue):

```bash
base64 -w 0 android/app/src/owner/google-services.json
```

## Important production checks

The source's existing audit note (`ANALYSIS_AND_FIXES.md`) documents known functional limitations and security risks. In particular, employee passwords are still stored in plaintext in the current local model and must be migrated to a server-verified credential flow before production deployment. Firestore security rules must be reviewed against the deployed collection schema and role model. The included CI workflow does not validate live Firebase credentials, payment gateways, physical printers, Bluetooth hardware, NFC cards, or external customer displays.

The GitHub workflow can build artifacts after this folder is pushed to a GitHub repository. It cannot publish to your GitHub account from this offline workspace; use the push instructions below.

## First push to GitHub

Create an empty GitHub repository, then run:

```bash
git init
git add .
git commit -m "Prepare Retail POS 2.9.22+69 Android CI"
git branch -M main
git remote add origin https://github.com/YOUR-ACCOUNT/YOUR-REPOSITORY.git
git push -u origin main
```

Replace the remote URL with your actual repository URL. GitHub Actions will start automatically after the push.
