# Tithi 0.9.35+61

- Home pull-to-refresh now fetches a fresh device location and recomputes the panchang when the place has moved, with a damped sunrise-accent pull indicator
- Landscape phones keep the compact layout (tablet layouts require a shortest side of at least 600dp), with home content capped at the 800dp reading width
- Android festival countdown widget migrated to the current app design: compact rows with a tinted day-count pill, localized header/empty copy, ISO dates, and day counts in the place clock's time zone and numbering system
- Hero and timing home-screen widgets now follow the place clock instead of the device date, and timing anchors compare as instants so the "now" marker appears correctly
- Global offline city index rebuilt from the current GeoNames dump (`cities.json.gz`, CC-BY-4.0, decoded lazily off the main thread); opted-in online place lookup now takes precedence with the offline index as fallback
