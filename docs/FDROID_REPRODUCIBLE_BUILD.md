# F-Droid Reproducible Builds

Tithi uses reproducible builds for F-Droid: F-Droid rebuilds every release
from source and ships **our signed GitHub APK** only if its rebuild is
byte-identical (after stripping signatures, then copying ours back with
apksigcopier). That keeps one signing identity across GitHub and F-Droid, so
users can move between channels and receive updates in place.

The prepared fdroiddata recipe lives in `docs/fdroid/app.tithi.pro.yml`.
This document is the contract both builds must satisfy. **Any change to a
pinned input below must be made on both sides in the same commit**, or
verification fails with a binary diff.

## Parity contract

| Input | Upstream (`.github/workflows/ci.yml`, release-build job) | F-Droid recipe |
|---|---|---|
| Checkout path | GitHub default `/home/runner/work/Tithi-App/Tithi-App` | Recipe moves the clone to the same path |
| Flutter | `3.50.1` stable (flutter-action) | srclib pinned by extracting `flutter-version:` from `ci.yml`, symlinked at `/home/vagrant/build/srclib/flutter` upstream |
| JDK (build JVM) | Temurin 21 (`setup-java`) | Debian JDK 21 via `update-alternatives` in `prebuild:` |
| Android SDK home | Symlinked to `/opt/android-sdk` | Buildserver default `/opt/android-sdk` |
| NDKs | Flutter's provisioned NDK + jyotish's pinned `28.2.13676358` | Same two versions installed in `prebuild:` |
| Pub cache | `$WORKSPACE/.pub-cache`, `pub get --enforce-lockfile` | Same relative location at the same absolute path |
| Pub-cache patches | `tool/fdroid/patch_pub_cache_repro.sh` (jni `--build-id=none`) | Same script, run in `prebuild:` |
| Clock | `SOURCE_DATE_EPOCH` = HEAD commit time (`%ct`), `TZ=UTC`, `LC_ALL=C.UTF-8`, `umask 022` | fdroidserver sets `SOURCE_DATE_EPOCH` from the app commit |
| Gradle build cache | Disabled (`org.gradle.caching=false`) | Same file from source |
| Native swisseph | `--build-id=none`, `-ffile-prefix-map` (in `packages/jyotish/.../CMakeLists.txt`) | Same sources |
| Build shape | One `--split-per-abi --target-platform` invocation per ABI from a clean `build/` | One build block per ABI |
| Signing | Real release keystore from secrets | Unsigned (`FDROID_BUILD=true`); signature copied from the published APK after verification |
| Version codes | Flutter native scheme `abiDigit*1000 + base` (arm64 = `2000+N`, x86_64 = `3000+N`) | `VercodeOperation: 2000 + %c / 3000 + %c`, blocks carry the final codes |

Hard rules that follow from this:

- **Only the Linux CI release job may produce reference binaries.** Local
  Windows builds (`scripts/build_release.ps1`) can never match; never point
  `binary:` at a locally built APK.
- **Never switch the version-code scheme** to the `*10 + digit` pattern
  fdroiddata reviewers often suggest for other Flutter apps. Installed
  builds already carry codes like `2054`; `558` would be a downgrade
  Android refuses.
- Changing the Flutter pin means changing **both** `flutter-version:`
  occurrences in `ci.yml` (the recipe extracts the first one).
- The fdroiddata recipe and `ci.yml` must be updated together. A green
  GitHub release whose recipe has drifted simply fails verification.

## Metadata quirks specific to Tithi

- `binary:` URLs are **literal** (`.../download/v0.9.25+54/tithi-arm64-v8a-release.apk`).
  `%c` expands to the final split-ABI code (`2054`), not the `+54` in the
  GitHub tag, so templating cannot express our tag scheme.
- For the same reason `AutoUpdateMode: None`: every release needs a manual
  fdroiddata metadata bump (two new build blocks, `CurrentVersion*`).
- `commit:` must be the full SHA of the clean `vX.Y.Z+N` tag
  (`git rev-list -n 1 vX.Y.Z+N`). The publish job creates that tag on the
  same commit the `--release` workflow built, so `%ct` — and therefore
  `SOURCE_DATE_EPOCH` — agrees on both sides.

## One-time setup

1. Compute the release certificate fingerprint and put it in
   `AllowedAPKSigningKeys` (lowercase hex, no colons):

   ```bash
   keytool -printcert -jarfile tithi-arm64-v8a-release.apk \
     | sed -n 's/[[:space:]]*SHA256: //p' | tr -d ':' | tr '[:upper:]' '[:lower:]'
   ```

   Back up the keystore and passwords somewhere safe first — with
   reproducible builds, losing this key means F-Droid users cannot update
   in place ever again.
2. Fill every `TODO` in `docs/fdroid/app.tithi.pro.yml` (author, commit
   SHAs, fingerprint).
3. Copy it to `metadata/app.tithi.pro.yml` in a fork of
   `gitlab.com/fdroid/fdroiddata`; run `fdroid lint` and
   `fdroid rewritemeta`; push and let the fdroiddata CI pipelines build it.
4. Watch verification: the merge request shows repro status, and
   <https://verification.f-droid.org> publishes a diffoscope report per
   build. Iterate on the first diff — the usual suspects, in order, are
   embedded paths (Flutter/Android SDK symlinks), JDK vendor differences
   (Temurin vs Debian OpenJDK 21), and NDK `.shstrtab` noise. Fix by
   aligning the input, never by accepting "close enough".
5. Only then open the inclusion merge request.

## Per-release checklist

1. Tag/publish as usual (`vX.Y.Z+N--release`); confirm the release job
   logged the aligned toolchain and the SHA-256 sums in the job summary.
2. In the fdroiddata recipe: add one build block per ABI with the new
   `versionName`, final versionCodes (`2000+N`, `3000+N`), the clean tag's
   full SHA, and literal `binary:` URLs; bump `CurrentVersion` /
   `CurrentVersionCode` (the x86_64 code).
3. Confirm the assets are still named `tithi-arm64-v8a-release.apk` and
   `tithi-x86_64-release.apk` — the recipe's `binary:` URLs depend on it.

## Not solved by reproducible builds

Verification passing does **not** make the app includable. Still open,
from the F-Droid dependency/behaviour audit:

- `geolocator_android` pulls proprietary `play-services-location` (its
  fused fallback is also called from `location_service.dart`). Needs the
  fork/replacement decision before submission.
- The GitHub in-app updater + `REQUEST_INSTALL_PACKAGES` behaviour needs
  an F-Droid-side decision (hide in an fdroid flavor).
- Online-first Nominatim reverse geocoding, place search, and OSM tiles
  need an opt-in/offline-first decision and likely a `Tracking` flag.
- `fastlane/metadata/android/en-US/` in this repo does not exist yet;
  asset licences (festival art, `.se1` data, geojson) still need their
  audit documented.

Reproducible verification will pass with all of the above present — they
are inclusion-policy issues, not build-identity issues.
