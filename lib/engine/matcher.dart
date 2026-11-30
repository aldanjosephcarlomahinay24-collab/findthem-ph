// The matching engine. It decides which POSSIBLE_MATCH edges to add when a
// sighting enters the graph. Plain Dart, so it runs in the app and in tests.
import 'dart:math';

import '../data/barangays.dart';
import '../models/records.dart';

/// Common Filipino nicknames for a given name.
const nicknames = <String, List<String>>{
  'juan': ['jun', 'juanito', 'johnny', 'jonjon'],
  'jose': ['pepe', 'joey', 'jojo'],
  'maria': ['mia', 'mary', 'maymay'],
  'roberto': ['obet', 'bert', 'berto'],
  'francisco': ['kiko', 'paco'],
  'antonio': ['tony', 'anton'],
  'angela': ['angge', 'angie'],
  'ricardo': ['carding', 'ricky'],
  'eduardo': ['edong', 'eddie'],
  'manuel': ['maning', 'manny'],
  'fernando': ['nando', 'fernan'],
  'rosario': ['charing', 'rose'],
  'teresita': ['tess', 'tessie'],
  'elizabeth': ['beth', 'liza'],
  'cristina': ['tina', 'tintin'],
  'patricia': ['patty', 'pat'],
  'ernesto': ['esting', 'erning'],
  'dolores': ['lolit', 'loleng'],
};

class MatchResult {
  final String caseId;
  final double name, description, proximity, time, total;
  final bool travelPossible;
  final List<String> reasons; // for the match
  final List<String> against; // against the match
  const MatchResult(this.caseId, this.name, this.description, this.proximity,
      this.time, this.total, this.travelPossible, this.reasons, this.against);
}

double jaroWinkler(String a, String b) {
  if (a == b) return 1;
  if (a.isEmpty || b.isEmpty) return 0;
  final range = max(0, max(a.length, b.length) ~/ 2 - 1);
  final aM = List.filled(a.length, false), bM = List.filled(b.length, false);
  var m = 0;
  for (var i = 0; i < a.length; i++) {
    for (var j = max(0, i - range); j < min(b.length, i + range + 1); j++) {
      if (!bM[j] && a[i] == b[j]) {
        aM[i] = bM[j] = true;
        m++;
        break;
      }
    }
  }
  if (m == 0) return 0;
  var t = 0, k = 0;
  for (var i = 0; i < a.length; i++) {
    if (!aM[i]) continue;
    while (!bM[k]) {
      k++;
    }
    if (a[i] != b[k]) t++;
    k++;
  }
  final jaro = (m / a.length + m / b.length + (m - t / 2) / m) / 3;
  var p = 0;
  while (p < min(4, min(a.length, b.length)) && a[p] == b[p]) {
    p++;
  }
  return jaro + p * 0.1 * (1 - jaro);
}

double nameScore(String heard, CaseReport c) {
  final h = heard.trim().toLowerCase();
  if (h.isEmpty) return 0;
  final given = c.givenName.toLowerCase(), nick = c.nickname.toLowerCase();
  if (h == given || (nick.isNotEmpty && h == nick)) return 1;
  if ((nicknames[given] ?? const []).contains(h)) return 0.95;
  final best = max(jaroWinkler(h, given), nick.isEmpty ? 0.0 : jaroWinkler(h, nick));
  return best >= 0.85 ? best : 0;
}

const _stop = {'a', 'an', 'the', 'on', 'in', 'with', 'and', 'of', 'his', 'her', 'left', 'right', 'has', 'wearing'};
Set<String> words(String s) => s
    .toLowerCase()
    .split(RegExp(r'[^a-z0-9]+'))
    .where((w) => w.length > 1 && !_stop.contains(w))
    .toSet();

/// Inverse document frequency of each mark word across the open cases,
/// so a rare detail ("birthmark") counts more than a common one ("scar").
Map<String, double> markIdf(Iterable<CaseReport> cases) {
  final df = <String, int>{};
  var n = 0;
  for (final c in cases) {
    n++;
    for (final w in words(c.marks)) {
      df[w] = (df[w] ?? 0) + 1;
    }
  }
  return {for (final e in df.entries) e.key: log((n + 1) / (e.value + 1)) + 1};
}

