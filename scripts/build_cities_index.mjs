#!/usr/bin/env node
// Rebuilds assets/data/cities.json.gz from the GeoNames gazetteer.
//
// Source files (all from https://download.geonames.org/export/dump/, CC-BY-4.0):
//   cities500.zip           -> cities500.txt
//   admin1CodesASCII.txt    (or admin1.txt from admin1.zip)
//
// Usage:
//   node scripts/build_cities_index.mjs <geonames-dump-dir>
//
// The output is deterministic: sorted by country/city/admin and gzipped at
// level 9. No population values are shipped; `rank` is a compact 0-5
// importance tier derived at build time from the administrative feature code
// (5 = national capital, 4 = first-order seat or major city) and, for lower
// tiers, from the source population bucket.

import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';

const geoDir = process.argv[2];
if (!geoDir) {
  console.error('Usage: node scripts/build_cities_index.mjs <geonames-dump-dir>');
  process.exit(1);
}

const readLines = (file) =>
  fs
    .readFileSync(path.join(geoDir, file), 'utf8')
    .split(/\r?\n/)
    .filter(Boolean);

// Admin1 code -> human-readable state/region name.
const admin1File = fs.existsSync(path.join(geoDir, 'admin1CodesASCII.txt'))
  ? 'admin1CodesASCII.txt'
  : 'admin1.txt';
const admin1 = new Map();
for (const line of readLines(admin1File)) {
  const parts = line.split('\t');
  if (parts.length < 3) continue;
  admin1.set(parts[0], parts[2] || parts[1] || '');
}

// Official renamed Indian cities that the GeoNames main/ASCII name still lags
// on. Keyed by the ASCII name emitted by cities500.txt.
const renameIN = new Map([
  ['Sholapur', 'Solapur'],
  ['Chikmagalur', 'Chikkamagaluru'],
  ['Tumkur', 'Tumakuru'],
  ['Madgaon', 'Margao'],
  ['Panjim', 'Panaji'],
  ['Navadwip', 'Nabadwip'],
  ['Naini Tal', 'Nainital'],
  ['Ooty', 'Udhagamandalam'],
]);

// Neighbourhood/quarter/abandoned/seasonal feature codes would label a user
// with an obscure locality instead of the city they are in.
const excludedCodes = new Set([
  'PPLX',
  'PPLQ',
  'PPLH',
  'PPLW',
  'PPLR',
  'PPLF',
]);

// Administrative importance from the GeoNames feature code.
const adminRank = {
  PPLC: 5,
  PPLCH: 5,
  PPLA: 4,
  PPLG: 4,
  PPLA2: 3,
  PPLA3: 2,
  PPLA4: 1,
  PPLA5: 1,
};

const cities = [];
for (const line of readLines('cities500.txt')) {
  const p = line.split('\t');
  const country = p[8];
  const featureCode = p[7];
  if (!country || excludedCodes.has(featureCode)) continue;

  let city = (p[2] || p[1] || '').trim();
  if (!city) continue;

  const adminName = admin1.get(`${country}.${p[10] || ''}`) || '';
  const lat = Number(p[4]);
  const lng = Number(p[5]);
  if (
    !Number.isFinite(lat) ||
    !Number.isFinite(lng) ||
    lat < -90 ||
    lat > 90 ||
    lng < -180 ||
    lng > 180
  ) {
    continue;
  }

  if (country === 'IN') {
    city = renameIN.get(city) || city;
    if (city === 'Aurangabad' && adminName === 'Maharashtra') {
      city = 'Chhatrapati Sambhajinagar';
    }
    if (city.startsWith('Kalimpong, ')) city = 'Kalimpong';
  }

  // Population is only read to assign an importance tier; it is not written
  // to the bundled index.
  const pop = Math.max(0, Math.round(Number(p[14]) || 0));
  const ar = adminRank[featureCode] || 0;
  let tier = ar;
  if (pop >= 1000000) tier = Math.max(tier, 4);
  else if (pop >= 250000) tier = Math.max(tier, 3);
  else if (pop >= 50000) tier = Math.max(tier, 2);
  else if (pop >= 10000) tier = Math.max(tier, 1);
  // National/first-order seats keep their administrative precedence even when
  // the town itself is small.
  const rank = ar >= 4 ? ar : Math.min(tier, 4);

  cities.push({ city, admin: adminName, country, lat, lng, rank });
}

cities.sort((a, b) => {
  const byCountry = a.country.localeCompare(b.country);
  if (byCountry !== 0) return byCountry;
  const byCity = a.city.localeCompare(b.city);
  if (byCity !== 0) return byCity;
  const byAdmin = a.admin.localeCompare(b.admin);
  if (byAdmin !== 0) return byAdmin;
  return b.rank - a.rank;
});

const json = JSON.stringify(cities);
const gz = zlib.gzipSync(Buffer.from(json, 'utf8'), { level: 9 });
const outPath = path.resolve('assets/data/cities.json.gz');
fs.writeFileSync(outPath, gz);

console.log(
  `Wrote ${outPath}: ${cities.length} places, ` +
    `${(json.length / 1048576).toFixed(2)} MB JSON, ` +
    `${(gz.length / 1048576).toFixed(2)} MB gzip`,
);
