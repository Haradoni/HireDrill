# Release

## GitHub

Review the changes and run the [development checks](../README.md#development) before pushing. The GitHub Actions workflow checks formatting, the app and engine, and the Android debug build. Enable private vulnerability reporting in GitHub repository settings.

## Android

For a local smoke test, run `flutter build apk --debug`. For Play distribution, create or use the owner's upload key and put these fields in the ignored `android/key.properties` file:

```properties
storeFile=/absolute/path/to/upload-keystore.jks
storePassword=YOUR_STORE_PASSWORD
keyAlias=YOUR_KEY_ALIAS
keyPassword=YOUR_KEY_PASSWORD
```

On Windows, use forward slashes in the path. Keep the key and passwords out of Git. Build with `flutter build appbundle --release`, then verify the signed bundle and test it on a physical device before uploading. The [512 px listing icon](../assets/branding/play-store-icon.png) is in the repo.

## Cloud and web

The app can ship with guest practice. To ship Google sign-in and sync, complete the [Supabase setup](../README.md#optional-google-sync) and verify both platforms with the same test account, including interrupted connectivity and duplicate prevention.

Before distributing a build with accounts, verify account deletion, publish a public privacy policy that reflects the configured services, and review the store disclosures. iOS release builds require macOS and Xcode.