/// Age range a guess like "17", "teenage boy" or "elderly" stands for.
(int, int)? ageRange(String guess) {
  final g = guess.toLowerCase();
  final n = RegExp(r'\d+').firstMatch(g);
  if (n != null) {
    final a = int.parse(n.group(0)!);
    return (a - 3, a + 3);
  }
  if (g.contains('teen')) return (13, 19);
  if (g.contains('child') || g.contains('kid') || g.contains('bata')) return (0, 12);
  if (g.contains('elderly') || g.contains('old') || g.contains('senior') || g.contains('lolo') || g.contains('lola')) return (60, 110);
  if (g.contains('young adult')) return (18, 30);
  if (g.contains('adult')) return (20, 59);
  return null;
}

class DescriptionScore {
  final double score;
  final List<String> forMatch, against;
  const DescriptionScore(this.score, this.forMatch, this.against);
}

/// Compares age, height, hair, clothing and marks. Marks weigh the most.
/// Only the details the sighting actually gives are counted.
DescriptionScore descriptionScore(Sighting s, CaseReport c, Map<String, double> idf) {
  final parts = <(double, double)>[]; // (weight, score)
  final pro = <String>[], con = <String>[];

  final sm = words(s.marks), cm = words(c.marks);
  if (sm.isNotEmpty) {
    double w(String x) => idf[x] ?? (log(2) + 1);
    final total = sm.fold(0.0, (a, x) => a + w(x));
    final hit = sm.intersection(cm).fold(0.0, (a, x) => a + w(x));
    final v = total == 0 ? 0.0 : hit / total;
    parts.add((0.40, v));
    if (v >= 0.5) pro.add('Mark agrees: ${c.marks.toLowerCase()}');
    if (v == 0) con.add('Mark not in the case');
  }
  final sc = words(s.clothing), cc = words(c.clothing);
  if (sc.isNotEmpty) {
    final v = sc.intersection(cc).length / sc.length;
    parts.add((0.25, v));
    if (v >= 0.5) pro.add('Clothing agrees');
    if (v == 0) con.add('Clothing differs');
  }
  final r = ageRange(s.ageGuess);
  if (r != null) {
    final v = (c.age >= r.$1 && c.age <= r.$2) ? 1.0 : 0.0;
    parts.add((0.20, v));
    if (v == 1) pro.add('Age fits (${c.age})');
    if (v == 0) con.add('Age does not fit (${c.age})');
  }
  final sh = words(s.hair), ch = words(c.hair);
  if (sh.isNotEmpty) {
    final v = sh.intersection(ch).length / sh.length;
    parts.add((0.10, v));
    if (v == 0) con.add('Hair differs');
  }
  if (parts.isEmpty) return const DescriptionScore(0, [], []);
  final wsum = parts.fold(0.0, (a, p) => a + p.$1);
  final score = parts.fold(0.0, (a, p) => a + p.$1 * p.$2) / wsum;
  return DescriptionScore(score, pro, con);
}

double distanceKm(Barangay a, Barangay b) {
  const r = 6371.0;
  double rad(double d) => d * pi / 180;
  final dLat = rad(b.lat - a.lat), dLng = rad(b.lng - a.lng);
  final h = sin(dLat / 2) * sin(dLat / 2) +
      cos(rad(a.lat)) * cos(rad(b.lat)) * sin(dLng / 2) * sin(dLng / 2);
  return 2 * r * asin(sqrt(h));
}

