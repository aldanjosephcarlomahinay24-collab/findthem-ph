// Case page. Residents see the public part; moderators also see the reporter.
import 'package:flutter/material.dart';

import '../data/barangays.dart';
import '../models/graph.dart';
import '../models/records.dart';
import '../viewmodels/graph_view_model.dart';
import 'share_screen.dart';
import 'sighting_screen.dart';
import 'ui.dart';

class CaseScreen extends StatelessWidget {
  final GraphViewModel vm;
  final String caseId;
  const CaseScreen({super.key, required this.vm, required this.caseId});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final c = vm.cases[caseId]!;
        final now = vm.clock();
        final edges = vm.edgesOf(caseId);
        final sightings = vm.sightingsOf(caseId);
        String label(String id) => vm.nodes[id]!.label;
        return Scaffold(
          appBar: brandBar(actions: [
              vm.isModerator ? const BandPill('Moderator view', Icons.shield_outlined) : const BandPill('Public view', Icons.public),
            ]),
          body: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 28), children: [
            CardBox(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: C.primary.withValues(alpha: 0.10),
                    child: Text(c.givenName[0], style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: C.primary)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(c.displayName, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: C.ink)),
                      const SizedBox(height: 4),
                      Pill(switch (c.status) { CaseStatus.open => 'Open', CaseStatus.found => 'Found', CaseStatus.closed => 'Closed' },
                          color: switch (c.status) { CaseStatus.open => C.warn, CaseStatus.found => C.ok, CaseStatus.closed => C.muted }),
                    ]),
                  ),
                ]),
                const SizedBox(height: 12),
                _kv('Sex, age', '${c.sex == 'M' ? 'Male' : 'Female'}, ${c.age}'),
                if (c.heightCm != null) _kv('Height', '${c.heightCm} cm'),
                if (c.hair.isNotEmpty) _kv('Hair', c.hair),
                if (c.marks.isNotEmpty) _kv('Marks', c.marks),
                if (c.clothing.isNotEmpty) _kv('Clothing', c.clothing),
                _kv('Last seen', '${c.barangay} · ${ago(c.lastSeen, now)}'),
              ]),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ShareScreen(vm: vm, caseId: caseId))),
                  icon: const Icon(Icons.ios_share, size: 18),
                  label: const Text('Share'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SightingScreen(vm: vm))),
                  icon: const Icon(Icons.visibility_outlined, size: 18),
                  label: const Text('I saw them'),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                ),
              ),
            ]),
            const Section('Case tracker'),
            CardBox(child: CaseTracker(events: vm.history[caseId] ?? const [], status: c.status, now: now)),
            if (vm.isModerator) ...[
              const Section('Update status (moderators only)'),
              Row(children: [
                if (c.status != CaseStatus.found)
                  Expanded(
                    child: FilledButton(
                      onPressed: () => vm.setCaseStatus(caseId, CaseStatus.found),
                      style: FilledButton.styleFrom(backgroundColor: C.ok, minimumSize: const Size.fromHeight(46)),
                      child: const Text('Mark as found'),
                    ),
                  ),
                if (c.status != CaseStatus.found) const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => vm.setCaseStatus(caseId, c.status == CaseStatus.open ? CaseStatus.closed : CaseStatus.open),
                    child: Text(c.status == CaseStatus.open ? 'Close case' : 'Reopen case'),
                  ),
                ),
              ]),
            ],
            const SizedBox(height: 12),
            SizedBox(height: 150, child: BarangayMap(highlight: c.barangay, sightingBarangays: sightings.map((s) => s.barangay).toList())),
            if (vm.isModerator) ...[
              const Section('Reporter (moderators only)'),
              CardBox(
                borderColor: const Color(0xFFDCCBE6),
                color: const Color(0xFFF7F1FA),
                child: Row(children: [
                  const Icon(Icons.lock_outline, size: 18, color: C.private),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('${c.reporterName} · ${c.reporterPhone}',
                        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: C.ink)),
                  ),
                ]),
              ),
            ],
            Section('Connections in the graph (${edges.length})'),
            CardBox(
              child: Column(children: [
                for (final e in edges)
                  EdgeRow(edge: e, fromLabel: e.from == caseId ? 'Case' : label(e.from), toLabel: e.to == caseId ? 'Case' : label(e.to)),
              ]),
            ),
            if (!vm.isModerator)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('Reporter details are hidden. Only police moderators can see them.',
                    style: TextStyle(fontSize: 12, color: C.muted)),
              ),
            Section('Sightings (${sightings.length})'),
            if (sightings.isEmpty)
              const CardBox(child: Text('No sightings yet.', style: TextStyle(color: C.muted, fontSize: 13))),
            for (final s in sightings) ...[
              CardBox(
                child: Row(children: [
                  const Icon(Icons.visibility_outlined, color: Color(0xFFE07A1F), size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${s.barangay} · ${ago(s.seenAt, now)}', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                      Text(s.summary, style: const TextStyle(fontSize: 12.5, color: C.muted)),
                    ]),
                  ),
                  Pill(s.status.name, color: s.status == SightingStatus.verified ? C.ok : C.warn),
                ]),
              ),
              const SizedBox(height: 8),
            ],
          ]),
        );
      },
    );
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 82, child: Text(k, style: const TextStyle(fontSize: 12.5, color: C.muted))),
          Expanded(child: Text(v, style: const TextStyle(fontSize: 13, color: C.ink, fontWeight: FontWeight.w500))),
        ]),
      );
}

