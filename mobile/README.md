# Safra mobile

Android production APKs use Shorebird. From `mobile`, run
`powershell -ExecutionPolicy Bypass -File tool/build-shorebird-android.ps1` to
prepare three signed APKs and their Shorebird release exports locally. See the
[Android Build 5 runbook](../docs/issue-57-shorebird-integration-report.md) for
account initialization, artifact verification, publication, and patches.
