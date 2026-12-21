# Tithi 0.9.36+62

- Fixes the F-Droid build: the bundled global city index is now plain `assets/data/cities.json` instead of gzip, which F-Droid's source scanner rejected; it is still decoded off the main thread
- Includes 0.9.35+61: home pull-to-refresh fetches a fresh device fix, landscape phones keep the compact layout, the festival countdown widget follows the current design, hero/timing widgets follow the place clock, and the global GeoNames offline city index is bundled (CC-BY-4.0)
- The Android exact-alarm permissions are removed (all scheduled notifications and widget alarms already use inexact modes)
- Version codes 622 (arm64-v8a) / 623 (x86_64) in the *10+digit ABI scheme
