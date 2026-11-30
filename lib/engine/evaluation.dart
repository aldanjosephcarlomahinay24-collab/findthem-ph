// Objective 4 and 5: a labeled synthetic dataset, and the comparison of the
// three matching approaches on it. All people here are invented.
//
// Dataset: 60 cases and 90 sightings.
//   40 true sightings      (the correct case is known)
//   20 nickname-only       (only a nickname such as "Jun" or "Angge", plus place and time)
//   30 lookalikes          (similar person, but no case is correct)
//
// Measures, as defined in Chapter 1 and 3:
//   Top three match accuracy: true sightings with the correct case in the top three suggestions
//   False link rate:          lookalikes scored at or above the 0.55 match threshold
//   Nickname match rate:      nickname-only sightings with the correct case ranked first
import 'dart:math';

import '../data/barangays.dart';
import '../models/records.dart';
import 'matcher.dart';

enum Kind { truth, nickname, lookalike }

class LabeledSighting {
  final Sighting sighting;
  final Kind kind;
  final String? caseId; // the correct case, or null for a lookalike
  const LabeledSighting(this.sighting, this.kind, this.caseId);
}

class Dataset {
  final List<CaseReport> cases;
  final List<LabeledSighting> sightings;
  const Dataset(this.cases, this.sightings);
  int count(Kind k) => sightings.where((s) => s.kind == k).length;
}

class Metrics {
  final Approach approach;
  final int top3Hits, trueTotal, falseLinks, lookalikeTotal, nickHits, nickTotal;
  const Metrics(this.approach, this.top3Hits, this.trueTotal, this.falseLinks, this.lookalikeTotal, this.nickHits, this.nickTotal);
  double get top3 => top3Hits / trueTotal;
  double get falseLinkRate => falseLinks / lookalikeTotal;
  double get nicknameRate => nickHits / nickTotal;
}

const _given = <(String, String)>[
  ('Juan', 'M'), ('Jose', 'M'), ('Roberto', 'M'), ('Francisco', 'M'), ('Antonio', 'M'), ('Ricardo', 'M'),
  ('Eduardo', 'M'), ('Manuel', 'M'), ('Fernando', 'M'), ('Ernesto', 'M'), ('Mark', 'M'), ('Paolo', 'M'),
  ('Maria', 'F'), ('Angela', 'F'), ('Rosario', 'F'), ('Teresita', 'F'), ('Elizabeth', 'F'), ('Cristina', 'F'),
  ('Patricia', 'F'), ('Dolores', 'F'), ('Joy', 'F'), ('Kristine', 'F'),
];
const _surnames = ['Dela Cruz', 'Santos', 'Reyes', 'Garcia', 'Lim', 'Bautista', 'Villanueva', 'Ramos', 'Aquino',
  'Mendoza', 'Torres', 'Flores', 'Gonzales', 'Castillo', 'Navarro', 'Alcantara', 'Ybanez', 'Cabahug', 'Sarmiento', 'Pacana'];
const _marks = ['mole on left cheek', 'scar on right knee', 'tattoo of a cross on left arm', 'birthmark on neck',
  'missing front tooth', 'wears thick glasses', 'walks with a cane', 'burn mark on right hand', 'dimples on both cheeks',
  'scar above left eyebrow', 'braces on teeth', 'pierced left ear'];
const _hair = ['black short', 'black long', 'brown curly', 'gray short', 'black buzz cut', 'dyed blonde'];
const _colors = ['gray', 'red', 'blue', 'white', 'black', 'yellow', 'green', 'maroon'];
const _tops = ['hoodie', 'shirt', 'school uniform', 'polo', 'jacket', 'blouse', 'jersey'];
const _bottoms = ['shorts', 'jeans', 'skirt', 'pants', 'slippers', 'sneakers'];

String _ageWord(int age) => age <= 12 ? 'child' : age <= 19 ? 'teenage' : age >= 60 ? 'elderly' : 'adult';

