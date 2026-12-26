const releaseUrl = "https://github.com/ayoub-ouazene/Safra/releases/download/android-build-5";

export const androidApks = [
  { architecture: "ARM64", bytes: 103361864, url: `${releaseUrl}/app-arm64-v8a-release.apk` },
  { architecture: "ARM32", bytes: 84010948, url: `${releaseUrl}/app-armeabi-v7a-release.apk` },
  { architecture: "x86-64", bytes: 116731188, url: `${releaseUrl}/app-x86_64-release.apk` },
];
