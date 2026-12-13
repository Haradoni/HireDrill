# HireDrill

[Bahasa Indonesia](README.md) · **English**

<div align="center">
  <img src="assets/branding/readme-banner.png" alt="HireDrill — Offline practice for recruitment tests" width="100%" />
</div>

HireDrill is a free, open-source Android app for practicing employment aptitude tests. It offers 20 types of exercises in Indonesian, with answer review and progress tracking.

Kindly support this project on [![Trakteer](https://img.shields.io/badge/Trakteer-D32F2F?style=for-the-badge)](https://trakteer.id/haradoni/support)

## Download for Android

[![Download HireDrill for Android](https://img.shields.io/badge/Download_HireDrill_for_Android-1865D8?style=for-the-badge&logo=android&logoColor=white)](https://github.com/Haradoni/HireDrill/releases/latest/download/HireDrill-Android.apk)

Requires Android 7.0 or later. Open the APK on your phone and follow the installation prompts. The GitHub release supports offline practice as a guest. [Release notes](https://github.com/Haradoni/HireDrill/releases)

[![Checks](https://github.com/Haradoni/HireDrill/actions/workflows/checks.yml/badge.svg)](https://github.com/Haradoni/HireDrill/actions/workflows/checks.yml)
[![License: Apache-2.0](https://img.shields.io/badge/license-Apache--2.0-blue)](LICENSE)

## Practice

| Area | Examples |
| --- | --- |
| Numerical | Number sequences, arithmetic, percentages, and ratios |
| Logical | Letter sequences, syllogisms, and deduction |
| Visual | Rotation, reflection, and shape sequences |
| Speed and accuracy | Column addition (Tes Koran), character search, and code matching |
| Verbal | Synonym matching |

Choose Easy, Hard, Insane, or Nightmare. Most exercises have timed and untimed modes. Review answers in your history and track XP, levels, and weekly activity in your profile. Questions are generated on your device. Scores describe practice performance.

## Development

Use Flutter **3.50.0** and run these commands from the repository root.

```sh
flutter pub get --enforce-lockfile
flutter gen-l10n
flutter run
```

Run `dart pub get --enforce-lockfile`, `dart analyze`, and `dart test` in [packages/hiredrill_engine](packages/hiredrill_engine). Then run `flutter analyze` and `flutter test` from the repository root. Android builds require the Android SDK and a compatible JDK. iOS builds require macOS and Xcode.

### Local web preview

```sh
dart run sqflite_common_ffi_web:setup
flutter build web --release --no-web-resources-cdn
node tool/serve_preview.cjs
```

Open the address printed by the preview server. Your browser stores progress locally for that address. Reloading interrupts an active timed attempt.

## Optional Google sync

Apply the [SQL migration](supabase/migrations) to your Supabase project. Enable Google in Supabase Auth and register the Supabase callback URL in Google Cloud. Keep the Google client secret in Supabase Auth settings.

Allow `hiredrill://auth/callback` for Android and your web app origin in Supabase. For local testing, also allow `http://localhost:8767`.

```sh
flutter run -d chrome --web-port=8767 \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY
```

Use the same build settings for Android and hosted web builds. Use a publishable key in the app and keep server keys private. Sign in during onboarding or from your profile. Completed sessions and their answers sync through Supabase. XP and levels come from unique completed sessions. Drafts, nicknames, and display preferences stay on your device. The profile includes an option to import completed guest sessions. Clearing signed-in history removes the matching cloud sessions after sync. HireDrill has no analytics SDK.

Before releasing a build with sync, test an offline completion on Android and verify the result appears once on the web after reconnecting and syncing again. Check that guest progress and progress from separate accounts stay isolated.

## Project and support

- [Architecture](docs/ARCHITECTURE.md) · [Design](docs/DESIGN.md) · [Roadmap](ROADMAP.md) · [Release guide](docs/RELEASE.md)
- [Contributing](CONTRIBUTING.md) · [Code of conduct](CODE_OF_CONDUCT.md) · [Security reporting](SECURITY.md)
- [Report an issue](https://github.com/Haradoni/HireDrill/issues)

HireDrill is maintained by [Haradoni](https://github.com/Haradoni) and licensed under [Apache-2.0](LICENSE). It uses [Flutter](https://flutter.dev/), [Dart](https://dart.dev/), [SQLite](https://sqlite.org/), and [Supabase](https://supabase.com/). Third-party assets and dependencies retain their licenses, including [Inter](assets/fonts/inter-OFL.txt) and [Plus Jakarta Sans](assets/fonts/plusjakartasans-OFL.txt).
