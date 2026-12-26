"""Verify Safra Android OTA inputs and operate on one Build 6 ABI at a time."""
import argparse
from contextlib import contextmanager
import hashlib
import json
import os
import re
from pathlib import Path
import shutil
import subprocess
from urllib.parse import urljoin, urlsplit
from urllib.request import url2pathname
from zipfile import ZipFile

MOBILE = Path(__file__).resolve().parents[2]
REVISION = "6ca4322a606c51d0dc77c709144e9cf9fa49b0fd"
CLI_VERSION = "1.6.162"
LOCK_HASH = "f385bd477c32508700efcbcdfc0c055d8545b4ca6a20bf4525566b3a0ac5daad"
BINDINGS = "cb1a55346cc14e7fce92c401b3fd7226f335fe673da5fa8f4fa30dc1529f36b2"
# Signed distribution APKs archived with the original release.
TARGETS = {
    "armeabi-v7a": ("android-arm", 4008, "b9970916807ac7bc1840acce341ec816cafe213b1e5d3fd5a01b6de9370e0d07"),
    "arm64-v8a": ("android-arm64", 4009, "a3cabb7b4d8564d4e753e6e57c0e4c792a700d123a71feaa779e3f9e90619fec"),
    "x86_64": ("android-x64", 4010, "425a64575cd272dcb44355bdfdb627a1a68c475909dc1e85f9667defe82b9452"),
}
AAB = Path("build/app/outputs/bundle/release/app-release.aab")
CONFIG = MOBILE / ".dart_tool/package_config.json"
FONT = "base/assets/flutter_assets/fonts/MaterialIcons-Regular.otf"


def digest(data):
    return hashlib.sha256(data).hexdigest()


def require(condition, message):
    if not condition:
        raise SystemExit(message)


def file_path(uri):
    return Path(url2pathname(urlsplit(uri).path))


def bindings_hash(source):
    h = hashlib.sha256()
    for path in sorted((source / "lib").rglob("*.dart"), key=Path.as_posix):
        h.update(path.relative_to(source).as_posix().encode() + b"\0")
        h.update(path.read_bytes().replace(b"\r\n", b"\n") + b"\0")
    return h.hexdigest()


def verified_sources():
    require(digest((MOBILE / "pubspec.lock").read_text().encode()) == LOCK_HASH,
            "Dependency resolution differs from the reviewed Build 6 baseline.")
    require(digest((MOBILE / "pubspec.yaml").read_text(encoding="utf8").encode()) ==
            "61e41b8f85dbddd0681934cd000c0802cc92b21d2f1bd0156f570f05cf670863",
            "The release package manifest has changed. Review native hooks, assets and dependencies.")
    config = json.loads(CONFIG.read_bytes())
    entry = next(p for p in config["packages"] if p["name"] == "dartcv4")
    source = file_path(urljoin(CONFIG.as_uri(), entry["rootUri"]))
    require(bindings_hash(source) == BINDINGS, "Installed OCR bindings differ from the release.")
    return config, entry, source


def native_input(directory, abi):
    apk = directory / f"app-{abi}-release.apk"
    require(digest(apk.read_bytes()) == TARGETS[abi][2], f"Unexpected Build 5 APK for {abi}")
    with ZipFile(apk) as archive:
        return archive.read(f"lib/{abi}/libdartcv.so")


def verify_bundle(bundle, abi, binary, sdk, baseline=None):
    with ZipFile(bundle) as archive:
        prefix = "base/" if bundle.suffix == ".aab" else ""
        require(archive.read(f"{prefix}lib/{abi}/libdartcv.so") == binary, "OCR binary changed.")
        abis = {n.removeprefix(prefix).split("/")[1] for n in archive.namelist()
                if n.startswith(f"{prefix}lib/") and n.endswith(".so")}
        require(abis == {abi}, f"Unexpected APK architectures: {abis}")
        font = sdk / "bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf"
        require(archive.read(prefix + FONT.removeprefix("base/")) == font.read_bytes(), "Material icon font differs from the full SDK font.")
        if baseline:
            # Check Android resources, bytecode, all other native libraries and Flutter assets.
            def payload(z):
                return {n: digest(z.read(n)) for n in z.namelist()
                        if n.startswith("base/") and not n.endswith(("/", "/libapp.so"))}
            with ZipFile(baseline) as release:
                old, new = payload(release), payload(archive)
            changed = sorted(n for n in old.keys() | new.keys() if old.get(n) != new.get(n))
            require(not changed, f"Build 6 baseline differs: {changed}")


