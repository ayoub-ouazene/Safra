# Building Safra's website APK

1. Get the team's `safra-release.jks`, its keystore password, its key password, and the alias `safra` through the team's secure vault. **Purpose:** every website APK must use the same signing identity so users can install future updates.
2. Put the keystore outside this repository, for example at `C:\Users\YourName\safra-release.jks`. **Purpose:** keep the private signing key out of Git.
3. Copy `mobile/android/key.properties.example` to `mobile/android/key.properties`. Replace `YourName` and the password placeholders with your local path and credentials. Use forward slashes in `storeFile`, for example `C:/Users/YourName/safra-release.jks`. **Purpose:** let Gradle find the shared key. `key.properties` is Git ignored.
4. From `mobile`, run `flutter pub get` and then `flutter build apk --release`. **Purpose:** produce the release APK signed with the shared key.
5. Upload `mobile/build/app/outputs/flutter-apk/app-release.apk` to the website. **Purpose:** distribute the APK with the Firebase-registered release certificate.

Do not generate another release key or commit the keystore or passwords. Local debug builds use each developer's debug key and may require that developer's debug SHA-1 in Firebase to test Google sign-in.