/// Same seed, same dataset, so the results can be repeated and reported.
Dataset buildDataset({int seed = 2026, DateTime? now}) {
  final r = Random(seed);
  final t0 = now ?? DateTime(2026, 11, 23, 11, 0);
  T pick<T>(List<T> xs) => xs[r.nextInt(xs.length)];

  final cases = <CaseReport>[];
  for (var i = 0; i < 60; i++) {
    final g = pick(_given);
    final age = 6 + r.nextInt(75);
    final nick = (nicknames[g.$1.toLowerCase()] ?? const <String>[]);
    cases.add(CaseReport(
      id: 'ds:$i',
      givenName: g.$1,
      surname: pick(_surnames),
      // most reports leave the nickname blank, which is what makes "Jun" hard
      nickname: nick.isNotEmpty && r.nextDouble() < 0.2 ? nick.first[0].toUpperCase() + nick.first.substring(1) : '',
      sex: g.$2,
      age: age,
      heightCm: age < 13 ? 110 + r.nextInt(40) : 145 + r.nextInt(35),
      hair: pick(_hair),
      marks: pick(_marks),
      clothing: '${pick(_colors)} ${pick(_tops)}, ${pick(_colors)} ${pick(_bottoms)}',
      barangay: pick(barangays).name,
      lastSeen: t0.subtract(Duration(hours: 24 + r.nextInt(216))),
      reporterName: 'Sample reporter',
      reporterPhone: '09170000000',
    ));
  }

  final out = <LabeledSighting>[];
  var n = 0;
  Sighting make(CaseReport base, {required String name, required String marks, required String clothing,
      required String age, required String hair, required String brgy, required DateTime at, required String sex}) {
    return Sighting(id: 'dss:${n++}', barangay: brgy, seenAt: at, sex: sex, ageGuess: age, hair: hair,
        nameHeard: name, marks: marks, clothing: clothing, source: 'Synthetic');
  }

  DateTime after(CaseReport c, int minH, int maxH) {
    final at = c.lastSeen.add(Duration(hours: minH + r.nextInt(maxH - minH + 1)));
    return at.isAfter(t0) ? t0 : at;
  }

  // 40 true sightings: real details, told the way a witness tells them.
  final order = List<int>.generate(60, (i) => i)..shuffle(r);
  for (final i in order.take(40)) {
    final c = cases[i];
    final nameRoll = r.nextDouble();
    final name = nameRoll < 0.4
        ? c.givenName
        : nameRoll < 0.55
            ? c.givenName.substring(0, c.givenName.length - 1) // a misheard ending, e.g. "Rosari"
            : '';
    final markWords = c.marks.split(' ');
    out.add(LabeledSighting(
        make(c,
            name: name,
            marks: r.nextDouble() < 0.8 ? (markWords..removeAt(markWords.length > 2 ? 1 : 0)).join(' ') : '',
            clothing: r.nextDouble() < 0.7 ? c.clothing.split(',').first.trim() : '',
            age: r.nextBool() ? 'about ${c.age + r.nextInt(5) - 2}' : _ageWord(c.age),
            hair: r.nextDouble() < 0.3 ? c.hair : '',
            brgy: r.nextBool() ? c.barangay : pick(barangays).name,
            at: after(c, 1, 72),
            sex: c.sex),
        Kind.truth,
        c.id));
  }

  // 20 nickname-only sightings: a nickname, a rough age, a place and a time.
  final withNick = cases.where((c) => nicknames.containsKey(c.givenName.toLowerCase()) && c.nickname.isEmpty).toList()..shuffle(r);
  for (final c in withNick.take(20)) {
    out.add(LabeledSighting(
        make(c,
            name: pick(nicknames[c.givenName.toLowerCase()]!),
            marks: '',
            clothing: '',
            age: _ageWord(c.age),
            hair: '',
            brgy: r.nextBool() ? c.barangay : pick(barangays).name,
            at: after(c, 1, 48),
            sex: c.sex),
        Kind.nickname,
        c.id));
  }

  // 30 lookalikes: same sex and age group as a real case, similar clothes, but not that person.
  for (var k = 0; k < 30; k++) {
    final c = pick(cases);
    final color = c.clothing.split(' ').first;
    final otherMark = pick(_marks.where((m) => m != c.marks).toList());
    out.add(LabeledSighting(
        make(c,
            name: r.nextDouble() < 0.3 ? pick(_given.where((g) => g.$2 == c.sex && g.$1 != c.givenName).toList()).$1 : '',
            marks: r.nextDouble() < 0.6 ? otherMark : '',
            clothing: '$color ${pick(_tops)}',
            age: _ageWord(c.age),
            hair: r.nextDouble() < 0.4 ? c.hair : '',
            brgy: pick(barangays).name,
            at: () {
              final at = c.lastSeen.add(Duration(hours: r.nextInt(144) - 48));
              return at.isAfter(t0) ? t0 : at;
            }(),
            sex: c.sex),
        Kind.lookalike,
        null));
  }
  return Dataset(cases, out);
}

/// Runs one approach over the whole dataset.
Metrics evaluate(Approach a, Dataset d) {
  final idf = markIdf(d.cases);
  var top3 = 0, trueN = 0, falseL = 0, lookN = 0, nick = 0, nickN = 0;
  for (final ls in d.sightings) {
    final sug = suggest(a, ls.sighting, d.cases, idf);
    switch (ls.kind) {
      case Kind.truth:
        trueN++;
        if (sug.any((x) => x.$1 == ls.caseId)) top3++;
      case Kind.nickname:
        nickN++;
        if (sug.isNotEmpty && sug.first.$1 == ls.caseId) nick++;
      case Kind.lookalike:
        lookN++;
        if (sug.isNotEmpty) falseL++;
    }
  }
  return Metrics(a, top3, trueN, falseL, lookN, nick, nickN);
}
