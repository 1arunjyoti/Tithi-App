# Release Guide

Everything you need to remember when cutting a build of Tithi, with a
checklist to run before (and after) every release.

There is no in-app updater: F-Droid, Google Play, or a manually downloaded
GitHub release APK delivers updates. How you tag and name your assets
still directly determines whether users can upgrade — and whether the
upgrade they get is the one you intended.

---

## How updates reach users

Worth knowing once, because every rule below follows from it:

1. The app never checks for updates, downloads APKs, or requests package
   installation. F-Droid's reproducible-build recipe verifies and offers
   each release; GitHub users install the matching release asset manually.
2. Android refuses to install an APK whose `versionCode` is not higher
   than the installed one, so the `+N` build number must always increase.
3. Publish **both** ABI assets (`arm64-v8a` and `x86_64`) with the same
   signing key, and keep version names monotonic so the latest published
   release is always the intended upgrade.

Consequences: **the build number must always increase**, version names
must never go backwards, and the release assets must be the real release
APKs.

---

## Before every release

### Version and code

- [ ] `pubspec.yaml` `version:` uses `X.Y.Z+N`
- [ ] `+N` is **higher than every previously published release** (CI checks
      this against `gh release list` before it builds; a stale `+N` fails the
      run instead of shipping a downgrade no device installs)
- [ ] `+N` is higher than the `versionCode` already on Google Play
      (if you ship both — they must share one rising counter)
- [ ] The version **name** (`X.Y.Z`) has not gone backwards versus any
      published release
- [ ] `X.Y.Z` changed if there are user-visible changes; a same-name
      rebuild (`0.6.0+5` → `0.6.0+6`) is fine for hotfixes

### Pre-flight

- [ ] `flutter analyze` — no new issues
- [ ] `flutter test` — all green
- [ ] Release signing configured: `android/key.properties` exists, or
      `TITHI_RELEASE_STORE_FILE` / `_STORE_PASSWORD` / `_KEY_ALIAS` /
      `_KEY_PASSWORD` are set
- [ ] Working on the commit you intend to ship (`git status` clean)

### Build

