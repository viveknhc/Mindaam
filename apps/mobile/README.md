# Mindaam mobile app

The iPhone and Android app, built with Flutter.

## What's built so far

- Login with phone or email one-time code (the API prints the code in its terminal in dev).
- Onboarding: gender choice (one time only), 18+ and terms consent, profile setup (name, date of birth, languages).
- Home screen placeholder: coin balance for callers, verification status and earnings for hosts.
- Settings: log out, delete account.

## Run it

The app needs the API running on your Mac first:

```bash
cd services/api
npm run start:dev
```

Then, from `apps/mobile`:

| Where | Command |
|---|---|
| Android emulator | `flutter run` (finds the API at `10.0.2.2:3000`) |
| iPhone simulator | `flutter run` (finds the API at `localhost:3000`) |
| Real phone | `flutter run --dart-define=API_BASE_URL=http://<your-mac-ip>:3000` |

Get your Mac's address with `ipconfig getifaddr en0`. The phone must be on the same Wi-Fi (or the Mac on the phone's hotspot). If macOS asks whether `node` may accept incoming connections, allow it.

### Real Android phone

1. On the phone: Settings → About phone → tap **Build number** 7 times to unlock Developer options.
2. Settings → Developer options → turn on **USB debugging**.
3. Plug it into the Mac and accept the "Allow USB debugging?" prompt.
4. `flutter devices` should list it. Then run the command above.

### Real iPhone

Needs full **Xcode** from the Mac App Store (the command line tools alone are not enough), then:

1. `sudo xcode-select -s /Applications/Xcode.app && sudo xcodebuild -runFirstLaunch`
2. Open `ios/Runner.xcworkspace` in Xcode → Runner → Signing & Capabilities → pick your Apple ID team.
3. On the iPhone: Settings → Privacy & Security → **Developer Mode** on.
4. Plug it in and run the command above. The first time, trust the developer in Settings → General → VPN & Device Management.

## Settings

Passed at build time with `--dart-define`:

| Name | Default | Notes |
|---|---|---|
| `APP_ENV` | `dev` | `dev`, `staging` or `prod` |
| `API_BASE_URL` | this Mac (dev only) | Required for `staging` and `prod` |

Plain `http://` only works in debug builds (Android) or to local addresses (iOS). Staging and production use `https://`.

## Develop

```bash
flutter pub get
dart run build_runner build -d   # after changing a @freezed model
flutter analyze                  # must be clean (very_good_analysis)
flutter test                     # unit and widget tests
flutter test --coverage          # writes coverage/lcov.info
```

Strings live in `lib/l10n/arb/app_en.arb`; `flutter run` regenerates `lib/l10n/gen` automatically.

## Structure

```
lib/
  core/        config, API client (Dio + token refresh), router, theme, shared widgets
  features/
    auth/        login, OTP, session
    onboarding/  gender, consent, profile setup
    profile/     the signed-in user (Me) and /me API calls
    home/        home screen
    settings/    log out, delete account
  l10n/        translations
```

## Not done yet

- Separate dev / staging / prod app ids (native flavors) — will be added with Firebase and signing setup.
- Profile photos, golden tests, Malayalam/Tamil/Hindi translations.
