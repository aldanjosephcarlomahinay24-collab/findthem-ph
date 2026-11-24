// A sample of Cebu City barangays for the prototype.
// Coordinates are approximate barangay centers. The PSGC codes here are
// placeholders: replace them with the official PSA list before testing.

class Barangay {
  final String name;
  final String psgc;
  final double lat;
  final double lng;
  final String station;
  const Barangay(this.name, this.psgc, this.lat, this.lng, this.station);
}

const stations = ['Police Station 1 (sample)', 'Police Station 2 (sample)', 'Police Station 3 (sample)'];

const barangays = <Barangay>[
  Barangay('Lahug', 'SAMPLE-01', 10.3330, 123.8980, 'Police Station 1 (sample)'),
  Barangay('Apas', 'SAMPLE-02', 10.3370, 123.9050, 'Police Station 1 (sample)'),
  Barangay('Kasambagan', 'SAMPLE-03', 10.3300, 123.9100, 'Police Station 1 (sample)'),
  Barangay('Banilad', 'SAMPLE-04', 10.3450, 123.9120, 'Police Station 2 (sample)'),
  Barangay('Talamban', 'SAMPLE-05', 10.3670, 123.9150, 'Police Station 2 (sample)'),
  Barangay('Mabolo', 'SAMPLE-06', 10.3180, 123.9120, 'Police Station 2 (sample)'),
  Barangay('Capitol Site', 'SAMPLE-07', 10.3160, 123.8910, 'Police Station 3 (sample)'),
  Barangay('Guadalupe', 'SAMPLE-08', 10.3200, 123.8850, 'Police Station 3 (sample)'),
];

/// Finds a barangay by name. Accepts "Brgy." in front and any letter case.
Barangay? findBarangay(String raw) {
  final key = raw
      .trim()
      .toLowerCase()
      .replaceFirst(RegExp(r'^(brgy\.?|barangay)\s*'), '');
  for (final b in barangays) {
    if (b.name.toLowerCase() == key) return b;
  }
  return null;
}