- [ ] Build with the helper script — it bumps `+N` and prints the exact
      output path. Every flag combination:

      ```powershell
      .\build_release.ps1                  # APK, bumps build number (default)
      .\build_release.ps1 -Target Apk      # same, spelled out
      .\build_release.ps1 -Target AppBundle  # AAB only, for Play Store; bumps
      .\build_release.ps1 -Target Both     # APK + AAB for Play; bumps
      .\build_release.ps1 -NoBump          # APK, keep the current build number
      .\build_release.ps1 -Fast -NoBump    # arm64-only APK, one AOT compile;
                                           # fastest for device testing
      .\build_release.ps1 -SplitPerAbi     # one small APK per ABI
                                           # (~35-40 MB each); bumps
      .\build_release.ps1 -DryRun -NoBump  # print version/target, write and
                                           # build nothing
      .\build_release.ps1 -DryRun          # preview the number it would bump to
      .\build_release.ps1 -Target Both -NoBump -FlutterArgs @('--dart-define=ENV=prod')
      .\build_release.ps1 -Target Both -NoBump -- --dart-define=ENV=prod
                                           # the two lines above are equivalent:
                                           # extra args go to `flutter build`
      ```

      See the flag table under [build_release.ps1 flags](#build_releaseps1-flags)
      below for constraints (e.g. `-Fast` and `-SplitPerAbi` cannot be combined).

- [ ] APK is at
      `build/app/outputs/flutter-apk/tithi-X.Y.Z+N-release.apk`
- [ ] Install that APK on a real device and smoke-test it

#### `build_release.ps1` flags

Source of truth is the `param()` block at the top of `build_release.ps1`
(`Get-Help .\build_release.ps1 -Full` prints the same list):

| Flag | Values / default | Effect |
| --- | --- | --- |
| `-Target` | `Apk` (default), `AppBundle`, `Both` | Builds `flutter build apk`, `appbundle`, or both, always `--release` |
| `-NoBump` | switch, off by default | Keep the current `+N` in `pubspec.yaml`. Without it the script increments `+N` first and rolls the bump back if the build fails |
| `-Fast` | switch | APK leg only: adds `--target-platform android-arm64` (one AOT compile instead of four). No effect on an AppBundle leg |
| `-SplitPerAbi` | switch | APK leg only: adds `--split-per-abi` (one APK per ABI). No effect on an AppBundle leg |
| `-DryRun` | switch | Prints the version and target it would use (with the bumped `+N` unless `-NoBump`), then exits: no `pubspec.yaml` write, no build. Signing is still checked first |
| `-FlutterArgs` | string array, default empty | Extra arguments appended to every `flutter build` invocation (so with `-Target Both` they reach both the APK and the AAB build). Use `-FlutterArgs @('--dart-define=...')`, or `-- <args...>` when invoking from a PowerShell prompt |

Constraints:

- `-Fast` and `-SplitPerAbi` are mutually exclusive — the script throws
  before touching `pubspec.yaml`.
- `-Fast` / `-SplitPerAbi` are silently ignored for `AppBundle` builds;
  they only change the APK leg of `-Target Both`.
- Signing must be configured (`android/key.properties` or the
  `TITHI_RELEASE_*` env vars) before any flag combination proceeds —
  including `-DryRun` — so a build number is never consumed by a build
  that cannot sign.

### Publish

- [ ] Create the GitHub release with tag **`vX.Y.Z+N`** — exactly
      matching `pubspec.yaml`
- [ ] CI path: push the trigger tag **`vX.Y.Z+N--release`**. The workflow
      checks it against `pubspec.yaml`, builds both APKs and publishes the
      release under the clean `vX.Y.Z+N` tag (`--target` points at the
      tested commit). Never publish a release under the marker tag — the
      clean tag is what the F-Droid recipe's binary URLs and version
      checks expect.
- [ ] Release is **published**, not left as a draft (CI creates a draft,
      uploads both APKs, then publishes; an interrupted run leaves a draft
      that the next run repairs without re-tagging)
- [ ] Release is **not** marked as a pre-release (unless you intend
      nobody to receive it yet)
- [ ] Assets are `tithi-arm64-v8a-release.apk` and
      `tithi-x86_64-release.apk` for CI builds, or the universal
      `tithi-X.Y.Z+N-release.apk` from a local `build_release.ps1` run. Keep
      the ABI token in the name: the F-Droid recipe's binary URLs and
      manual downloaders pick assets by ABI token, and a name without one
      is treated as universal, so a renamed arm64-only build would be
      offered to every device
- [ ] Never reuse an existing tag for different bits. If a release is
      wrong, delete the whole release (tag included) and cut a new build
      number — users who already installed it have consumed that
      `versionCode`
- [ ] Write the concise public release body in
      **`.github/release-notes.md`**. Keep maintainer implementation details
      in `changelogs.md`; CI does not copy the changelog into the release.
      The file is validated before building and uploaded as the release body.
- [ ] Only the intended APKs are attached. An asset for a foreign ABI is
      ignored rather than installed, so a missing ABI leaves those devices
      with no update

### After publishing

- [ ] Open the release page and confirm the asset finished uploading
      (GitHub shows a digest once complete)
- [ ] On a device running the **previous** release: download the new
      APK from the release (or update via F-Droid), install it over the
      old build, and confirm the app reports the new version after restart
- [ ] There is no in-app updater by design; never document or test a
      self-update flow

---

## Versioning rules, in one place

| Rule | Why |
| --- | --- |
| `+N` must always increase | Android's `versionCode` gate; stores/F-Droid only offer higher codes |
| Never reset `+N` to 1 | A release tagged `v0.6.0+1` after `0.5.0+5` is a downgrade Android and stores reject (build 1 is not higher than 5) |
| Version name must not go backwards | `/releases/latest` returns the most *recently published* release; publishing `0.5.1+7` after `0.6.0+6` strands manual downloaders on 0.6.0 |
| Tag must include `+N` | The F-Droid recipe and release gates parse/match the monotonic build number |
| Asset name must end `-release.apk` | Preferred over other `.apk` assets (avoids installing a staging/debug build) |
| One signing key, forever | A differently-signed APK fails with `INSTALL_FAILED_UPDATE_INCOMPATIBLE` |

`build_release.ps1` handles the bump for you, which is the easiest way
to keep `+N` monotonic.

---

## Updates

There is **no in-app updater**. Do not re-add GitHub-release checking,
APK downloading, or package installing to the app: F-Droid policy forbids
self-updates that bypass store checks, and the app declares no
`REQUEST_INSTALL_PACKAGES` permission (`test/no_in_app_updater_test.dart`
pins this).

Updates are handled by the distribution channel the user installed from:

- **F-Droid:** F-Droid offers and installs the next reproducible build.
- **GitHub:** users manually download the matching `-release.apk` asset
  for their ABI and install it over the existing build (same signing key).
- **Google Play (if ever published):** Play offers the update; keep the
  Play `versionCode` on the same rising counter as `+N`.

If you rename or transfer the GitHub repository, update the release page
links and the F-Droid recipe `binary:`/`SourceCode:` URLs — installed
apps no longer look anything up at runtime.

---

## Google Play notes

- Keep the Play `versionCode` and the GitHub build number on the same
  rising counter, otherwise Play users can never upgrade in place.

---

## Rollback

You cannot push a lower build number to devices that already installed a
higher one — Android blocks it. So a rollback means a **forward** fix:

1. Fix the problem.
2. Bump `+N` (e.g. `0.6.1+7`).
3. Publish a new release.

The only way to serve an older build is to have users uninstall first,
which loses their data.

---

## Troubleshooting

| Symptom | Likely cause |
| --- | --- |
| Install fails / "app not installed" | Different signing key, or a build number lower than the installed one |
| "This release has no APK attached" | No `.apk` asset on the release, or no asset matches this device's ABI |
| "…has no APK for this device" | The release only carries another ABI (e.g. arm64 only, checked from x86_64). Publish both ABI assets or a universal APK |
| Installs the wrong APK | An asset name lost its ABI token, so it is treated as universal; or a staging/debug `.apk` was attached instead of a `-release.apk` |
| Download was corrupted | Re-download the asset; GitHub shows a SHA-256 digest on the release page to compare against |

---

## Reference

- No in-app updater (by design): `test/no_in_app_updater_test.dart`
- Native activity (edge-to-edge only): `android/app/src/main/kotlin/app/tithi/pro/MainActivity.kt`
- Release build: `build_release.ps1`, `android/app/build.gradle.kts`
