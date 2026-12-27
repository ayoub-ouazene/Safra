# Build and run Safra on iOS

iOS device builds require macOS, Xcode, and an iPhone. Windows can run Flutter
analysis and tests, but cannot build or sign an iOS app.

## Requirements

- A Mac with the Xcode version required by the installed Flutter SDK, Xcode
  command-line tools, and Flutter installed.
- An iPhone with Developer Mode enabled and a cable or trusted wireless
  connection to the Mac.
- An Apple development team that can provision the app's Push Notifications
  entitlement. Push delivery also needs the Safra Firebase project configured
  with an APNs authentication key.

## Configure signing

1. From `mobile`, run `flutter doctor -v` and `flutter pub get`.
2. Open `ios/Runner.xcworkspace` in Xcode and select the **Runner** target.
3. In **Signing & Capabilities**, select your Apple development team and leave
   **Automatically manage signing** enabled. Do not commit a developer team
   selection, provisioning profile, certificate, or private key.
4. Keep the bundle identifier as `com.safra.app`. It matches the Android
   application ID and the iOS Firebase options in `lib/firebase_options.dart`.
   If the team has to change it, register that identifier with Apple and
   Firebase, then update the iOS Firebase options to match.
5. The deployment target is iOS 15.0. The Xcode project already enables Push
   Notifications and background remote notifications; keep the APNs
   entitlement in `ios/Runner/Runner.entitlements` and use a team/profile that
   supports it.

## Select the API and run

The default API URL is
`https://safra-woad.vercel.app/api/v1` (also used by Explore when no override
is provided). To use another reachable environment, pass its API root at
build/run time:

```sh
flutter run -d <iphone-device-id> --dart-define=SAFRA_API_URL=https://<api-host>/api/v1
```

`SAFRA_API_URL` takes precedence over the legacy `SAFRA_API_BASE_URL` define.
The base URL must include `/api/v1`. For a backend running on a developer
machine, use a host and HTTPS endpoint the iPhone can reach; `localhost` and
`127.0.0.1` on the phone refer to the phone itself. No iOS App Transport
Security exception is configured.

With the device selected and signing set up, run `flutter run -d
<iphone-device-id>` to build, install, and launch the app using the default API.
Use an existing traveler account (or register one) to reach the authenticated
Explore screen. `flutter devices` lists available device IDs.

Google sign-in is currently implemented only for Android; iOS authentication
uses the app's other enabled sign-in methods.
