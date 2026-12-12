<div align="center">
  <img src="assets/branding/readme-banner.png" alt="HireDrill — Offline practice for recruitment tests" width="100%" />
  <p>
    <a href="https://github.com/Haradoni/HireDrill/releases/latest/download/HireDrill-Android.apk"><img src="https://img.shields.io/badge/Unduh_HireDrill_untuk_Android-1865D8?style=for-the-badge&amp;logo=android&amp;logoColor=white" alt="Unduh HireDrill untuk Android" /></a>
  </p>
  <p>Buka file APK di HP Android dan ikuti petunjuk pemasangan.<br />
  <a href="https://github.com/Haradoni/HireDrill/releases">Lihat versi dan catatan rilis</a></p>
</div>

# HireDrill

HireDrill is a free, offline-first app for practicing recruitment aptitude tests. Work through 20 exercise types in Indonesian, review your answers, and follow your progress over time. Google sign-in is optional on builds with sync configured.

[![Checks](https://github.com/Haradoni/HireDrill/actions/workflows/checks.yml/badge.svg)](https://github.com/Haradoni/HireDrill/actions/workflows/checks.yml)
[![License: Apache-2.0](https://img.shields.io/badge/license-Apache--2.0-blue)](LICENSE)
[![Flutter](https://img.shields.io/badge/Flutter-3.50.0-02569B)](https://flutter.dev/)

[Build locally](#development) · [Release guide](docs/RELEASE.md) · [Report an issue](https://github.com/Haradoni/HireDrill/issues) · [Support on Trakteer](https://trakteer.id/haradoni/support)

## Practice

| Area | Examples |
| --- | --- |
| Numerical | Number sequences, arithmetic, percentages, ratios |
| Logic | Letter sequences, syllogisms, deduction |
| Figural | Rotation, reflection, shape sequences |
| Speed and accuracy | Tes Koran, character search, code matching |
| Verbal | Kata Serupa, with 20 owner-reviewed word pairs |

Choose Easy, Hard, Insane, or Nightmare. Most games support untimed practice and a timed mode. Tes Koran uses a two-minute timer and a keypad for the units digit. Review completed answers in History and see XP, levels, and weekly activity in Profile.

The Dart engine generates seeded questions on-device. Scores describe practice performance. HireDrill is an independent project and has no affiliation with recruitment or exam authorities.

## Development

Use Flutter **3.50.0**. Run these commands from the repository root.

```sh
flutter pub get --enforce-lockfile
flutter gen-l10n
flutter analyze
flutter test
flutter run
```

Run `dart pub get --enforce-lockfile`, `dart analyze`, and `dart test` in [packages/hiredrill_engine](packages/hiredrill_engine) for the engine checks. Android requires the Android SDK and a compatible JDK. iOS requires macOS and Xcode.

### Local web build

```sh
dart run sqflite_common_ffi_web:setup
flutter build web --release --no-web-resources-cdn
node tool/serve_preview.cjs
```

Open the address printed by the preview server. SQLite data is scoped to the browser profile and address. Reloading a tab interrupts an active timed attempt.

## Optional Google sync

HireDrill runs locally without configuration. To enable sync, deploy the SQL migration in [supabase/migrations](supabase/migrations) to a dedicated Supabase project. Enable Google in Supabase Auth and register the Supabase Google callback URL in Google Cloud. Keep the Google client secret in Supabase Auth settings.

Add `hiredrill://auth/callback` and the web app origin to the allowed redirect URLs in Supabase. For a local web smoke test, also allow `http://localhost:8767`.

```sh
flutter run -d chrome --web-port=8767 \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY
```

Use the same defines for the Android release and hosted web build. Use the publishable key in the app and keep server keys private.

Sign in during onboarding or from **Profil** on each device. Completed sessions, including their answers for review, sync under that account. XP and levels are derived from unique completed sessions. Drafts and display preferences stay on the device. **Salin progres tamu ke akun ini** imports existing guest completions on demand. Clearing signed-in history also removes the matching cloud sessions once sync succeeds.

For a release smoke test, finish a session while the signed-in phone is offline, then reconnect and sync on both devices. Verify the new result and XP appear once after repeating sync on both devices. Sign out and confirm guest history is separate. Sign in as another test account and confirm it cannot read the first account's rows.

## Privacy

Guest progress lives on the device or in browser storage. When Google sync is enabled and used, Supabase stores the signed-in account's completed sessions and answers. Nickname, display settings, and unfinished sessions stay local. HireDrill has no analytics SDK.

## Project resources

- [Architecture](docs/ARCHITECTURE.md), [design](docs/DESIGN.md), and [roadmap](ROADMAP.md)
- [Contributing](CONTRIBUTING.md) and [Code of Conduct](CODE_OF_CONDUCT.md)
- [Security reporting](SECURITY.md) and [release guide](docs/RELEASE.md)

## License and acknowledgements

HireDrill's source code is licensed under [Apache-2.0](LICENSE). Third-party assets and dependencies retain their licenses.

HireDrill uses [Flutter](https://flutter.dev/), [Dart](https://dart.dev/), [SQLite](https://sqlite.org/), and [Supabase](https://supabase.com/). Typeface licenses are included for [Inter](assets/fonts/inter-OFL.txt) and [Plus Jakarta Sans](assets/fonts/plusjakartasans-OFL.txt).

## Support

You can contribute a fix, report a bug, or help fund the work through [Trakteer](https://trakteer.id/haradoni/support).

<div align="center">
  <img src="assets/branding/logo-h.png" alt="" width="40" />
  <p>Maintained by <a href="https://github.com/Haradoni">Haradoni</a>.</p>
</div>
