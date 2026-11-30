// Objective 4 and 5 on screen: run the three approaches on the labeled synthetic dataset.
import 'package:flutter/material.dart';

import '../engine/evaluation.dart';
import '../engine/matcher.dart';
import 'ui.dart';

class EngineTestScreen extends StatefulWidget {
  const EngineTestScreen({super.key});
  @override
  State<EngineTestScreen> createState() => _EngineTestScreenState();
}

class _EngineTestScreenState extends State<EngineTestScreen> {
  int seed = 2026;
  late Dataset data;
  late List<Metrics> results;

  @override
  void initState() {
    super.initState();
    _run();
  }

  void _run() {
    data = buildDataset(seed: seed);
    results = [for (final a in Approach.values) evaluate(a, data)];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: brandBar(),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 28), children: [
        const PageTitle('Engine test', sub: 'Objectives 4 and 5: three matching approaches on the same labeled data'),
        CardBox(
          color: const Color(0xFFF2F5FA),
          borderColor: Colors.transparent,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Synthetic dataset · seed $seed', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Wrap(spacing: 8, runSpacing: 8, children: [
              Pill('${data.cases.length} cases', color: C.primary),
              Pill('${data.count(Kind.truth)} true sightings', color: C.ok),
              Pill('${data.count(Kind.nickname)} nickname only', color: C.warn),
              Pill('${data.count(Kind.lookalike)} lookalikes', color: C.danger),
            ]),
            const SizedBox(height: 8),
            const Text('All people are invented. Every approach suggests the top 3 cases scoring 0.55 or more.',
                style: TextStyle(fontSize: 12.5, color: C.muted)),
          ]),
        ),
        _measure('Top three match accuracy', 'Correct case among the first three suggestions. Higher is better.',
            (m) => (m.top3Hits, m.trueTotal), true),
        _measure('False link rate', 'Lookalikes scored above the 0.55 threshold. Lower is better.',
            (m) => (m.falseLinks, m.lookalikeTotal), false),
        _measure('Nickname match rate', 'Nickname-only sightings with the correct case ranked first. Higher is better.',
            (m) => (m.nickHits, m.nickTotal), true),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => setState(() {
                seed++;
                _run();
              }),
              icon: const Icon(Icons.casino_outlined, size: 18),
              label: const Text('Try another dataset'),
            ),
          ),
          if (seed != 2026) ...[
            const SizedBox(width: 10),
            TextButton(onPressed: () => setState(() {
                  seed = 2026;
                  _run();
                }), child: const Text('Back to 2026')),
          ],
        ]),
        const Section('Sample sightings from the dataset'),
        for (final k in Kind.values) ...[
          for (final ls in data.sightings.where((s) => s.kind == k).take(2))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: CardBox(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  Pill(switch (k) { Kind.truth => 'True', Kind.nickname => 'Nickname', Kind.lookalike => 'Lookalike' },
                      color: switch (k) { Kind.truth => C.ok, Kind.nickname => C.warn, Kind.lookalike => C.danger }),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('${ls.sighting.summary.isEmpty ? ls.sighting.clothing : ls.sighting.summary} · ${ls.sighting.barangay}',
                        style: const TextStyle(fontSize: 13)),
                  ),
                ]),
              ),
            ),
        ],
      ]),
    );
  }

  Widget _measure(String title, String help, (int, int) Function(Metrics) get, bool higherBetter) {
    final vals = results.map(get).toList();
    final rates = vals.map((v) => v.$1 / v.$2).toList();
    final best = higherBetter ? rates.reduce((a, b) => a > b ? a : b) : rates.reduce((a, b) => a < b ? a : b);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: CardBox(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          Text(help, style: const TextStyle(fontSize: 12.5, color: C.muted)),
          const SizedBox(height: 12),
          for (var i = 0; i < results.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(
                    child: Text(results[i].approach.label,
                        style: TextStyle(fontSize: 13, fontWeight: rates[i] == best ? FontWeight.w700 : FontWeight.w500)),
                  ),
                  Text('${(rates[i] * 100).round()}%  (${vals[i].$1}/${vals[i].$2})',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: rates[i] == best ? C.primary : C.ink)),
                ]),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: rates[i],
                    minHeight: 10,
                    backgroundColor: const Color(0xFFE9ECF1),
                    color: results[i].approach == Approach.full ? C.primary : C.blue2.withValues(alpha: 0.55),
                  ),
                ),
              ]),
            ),
        ]),
      ),
    );
  }
}
