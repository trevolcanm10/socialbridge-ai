# SocialBridge AI frontend

Flutter 3.41.7 / Dart 3.11.5. Run FastAPI on port 8000 using the root README.
Configure JWT_SECRET on the backend as described in the [Identity guide](../docs/identity.md).
Use synthetic credentials or choose demo access. After registration, Flutter
signs in automatically and verifies the profile. Reloading or logging out
clears the in-memory session. In another terminal, from this directory run:

~~~powershell
flutter pub get
flutter run -d chrome
~~~

Web uses the current origin. During development, web_dev_config.yaml forwards
/api/ to http://127.0.0.1:8000. For a deployed build, route /api/ to FastAPI
on the same origin or supply an HTTPS API origin that permits the web origin
via CORS. Never put secrets in build flags.

For Android, start an emulator with the Android SDK installed.

~~~powershell
flutter devices
flutter run -d emulator-5554
flutter run -d emulator-5554 --dart-define=API_BASE_URL=https://api.example.org
~~~

Replace the device ID and example origin as needed. Android defaults to
http://10.0.2.2:8000 for the emulator. Use HTTPS on devices and release builds.
Local HTTP is enabled in the debug manifest. API_BASE_URL takes an origin
without a path. Today checks GET /api/v1/health with a five-second timeout.
Stop FastAPI to check the offline state, restart it and select Retry.

~~~powershell
flutter analyze
flutter test
flutter build web
~~~

Serve build/web over HTTP(S). Check Tab, Shift+Tab and Enter, zoom to 200%,
and verify status announcements with a screen reader. Tests cover the
health response, navigation, touch targets, labels and contrast.

[Inclusion](../docs/inclusion.md) loads the catalog and saves barrier selections
through FastAPI. Select **View recommendations** to persist changes, including
an empty selection. Support requests are private drafts and are never sent.
A new demo cannot recover drafts from an earlier demo.

Wellbeing and Planner are previews. This app is not a medical diagnostic tool.
See [Lavender Focus](../docs/design-system.md) for design and font details.