/// Scores one sighting against one open case (Chapter 3, section 3.6).
MatchResult score(Sighting s, CaseReport c, [Map<String, double> idf = const {}]) {
  final pro = <String>[], con = <String>[];
  // Step 1: sex
  if (s.sex.isNotEmpty && s.sex != c.sex) {
    return MatchResult(c.id, 0, 0, 0, 0, 0, true, const [], const ['Sex does not match']);
  }
  // Step 2: name
  final n = nameScore(s.nameHeard, c);
  if (n == 1) pro.add('Name "${s.nameHeard}" matches');
  if (n == 0.95) pro.add('"${s.nameHeard}" is a nickname of ${c.givenName}');
  if (n > 0 && n < 0.95) pro.add('Name sounds like ${c.givenName}');
  if (s.nameHeard.trim().isNotEmpty && n == 0) con.add('Name "${s.nameHeard}" does not match');

  // Step 3: description
  final d = descriptionScore(s, c, idf);
  pro.addAll(d.forMatch);
  con.addAll(d.against);

  // Step 4: proximity
  final ba = findBarangay(s.barangay)!, bb = findBarangay(c.barangay)!;
  final km = distanceKm(ba, bb);
  final p = exp(-km / 4);
  pro.add(km < 0.1 ? 'Same barangay' : '${km.toStringAsFixed(1)} km from ${c.barangay}');

  // Step 5: time and travel plausibility
  final hours = s.seenAt.difference(c.lastSeen).inMinutes / 60;
  final t = hours < 0 ? 0.0 : exp(-hours / 96);
  var possible = true;
  if (hours < -1) possible = false;
  if (hours > 0 && km / hours > 40) possible = false;
  if (!possible) con.add('Travel time is impossible');
  if (possible && hours >= 0) pro.add('${hours.round()} h after last seen');

  // Step 6: combine (Table 11)
  final total = possible ? 0.35 * n + 0.30 * d.score + 0.20 * p + 0.15 * t : 0.0;
  return MatchResult(c.id, n, d.score, p, t, total, possible, pro, con);
}

/// Table 11 / section 3.6: a pair at or above 0.55 becomes a POSSIBLE_MATCH.
const matchThreshold = 0.55;

/// Ranks all open cases and keeps the top three above the threshold.
List<MatchResult> rankCases(Sighting s, Iterable<CaseReport> openCases) {
  final list = openCases.toList();
  final idf = markIdf(list);
  final all = list.map((c) => score(s, c, idf)).where((r) => r.total >= matchThreshold).toList()
    ..sort((a, b) => b.total.compareTo(a.total));
  return all.take(3).toList();
}

// ---------------------------------------------------------------- baselines
// The two simpler approaches the full engine is compared against (Objective 5).

/// Keyword search: share of the sighting's words that also appear in the case.
double keywordScore(Sighting s, CaseReport c) {
  final sw = words('${s.nameHeard} ${s.ageGuess} ${s.hair} ${s.marks} ${s.clothing}');
  if (sw.isEmpty) return 0;
  final cw = words('${c.givenName} ${c.surname} ${c.nickname} ${c.hair} ${c.marks} ${c.clothing}');
  return sw.intersection(cw).length / sw.length;
}

/// Attribute scoring: sex check plus age, height, hair, clothing and marks.
/// No nickname resolution, no distance, no time and no travel check.
double attributeScore(Sighting s, CaseReport c, Map<String, double> idf) {
  if (s.sex.isNotEmpty && s.sex != c.sex) return 0;
  return descriptionScore(s, c, idf).score;
}

enum Approach { keyword, attribute, full }

extension ApproachName on Approach {
  String get label => switch (this) {
        Approach.keyword => 'Keyword search',
        Approach.attribute => 'Attribute scoring',
        Approach.full => 'Full matching engine',
      };
}

/// Ranks open cases with one approach; returns the top three at or above the threshold.
List<(String, double)> suggest(Approach a, Sighting s, List<CaseReport> open, Map<String, double> idf) {
  final scored = <(String, double)>[
    for (final c in open)
      (c.id, switch (a) {
        Approach.keyword => keywordScore(s, c),
        Approach.attribute => attributeScore(s, c, idf),
        Approach.full => score(s, c, idf).total,
      })
  ].where((x) => x.$2 >= matchThreshold).toList()
    ..sort((x, y) => y.$2.compareTo(x.$2));
  return scored.take(3).toList();
}