@contextmanager
def release_config(binary, abi, *, flutter_build=True):
    config, entry, source = verified_sources()
    package = CONFIG.parent / "safra-ota" / abi
    package.mkdir(parents=True, exist_ok=True)
    shutil.copytree(source / "lib", package / "lib", dirs_exist_ok=True)
    require(bindings_hash(package) == BINDINGS, "Staged OCR binding mismatch.")
    shutil.copyfile(source / "pubspec.yaml", package / "pubspec.yaml")
    (package / "hook").mkdir(exist_ok=True)
    shutil.copyfile(Path(__file__).with_name("build.dart.in"), package / "hook/build.dart")
    jni = package / "jni" / abi
    jni.mkdir(parents=True, exist_ok=True)
    (jni / "libdartcv.so").write_bytes(binary)
    entry["rootUri"] = package.as_uri() + "/"
    if not flutter_build:
        verification_config = CONFIG.with_name(f"ota-verify-{abi}.json")
        verification_config.write_text(json.dumps(config), encoding="utf8")
        yield package, verification_config
        return
    backup = CONFIG.with_name("pre-ota-package-config.json")
    with backup.open("xb") as saved:
        saved.write(CONFIG.read_bytes())
    try:
        CONFIG.write_text(json.dumps(config), encoding="utf8")
        yield package, CONFIG
    finally:
        backup.replace(CONFIG)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=("verify", "bundle-check", "release", "patch-check", "stage"))
    parser.add_argument("abi", choices=TARGETS)
    parser.add_argument("--inputs", type=Path, default=MOBILE / "build/shorebird-android/android-build-5")
    parser.add_argument("--export", type=Path, default=MOBILE / "build/shorebird-android/android-build-6")
    args = parser.parse_args()
    os.chdir(MOBILE)
    require(not CONFIG.with_name("pre-ota-package-config.json").exists(),
            "Another OTA build is running or was interrupted. Inspect the package-map backup.")
    platform, number, _ = TARGETS[args.abi]
    binary = native_input(args.inputs, args.abi)
    config, _, _ = verified_sources()
    sdk = file_path(config["flutterRoot"])
    flutter = sdk / "bin/flutter.bat"
    shorebird = shutil.which("shorebird")
    require(sdk.name == REVISION and flutter.exists(), "Resolve packages with Shorebird Flutter 3.50.4 first.")
    if args.mode == "verify":
        # Exercise the real Dart hook protocol, without building or publishing an app.
        with release_config(binary, args.abi, flutter_build=False) as (package, hook_config):
            arch = {"armeabi-v7a": "arm", "arm64-v8a": "arm64", "x86_64": "x64"}[args.abi]
            output = package / "output.json"
            request = package / "input.json"
            request.write_text(json.dumps({
                "package_name": "dartcv4", "package_root": str(package) + os.sep,
                "out_file": str(output), "out_dir_shared": str(package) + os.sep,
                "assets": {}, "config": {"build_asset_types": ["code_assets/code"],
                    "extensions": {"code_assets": {"target_os": "android", "target_architecture": arch,
                        "android": {"target_ndk_api": 24}, "link_mode_preference": "dynamic"}},
                    "linking_enabled": True}, "user_defines": {},
            }))
            subprocess.run([sdk / "bin/cache/dart-sdk/bin/dart.exe", f"--packages={hook_config}",
                            package / "hook/build.dart", f"--config={request}"], check=True)
            asset, = json.loads(output.read_bytes())["assets"]
            encoding = asset["encoding"]
            require(encoding["id"] == "package:dartcv4/dartcv.dart" and
                    Path(encoding["file"]).read_bytes() == binary, "Unexpected hook output.")
        print(f"{args.abi}: verified OCR hook and {digest(binary)}")
        return
    if args.mode == "bundle-check":
        # Keep the last failed patch candidate available for investigation.
        saved = AAB.with_suffix(".aab.before-check")
        require(not saved.exists(), f"Previous check interrupted. Inspect {saved} first.")
        if AAB.exists():
            AAB.rename(saved)
        try:
            with release_config(binary, args.abi):
                subprocess.run([flutter, "build", "appbundle", "--release", "--no-pub",
                                "--no-tree-shake-icons", "--target-platform", platform,
                                "--build-name", "0.1.0", "--build-number", str(number)], check=True)
            verify_bundle(AAB, args.abi, binary, sdk)
            print(f"{args.abi}: packaged OCR and full font verified")
        finally:
            if saved.exists():
                saved.replace(AAB)
        return
    require(shorebird, "Shorebird is missing from PATH.")
    version = subprocess.check_output([shorebird, "--version"], text=True)
    require(re.search(rf"\bShorebird\s+{re.escape(CLI_VERSION)}\b", version, re.IGNORECASE), f"Expected Shorebird {CLI_VERSION}")
    subprocess.run([flutter, "pub", "get", "--enforce-lockfile"], check=True)
    export = args.export.resolve() / args.abi
    baseline = export / AAB
    common = ["--build-name", "0.1.0", "--build-number", str(number), "--no-pub", "--no-tree-shake-icons"]
    if args.mode == "release":
        require(not export.exists(), f"Choose a new export directory: {export}")
        command = ["release", "android", "--no-upload", "--artifact", "apk", "--flutter-version", "3.50.4",
                   "--target-platform", platform, "--export-dir", str(export)]
    else:
        require(baseline.is_file(), f"Missing original Build 6 AAB: {baseline}")
        command = ["patch", "android", "--dry-run", "--track", "staging", "--patch-group", "android-build-6",
                   "--release-version", f"0.1.0+{number}"]
    with release_config(binary, args.abi):
        subprocess.run([shorebird, *command, *common], stdin=subprocess.DEVNULL, check=True)
    verify_bundle(baseline if args.mode == "release" else AAB, args.abi, binary, sdk,
                  baseline if args.mode in {"patch-check", "stage"} else None)
    if args.mode == "release":
        manifest = json.loads((export / "release-android.json").read_bytes())
        require(manifest["release_version"] == f"0.1.0+{number}" and manifest["flutter_revision"] == REVISION
                and manifest["shorebird_version"] == CLI_VERSION, "Unexpected Build 6 release metadata.")
        verify_bundle(Path("build/app/outputs/flutter-apk/app-release.apk"), args.abi, binary, sdk)
    if args.mode == "stage":
        # Explicit staging operator action. Only reached after the per-ABI dry run and byte checks.
        command.remove("--dry-run")
        with release_config(binary, args.abi):
            subprocess.run([shorebird, *command, *common], stdin=subprocess.DEVNULL, check=True)


if __name__ == "__main__":
    main()
