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
| Flutter | `3.50.1` stable (flutter-action) | srclib pinned by extracting `flutter-version:` from `ci.yml`, checked out as local `stable` branch (detached HEAD would be `[user-branch]` = master feature defaults, enabling HCPP), symlinked at `/home/vagrant/build/srclib/flutter` upstream |
| JDK (build JVM) | Temurin 21 (`setup-java`) | Buildserver JDK 21 (the image default; the former `update-alternatives` prebuild selection was removed at maintainer review on fdroiddata !62619) |
| Android SDK home | Symlinked to `/opt/android-sdk` | Buildserver default `/opt/android-sdk` |
| NDKs | Flutter's provisioned NDK + jyotish's pinned `28.2.13676358` | Preinstalled on the buildserver / auto-provisioned by Flutter+AGP (all prebuild `sdkmanager` steps removed at maintainer review on !62619) |
| Pub cache | `$WORKSPACE/.pub-cache`, `pub get --enforce-lockfile` | Same relative location at the same absolute path |
| Pub-cache patches | `tool/fdroid/patch_pub_cache_repro.sh` (jni `--build-id=none`) | Same script, run in `prebuild:` |
| `geolocator_android` | Vendored GMS-free fork at `packages/geolocator_android` via `dependency_overrides` | Same source tree |
| Clock | `SOURCE_DATE_EPOCH` = HEAD commit time (`%ct`), `TZ=UTC`, `LC_ALL=C.UTF-8`, `umask 022` | fdroidserver sets `SOURCE_DATE_EPOCH` from the app commit |
| Gradle build cache | Disabled (`org.gradle.caching=false`) | Same file from source |
| Native swisseph | `--build-id=none`, `-ffile-prefix-map` (in `packages/jyotish/.../CMakeLists.txt`) | Same sources |
| Build shape | One `--split-per-abi --target-platform` invocation per ABI from a clean `build/` | One build block per ABI |
| Signing | Real release keystore from secrets | Unsigned (`FDROID_BUILD=true`); signature copied from the published APK after verification |
| Version codes | Standard `base*10 + abiDigit` (arm64-v8a = `N*10+2`, x86_64 = `N*10+3`; verified in published APK badging) | `VercodeOperation: '%c * 10 + 2' / '%c * 10 + 3'`, blocks carry the final codes |

Hard rules that follow from this:

- **Only the Linux CI release job may produce reference binaries.** Local
  Windows builds (`scripts/build_release.ps1`) can never match; never point
  `binary:` at a locally built APK.
- **Version-code scheme is `base*10 + abiDigit`** (switched at maintainer
  request on fdroiddata !62619, before the F-Droid merge). Pre-0.9.31
  GitHub builds carry `205x`/`405x` codes and cannot upgrade in place;
  do not switch schemes again — any future change strands installed users.
- Changing the Flutter pin means changing **both** `flutter-version:`
  occurrences in `ci.yml` (the recipe extracts the first one).
- The fdroiddata recipe and `ci.yml` must be updated together. A green
  GitHub release whose recipe has drifted simply fails verification.

## Metadata quirks specific to Tithi

- `binary:` URLs are **literal** (`.../download/v0.9.31+60/tithi-arm64-v8a-release.apk`).
  `%c` expands to the final split-ABI code (`602`/`603`), not the `+60` in the
  GitHub tag, so templating cannot express our tag scheme.
- For the same reason `AutoUpdateMode: None`: every release needs a manual
  fdroiddata metadata bump (two new build blocks, `CurrentVersion*`).
- fdroiddata's `check apk` scanner rejects proprietary Play Core classes
  (`com.google.android.play.core.*`) that Flutter's embedding pulls in for
  deferred components. Keep the `com.google.android.play` exclusion in
  `android/app/build.gradle.kts` and the narrowed keeps in
  `proguard-rules.pro` (no blanket `io.flutter.**`); the app uses plain
  `android.app.Application` and no deferred components. Guarded by
  `test/no_play_core_dependency_test.dart`.
- AGP also writes a Google-encrypted `Dependency metadata` signing block
  (`0x504B4453`) into signed APKs for Play; fdroid's scanner counts it as
  an extra-signing-block problem and `check apk` exits non-zero even with
  zero code findings. Keep `dependenciesInfo { includeInApk = false;
  includeInBundle = false }` in `build.gradle.kts` (same guard test).
- `commit:` must be the full SHA of the clean `vX.Y.Z+N` tag
  (`git rev-list -n 1 vX.Y.Z+N`). The publish job creates that tag on the
  same commit the `--release` workflow built, so `%ct` — and therefore
  `SOURCE_DATE_EPOCH` — agrees on both sides.