/// A small schematic map of the sample barangays (no map tiles needed).
class BarangayMap extends StatelessWidget {
  final String highlight;
  final List<String> sightingBarangays;
  const BarangayMap({super.key, required this.highlight, this.sightingBarangays = const []});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: CustomPaint(painter: _MapPainter(highlight, sightingBarangays), child: const SizedBox.expand()),
      );
}

class _MapPainter extends CustomPainter {
  final String highlight;
  final List<String> sightings;
  _MapPainter(this.highlight, this.sightings);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFEAF1F7));
    final grid = Paint()
      ..color = const Color(0xFFD9E4EE)
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 28) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (var y = 0.0; y < size.height; y += 28) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    const minLat = 10.310, maxLat = 10.372, minLng = 123.880, maxLng = 123.922;
    Offset pos(Barangay b) => Offset(
          18 + (b.lng - minLng) / (maxLng - minLng) * (size.width - 36),
          14 + (maxLat - b.lat) / (maxLat - minLat) * (size.height - 28),
        );
    final home = findBarangay(highlight);
    for (final s in sightings) {
      final b = findBarangay(s);
      if (b == null || home == null) continue;
      final dash = Paint()
        ..color = const Color(0xFFE07A1F)
        ..strokeWidth = 2;
      canvas.drawLine(pos(home), pos(b), dash);
    }
    for (final b in barangays) {
      final isHome = b.name == highlight;
      final isSeen = sightings.contains(b.name);
      final p = pos(b);
      final color = isHome ? C.primary : (isSeen ? const Color(0xFFE07A1F) : const Color(0xFF9AA8B8));
      canvas.drawCircle(p, isHome || isSeen ? 7 : 4, Paint()..color = color);
      if (isHome || isSeen) canvas.drawCircle(p, 12, Paint()..color = color.withValues(alpha: 0.18));
      final tp = TextPainter(
        text: TextSpan(
          text: b.name,
          style: TextStyle(fontFamily: 'Inter', fontSize: isHome || isSeen ? 11 : 9.5, fontWeight: isHome || isSeen ? FontWeight.w700 : FontWeight.w500, color: isHome || isSeen ? C.ink : C.muted),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, p + const Offset(9, -6));
    }
  }

  @override
  bool shouldRepaint(covariant _MapPainter old) => old.highlight != highlight || old.sightings.length != sightings.length;
}

String nodeLabel(GraphViewModel vm, String id) => vm.nodes[id]?.label ?? id;
NodeType nodeTypeOf(GraphViewModel vm, String id) => vm.nodes[id]!.type;

/// Vertical timeline of a case, like a parcel tracker.
class CaseTracker extends StatelessWidget {
  final List<CaseEvent> events;
  final CaseStatus status;
  final DateTime now;
  const CaseTracker({super.key, required this.events, required this.status, required this.now});

  @override
  Widget build(BuildContext context) {
    final rows = <(String, String, String?, bool)>[
      for (final e in events) (e.title, e.detail, fmtDate(e.at), true),
      if (status == CaseStatus.open) ('Waiting for the next update', 'Sightings and police updates appear here.', null, false),
    ];
    return Column(children: [
      for (var i = 0; i < rows.length; i++)
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(
              width: 28,
              child: Column(children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(color: rows[i].$4 ? C.primary : C.blue3, shape: BoxShape.circle),
                  child: Icon(rows[i].$4 ? Icons.check : Icons.more_horiz, size: 14, color: rows[i].$4 ? Colors.white : C.primary),
                ),
                if (i < rows.length - 1) Expanded(child: Container(width: 2, color: C.blue3)),
              ]),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: i < rows.length - 1 ? 14 : 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(rows[i].$1, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: rows[i].$4 ? C.ink : C.muted)),
                  if (rows[i].$3 != null) Text(rows[i].$3!, style: const TextStyle(fontSize: 12, color: C.muted)),
                  Text(rows[i].$2, style: const TextStyle(fontSize: 13, color: C.ink, height: 1.35)),
                ]),
              ),
            ),
          ]),
        ),
    ]);
  }
}
