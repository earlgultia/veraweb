# Veralume Web PWA

This folder is a self-contained Flutter web project. Copy the **entire**
`veralume_web_project` directory into a new GitHub repository. Do not copy only
its nested `web/` directory: Flutter also needs `lib/`, `assets/`, `pubspec.yaml`,
the package lock, and the Vercel build script.

## Deploy on Vercel

1. Push this folder's contents to the root of your new GitHub repository.
2. Import that repository into Vercel. Leave the project root at `/`; the
   included `vercel.json` supplies the build command and output folder.
3. Deploy. The build script installs Flutter, resolves packages, generates the
   local SQLite WebAssembly runtime and worker, and builds the production PWA.
4. Open the deployed HTTPS URL in Safari on iPhone, use **Share → Add to Home
   Screen**, and launch the Home Screen app once while connected to the internet.
5. Let the Bible open once. Its bundled database is about 53 MB and is copied
   into browser IndexedDB. After that first setup, relaunch and use the app
   offline.

## Offline and browser storage

The service worker caches the Flutter runtime and app assets on the first visit.
It intentionally avoids caching another copy of the large Bible database; the
database is stored in IndexedDB instead. Bookmarks, notes, reading progress, and
other app data remain in that browser's local storage for this website origin.
Do not change the production domain if users need to keep that data. Safari can
remove website data if the user clears it or device storage is constrained.

Native Android widgets, APK installation, and scheduled local phone reminders
are not available in this web project. Web Push is a separate opt-in feature and
is not configured here.

## Build locally

With Flutter installed and web enabled:

```sh
flutter pub get
dart pub global activate webdev
dart run sqflite_common_ffi_web:setup
flutter build web --release --web-content-hash --no-web-resources-cdn
```

The finished static site is written to `build/web`.
