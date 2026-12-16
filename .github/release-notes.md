# Tithi 0.9.30+59

- Online place lookup is now opt-in and off by default (Settings): reverse geocoding is offline-first (bundled city index first, OpenStreetMap Nominatim only on a miss when enabled), picker search uses the bundled index while off, and map tiles load only when enabled — fresh installs make no place-service network calls
- Privacy policy (in-app and website) corrected to disclose the online lookup behaviour accurately; core Panchang stays fully on-device/offline
- Store listing fixes: festival count corrected to 128, licence wording aligned to AGPL-3.0-only
- No functional changes to calculations; updates come from F-Droid/GitHub (no in-app updater)
