// Draws the knowledge graph around one case.
import 'dart:math';

import 'package:flutter/material.dart';

import '../models/graph.dart';
import '../viewmodels/graph_view_model.dart';
import 'engine_test_screen.dart';
import 'ui.dart';

class GraphScreen extends StatefulWidget {
  final GraphViewModel vm;
  final String? focusCaseId;
  const GraphScreen({super.key, required this.vm, this.focusCaseId});
  @override
  State<GraphScreen> createState() => _GraphScreenState();
}

class _GraphScreenState extends State<GraphScreen> {
  String? focus;

  @override
  void initState() {
    super.initState();
    focus = widget.focusCaseId;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.vm,
      builder: (context, _) {
        final vm = widget.vm;
        final caseIds = vm.searchCases('').map((c) => c.id).toList();
        if (caseIds.isEmpty) {
          return Scaffold(appBar: brandBar(), body: const Center(child: Text('No cases yet')));
        }
        final f = (focus != null && vm.cases.containsKey(focus)) ? focus! : caseIds.first;
        final sub = _subgraph(vm, f);
        return Scaffold(
          appBar: brandBar(),
          body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
            PageTitle('Knowledge graph', sub: 'How a case connects to people, places and sightings'),
            SizedBox(
              height: 34,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (final id in caseIds)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(vm.cases[id]!.givenName, style: const TextStyle(fontSize: 12.5)),
                      selected: id == f,
                      onSelected: (_) => setState(() => focus = id),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 10),
            CardBox(
              padding: EdgeInsets.zero,
              child: SizedBox(height: 330, child: CustomPaint(painter: _GraphPainter(vm, f, sub.$1, sub.$2), child: const SizedBox.expand())),
            ),
            const SizedBox(height: 8),
            Wrap(spacing: 10, runSpacing: 4, children: [
              for (final t in NodeType.values)
                if (vm.isModerator || t != NodeType.reporter)
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(width: 9, height: 9, decoration: BoxDecoration(color: nodeColor(t), shape: BoxShape.circle)),
                    const SizedBox(width: 4),
                    Text(t.label, style: const TextStyle(fontSize: 11, color: C.muted)),
                  ]),
            ]),
            Section('Edges around this case (${sub.$2.length})',
                trailing: Text('Whole graph: ${vm.visibleNodeCount} nodes · ${vm.visibleEdgeCount} edges',
                    style: const TextStyle(fontSize: 11, color: C.muted))),
            CardBox(
              child: Column(children: [
                for (final e in sub.$2)
                  EdgeRow(
                    edge: e,
                    fromLabel: _short(vm, e.from, f),
                    toLabel: _short(vm, e.to, f),
                  ),
              ]),
            ),
            const SizedBox(height: 16),
            Material(
              color: C.blue3,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const EngineTestScreen())),
                child: const Padding(
                  padding: EdgeInsets.all(16),
                  child: Row(children: [
                    Icon(Icons.science_outlined, color: C.primary),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Engine test', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: C.ink)),
                        Text('Compare the 3 matching approaches on 90 test sightings', style: TextStyle(fontSize: 12.5, color: C.muted)),
                      ]),
                    ),
                    Icon(Icons.chevron_right_rounded, color: C.primary),
                  ]),
                ),
              ),
            ),
          ]),
        );
      },
    );
  }

  String _short(GraphViewModel vm, String id, String focus) {
    if (id == focus) return 'Case';
    final n = vm.nodes[id]!;
    if (n.type == NodeType.sighting) return 'Sighting ${id.split(':').last}';
    return n.label;
  }

  /// The case, its neighbours, its sightings and the sightings' barangays.
  (List<String>, List<GraphEdge>) _subgraph(GraphViewModel vm, String caseId) {
    final visible = vm.edges.where((e) => vm.isModerator || !e.type.isPrivate);
    final first = visible.where((e) => e.from == caseId || e.to == caseId).toList();
    final ids = <String>{caseId};
    for (final e in first) {
      ids.add(e.from);
      ids.add(e.to);
    }
    final sightingIds = ids.where((i) => vm.nodes[i]!.type == NodeType.sighting).toSet();
    final second = visible.where((e) => sightingIds.contains(e.from) && e.type == EdgeType.seenIn).toList();
    for (final e in second) {
      ids.add(e.to);
    }
    return (ids.toList(), [...first, ...second]);
  }
}

