const releaseUrl = "https://github.com/ayoub-ouazene/Safra/releases/download/android-build-4";

export const androidApks = [
  { architecture: "ARM64", bytes: 101053108, url: `${releaseUrl}/app-arm64-v8a-release.apk` },
  { architecture: "ARM32", bytes: 82144560, url: `${releaseUrl}/app-armeabi-v7a-release.apk` },
  { architecture: "x86-64", bytes: 114356896, url: `${releaseUrl}/app-x86_64-release.apk` },
];
