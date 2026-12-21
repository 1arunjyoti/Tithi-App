# Asset licences

Audit of every non-code asset bundled with Tithi or shipped in this
repository, for F-Droid's inclusion review (assets must be libre and
redistributable). **Rule for maintainers:** a new binary asset may only be
merged with an entry here — source, licence, and licence text in-repo for
third-party material. Unrecorded provenance is treated as a blocker, not
an oversight.

## App code and project data — AGPL-3.0-only

- First-party Dart/Kotlin/Gradle source in this repository: **GNU Affero
  General Public License v3 only (AGPL-3.0-only)** (root
  [`LICENSE`](../LICENSE) file; recipe `License: AGPL-3.0-only`).
  Vendored third-party packages keep their own licences — see
  `packages/jyotish/NOTICE` for the Swiss Ephemeris choice below and the
  `geolocator_android` entry under Third-party dependencies.
- Project-authored data compiled or curated for the app, distributed
  under the same AGPL-3.0-only terms:
  - `assets/festivals.json` — festival calendar rules (project-authored).
  - `assets/data/shlokas.json` — 397 daily-wisdom entries. The verses are
    from classical Sanskrit texts (public-domain source texts, credited
    per entry in the `source` field); transliterations and the
    English/Hindi translations bundled alongside them are
    project-contributed data under AGPL-3.0-only. Do not copy
    translations from a copyrighted edition without recording permission
    here.

## GeoNames city index — CC-BY-4.0

- `assets/data/cities.json.gz` — global city index
  (city, admin/state, country, lat/lng, and a compact importance `rank`)
  used as the offline reverse-geocoding and place-search index. Generated
  by `scripts/build_cities_index.mjs` from the GeoNames dump
  (`cities500.txt` + `admin1CodesASCII.txt`, CC-BY-4.0; licence text in
  `assets/licenses/CC-BY-4.0.txt`), with current official Indian city
  names applied. No population values are shipped.

## Swiss Ephemeris — AGPLv3 (Astrodienst AG, dual-licensed)

- **What:** the C ephemeris library compiled into `libswisseph.so`
  (`packages/jyotish/native/swisseph/swisseph-master/src/`) and the data
  files `assets/ephe/seas_18.se1`, `semo_18.se1`, `sepl_18.se1`.
- **Licence:** Swiss Ephemeris is dual-licensed by Astrodienst AG —
  AGPLv3 (free) or a paid Professional License. This project uses the
  **AGPLv3** option (recorded 2026-10-25), which is why the app as a
  whole is AGPL-3.0-only.
- **Texts:** `packages/jyotish/native/swisseph/swisseph-master/LICENSE`
  preserved verbatim, plus `packages/jyotish/NOTICE` (choice rationale,
  upstream MIT wrapper notice in `LICENSE-MIT-upstream`).

## Fonts — SIL Open Font License 1.1

All 49 bundled `.ttf` files under `assets/fonts/` are OFL-licensed;
each family ships its licence text in `assets/licenses/`:

| Family | Licence text |
| --- | --- |
| Newsreader | `assets/licenses/OFL-Newsreader.txt` |
| Tiro Devanagari Hindi / Sanskrit, Tiro Bangla, Tiro Tamil, Tiro Telugu | `OFL-Tiro*.txt` (one per family) |
| Noto Serif Malayalam | `assets/licenses/OFL-NotoSerifMalayalam.txt` |
| Noto Sans Devanagari / Bengali / Tamil / Telugu / Malayalam | `OFL-NotoSans*.txt` (one per family) |
| Plus Jakarta Sans | `assets/licenses/OFL-PlusJakartaSans.txt` |
| Space Grotesk | `assets/licenses/OFL-SpaceGrotesk.txt` |

Fonts are bundled as files (never fetched at runtime) and declared in
`pubspec.yaml`; keep the family names in sync with `AppTypography`.

## Project artwork — AGPL-3.0-only (originals by the maintainer)

These are original project artwork (git history: maintainer commits),
distributed under AGPL-3.0-only with the app. No stock or third-party
imagery is bundled.

- Launcher/splash/drawer art: `assets/icons/logo_transparent.png`,
  `assets/icons/app_drawer_image.png`, `assets/splash/splash_icon.png`,
  `assets/images/logo_image*.jpg/png`.
- Festival illustrations: `assets/images/festival/*.webp`
  (durga_puja, dussehra, shri_ganesh). `scripts/compress_festival_images.py`
  only re-encodes/resizes; it does not change provenance or licence.
  **Gate:** externally sourced festival art must not be merged without a
  source + licence entry here (and a licence text where required) —
  see `docs/FESTIVAL_ARTWORK_GUIDE.md` budget rules.
- Store screenshots in `assets/screenshots/` and the copies under
  `fastlane/metadata/android/en-US/images/` are captures of the app UI
  made by the maintainer (not bundled in the APK). The F-Droid listing
  icon is resized from `assets/icons/logo_transparent.png`.

## Map data derived from LGD boundaries

- `assets/map_data/india_boundary.geojson` — India's national outline
  used by the location-picker overlay. **Built by the maintainer for
  this project** by dissolving LGD (Local Government Directory) state +
  UT polygons into a single-country outline (provenance recorded in the
  file itself, feature `properties.source`). The geometry is factual
  administrative boundary data; this compilation is distributed under
  AGPL-3.0-only above, while the underlying LGD polygons remain subject
  to LGD/data.gov.in terms.

## Third-party dependencies (not repo assets)

Pub dependencies keep their own licences (`pubspec.lock`); two carry
data worth naming for reviewers:

- Vendored `packages/geolocator_android` (fork of Baseflow's plugin with
  the Play Services fused provider removed): **MIT** — upstream
  `LICENSE` (© 2018 Baseflow) preserved in that directory; the fork adds
  no additional licence terms.
- `timezone_finder` bundles timezone boundary data under the **ODbL**.
- Map tiles and Nominatim are network services (OpenStreetMap), credited
  in-app; see the recipe's `AntiFeatures: Tracking` disclosure. Tiles are
  fetched at runtime, never bundled.