class _GraphPainter extends CustomPainter {
  final GraphViewModel vm;
  final String focus;
  final List<String> ids;
  final List<GraphEdge> edges;
  _GraphPainter(this.vm, this.focus, this.ids, this.edges);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final pos = <String, Offset>{focus: center};
    final direct = ids.where((i) => i != focus && edges.any((e) => (e.from == focus && e.to == i) || (e.to == focus && e.from == i))).toList()
      ..sort((a, b) => vm.nodes[a]!.type.index.compareTo(vm.nodes[b]!.type.index));
    final r = min(size.width, size.height) * 0.34;
    for (var k = 0; k < direct.length; k++) {
      final a = -pi / 2 + 2 * pi * k / max(1, direct.length);
      pos[direct[k]] = center + Offset(cos(a) * r * 1.25, sin(a) * r);
    }
    // second ring: barangays reached only through a sighting
    for (final id in ids.where((i) => !pos.containsKey(i))) {
      final via = edges.firstWhere((e) => e.to == id && pos.containsKey(e.from)).from;
      final v = pos[via]! - center;
      final d = v.distance == 0 ? const Offset(1, 0) : v / v.distance;
      final base = atan2(d.dy, d.dx);
      Offset? cand;
      for (final da in const [0.0, 0.7, -0.7, 1.4, -1.4, 2.1, -2.1, 3.14]) {
        final c = pos[via]! + Offset(cos(base + da), sin(base + da)) * 74;
        final inside = c.dx > 48 && c.dx < size.width - 48 && c.dy > 22 && c.dy < size.height - 34;
        final clear = pos.values.every((o) => (o - c).distance > 52);
        if (inside && clear) {
          cand = c;
          break;
        }
      }
      cand ??= Offset((pos[via]!.dx).clamp(48, size.width - 48), (pos[via]!.dy + 60).clamp(22, size.height - 34));
      pos[id] = cand;
    }

    for (final e in edges) {
      final a = pos[e.from]!, b = pos[e.to]!;
      final color = switch (e.type) {
        EdgeType.possibleMatch => const Color(0xFFE07A1F),
        EdgeType.confirmedAs => C.ok,
        EdgeType.reportedBy => C.private,
        _ => const Color(0xFFB8C2D0),
      };
      final paint = Paint()
        ..color = color
        ..strokeWidth = e.type == EdgeType.confirmedAs || e.type == EdgeType.possibleMatch ? 2.4 : 1.6;
      // two edges between the same pair are drawn side by side
      final twin = edges.where((x) => {x.from, x.to}.containsAll({e.from, e.to})).toList();
      var off = Offset.zero;
      if (twin.length > 1) {
        final n = Offset(-(b - a).dy, (b - a).dx);
        off = n / n.distance * (twin.indexOf(e) == 0 ? -5 : 5);
      }
      canvas.drawLine(a + off, b + off, paint);
      final tp = _text(e.type.label, 7.5, FontWeight.w700, color == const Color(0xFFB8C2D0) ? C.muted : color);
      final mid = Offset.lerp(a, b, twin.length > 1 ? (twin.indexOf(e) == 0 ? 0.32 : 0.68) : 0.5)!;
      final box = Rect.fromCenter(center: mid, width: tp.width + 6, height: tp.height + 2);
      canvas.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(3)), Paint()..color = Colors.white.withValues(alpha: 0.92));
      tp.paint(canvas, box.topLeft + const Offset(3, 1));
    }

    for (final id in ids) {
      final n = vm.nodes[id]!;
      final p = pos[id]!;
      final big = id == focus;
      final rad = big ? 17.0 : 11.0;
      canvas.drawCircle(p, rad + 4, Paint()..color = nodeColor(n.type).withValues(alpha: 0.15));
      canvas.drawCircle(p, rad, Paint()..color = nodeColor(n.type));
      final icon = switch (n.type) {
        NodeType.person => Icons.person,
        NodeType.kase => Icons.folder_shared,
        NodeType.description => Icons.checkroom,
        NodeType.sighting => Icons.visibility,
        NodeType.barangay => Icons.place,
        NodeType.reporter => Icons.lock,
        NodeType.trait => Icons.label,
        NodeType.station => Icons.local_police,
      };
      final ip = TextPainter(
        text: TextSpan(text: String.fromCharCode(icon.codePoint), style: TextStyle(fontFamily: icon.fontFamily, package: icon.fontPackage, fontSize: big ? 18 : 12, color: Colors.white)),
        textDirection: TextDirection.ltr,
      )..layout();
      ip.paint(canvas, p - Offset(ip.width / 2, ip.height / 2));
      var label = n.label;
      if (n.type == NodeType.kase) label = 'Case';
      if (n.type == NodeType.sighting) label = 'Sighting ${id.split(':').last}';
      if (n.type == NodeType.station) label = label.replaceAll(' (sample)', '');
      final tp = _text(label, big ? 12 : 10, big ? FontWeight.w700 : FontWeight.w600, C.ink, maxWidth: 96);
      tp.paint(canvas, p + Offset(-tp.width / 2, rad + 5));
    }
  }

  TextPainter _text(String s, double size, FontWeight w, Color c, {double maxWidth = 140}) => TextPainter(
        text: TextSpan(text: s, style: TextStyle(fontFamily: 'Inter', fontSize: size, fontWeight: w, color: c)),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
        maxLines: 2,
        ellipsis: '…',
      )..layout(maxWidth: maxWidth);

  @override
  bool shouldRepaint(covariant _GraphPainter old) => true;
}
