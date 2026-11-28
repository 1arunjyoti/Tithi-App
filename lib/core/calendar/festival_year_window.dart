/// Gregorian years the bundled ephemeris can resolve.
///
/// The all-festivals list and the calendar's year picker both clamp to this
/// window; outside it the engine has no data. Keep the two in sync.
const int kFestivalFirstYear = 1976;
const int kFestivalLastYear = 2076;
