# Tithi 0.9.27+56

- F-Droid-ready release: builds are reproducible and verified byte-for-byte from source, with no proprietary location libraries (vendored Google Play Services-free geolocator using Android LocationManager)
- Removed the in-app updater: the app no longer downloads or installs updates itself and requests no install permission — updates come from F-Droid or the GitHub release page
- Privacy: place lookup and search use OpenStreetMap Nominatim and the location picker loads OpenStreetMap tiles (labelled Tracking on F-Droid); all Panchang calculations stay on-device
- Includes the 0.9.26 fixes: live moon disc, Amavasya/Purnima day markers, theming polish
