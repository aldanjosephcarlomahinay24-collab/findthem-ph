// Objective 4 and 5: the dataset has the planned shape, and every approach can be measured.
import 'package:findthem/engine/evaluation.dart';
import 'package:findthem/engine/matcher.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('dataset has 60 cases and 90 sightings: 40 true, 20 nickname-only, 30 lookalikes', () {
    final d = buildDataset();
    expect(d.cases.length, 60);
    expect(d.sightings.length, 90);
    expect(d.count(Kind.truth), 40);
    expect(d.count(Kind.nickname), 20);
    expect(d.count(Kind.lookalike), 30);
  });

  test('the same seed gives the same dataset, so results can be repeated', () {
    final a = buildDataset(), b = buildDataset();
    expect(a.sightings.map((s) => s.sighting.summary).toList(), b.sightings.map((s) => s.sighting.summary).toList());
  });

  test('all three approaches produce the three measures', () {
    final d = buildDataset();
    for (final a in Approach.values) {
      final m = evaluate(a, d);
      // ignore: avoid_print
      print('${a.label.padRight(22)} top3 ${m.top3Hits}/${m.trueTotal}  false links ${m.falseLinks}/${m.lookalikeTotal}  nickname ${m.nickHits}/${m.nickTotal}');
      expect(m.top3, inInclusiveRange(0, 1));
      expect(m.falseLinkRate, inInclusiveRange(0, 1));
      expect(m.nicknameRate, inInclusiveRange(0, 1));
    }
  });
}
