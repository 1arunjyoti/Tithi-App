# Tithi 0.9.28+57

- Removed embedded Google Play Core split-install classes (unused Flutter deferred-component stubs) flagged by F-Droid's APK scanner — no functional changes; the app still uses no Google Play Services
- F-Droid-ready release: reproducible builds verified byte-for-byte from source
- No in-app updater: updates come from F-Droid or the GitHub release page; place lookup/search uses OpenStreetMap (Tracking label on F-Droid), all Panchang calculations stay on-device