- If assets are re-cut under an existing version tag, the recipe `commit:`
  must point to the `--release` tag commit that built them (the v0.9.26+55
  assets were rebuilt from `b3f7eda…`), and the clean `vX.Y.Z+N` tag should
  be moved to that same commit. Normal releases need no such move: the
  publish job creates the clean tag on the built commit (v0.9.31+60 pins
  `1519e5f…` on both tags).

## One-time setup

1. Compute the release certificate fingerprint and put it in
   `AllowedAPKSigningKeys` (lowercase hex, no colons). Use `apksigner`
   (`keytool -printcert` refuses v2/v3-only signed APKs):

   ```bash
   apksigner verify --print-certs tithi-arm64-v8a-release.apk \
     | grep 'SHA-256 digest'   # e.g. ed9bbe89…916080 for the current release key
   ```

   Back up the keystore and passwords somewhere safe first — with
   reproducible builds, losing this key means F-Droid users cannot update
   in place ever again.
2. Fill the `TODO`s in `docs/fdroid/app.tithi.pro.yml` (author, commit
   SHAs, fingerprint). Done for v0.9.31+60: commit `1519e5f…`, certificate
   `ed9bbe89c927cfe735f02a4cb1eba34d38cb43b63740629c8ae78d5d6a916080`,
   codes 602/603 verified against the published APKs' badging.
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
   `versionName`, final versionCodes (`N*10+2`, `N*10+3`), the clean tag's
   full SHA, and literal `binary:` URLs; bump `CurrentVersion` /
   `CurrentVersionCode` (the x86_64 code).
3. Confirm the assets are still named `tithi-arm64-v8a-release.apk` and
   `tithi-x86_64-release.apk` — the recipe's `binary:` URLs depend on it.
4. Confirm the clean `vX.Y.Z+N` tag and the `vX.Y.Z+N--release` tag point to
   the same commit the recipe pins (`git rev-list -n 1` both); if assets are
   re-cut under an existing version, move the clean tag to the rebuilt commit.

## Not solved by reproducible builds

Verification passing does **not** make the app includable. Resolved in source:
`geolocator_android` is now a vendored GMS-free fork at
`packages/geolocator_android` (wired via `dependency_overrides`), so release
and F-Droid APKs no longer link `play-services-location`. The v0.9.31 recipe
pins commit `1519e5f…`, which contains the vendored fork; no inline
geolocator patch exists.

Decisions taken for inclusion:

- The GitHub in-app updater and `REQUEST_INSTALL_PACKAGES` were removed at
  source level (no update service/UI, install channel, FileProvider, or
  permission); updates now come from the distribution channel. The pinned
  v0.9.31 recipe builds `1519e5f…`, which contains that removal; the
  published v0.9.31 APKs were checked to carry no install permission.
- Online place lookup is opt-in and off by default since 0.9.30: reverse
  geocoding is offline-first (bundled city index wins; Nominatim only on
  a miss), and Nominatim search plus OSM picker tiles sit behind the
  `Online place lookup` settings toggle (`online_place_lookup_enabled`
  in the location_settings box, guarded by
  `test/online_place_lookup_test.dart`). The 0.9.30 recipe therefore
  drops the `Tracking` anti-feature the 0.9.29 pin still carried. When
  enabled, coordinates/queries/viewports can still be shared with
  OpenStreetMap services.
- Store listing metadata now lives in-repo at
  `fastlane/metadata/android/en-US/` (title, short/full descriptions
  disclosing the opt-in online place lookup, 512x512 icon, phone screenshots,
  changelogs for the published codes), and every bundled asset's licence
  is audited in `docs/ASSET_LICENSES.md` (AGPL app/project art, OFL fonts,
  AGPLv3 Swiss Ephemeris + `.se1`, LGD-derived geojson, shloka/city
  data). Keep both updated per release; `test/fastlane_metadata_test.dart`
  pins the listing contract.

Reproducible verification passes regardless of the `Tracking` disclosure
— it is an inclusion-policy matter, not a build-identity issue. The
updater removal changed APK bytes, so it shipped in the v0.9.27 release +
recipe bump above; the Play Core exclusion likewise changed APK bytes and
shipped in v0.9.28, and disabling the dependency metadata block shipped in
v0.9.29, and the opt-in/off-by-default online lookup shipped in v0.9.30
(dropping the `Tracking` label), and the `*10` ABI-split scheme shipped
in v0.9.31. Re-run the two-ABI `fdroid build` after every recipe
pin change, and the APK scanner after every dependency/ProGuard change.
