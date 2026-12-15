#!/usr/bin/env bash
# Pub-cache patches for reproducible builds. Applied identically by:
#   - .github/workflows/ci.yml (upstream signed release build), and
#   - the F-Droid fdroiddata recipe (verification rebuild, docs/FDROID_REPRODUCIBLE_BUILD.md).
# Both sides must patch the same files the same way or the APKs diverge.
# (geolocator_android is vendored GMS-free under packages/, not patched here.)
set -euo pipefail

pub_cache="${1:?usage: patch_pub_cache_repro.sh <PUB_CACHE>}"

patched=0
for cmake in "$pub_cache"/hosted/pub.dev/jni-*/src/CMakeLists.txt; do
  [ -f "$cmake" ] || continue
  if grep -q -- "--build-id=none" "$cmake"; then
    continue
  fi
  # jni's libdartjni.so otherwise gets an NDK build-id derived from the
  # build path, which differs between GitHub Actions and the F-Droid
  # buildserver even when everything else matches.
  sed -i 's/"-Wl,-z,max-page-size=16384"/"-Wl,-z,max-page-size=16384" "-Wl,--build-id=none"/' "$cmake"
  grep -q -- "--build-id=none" "$cmake"
  patched=$((patched + 1))
done

if [ "$patched" -eq 0 ] && ! grep -rq -- "--build-id=none" "$pub_cache"/hosted/pub.dev/jni-*/src/CMakeLists.txt 2>/dev/null; then
  echo "::error::jni CMakeLists.txt not found under $pub_cache/hosted/pub.dev/ - pub get must run before this patch." >&2
  exit 1
fi

echo "patch_pub_cache_repro: patched $patched jni CMakeLists.txt file(s) under $pub_cache"
