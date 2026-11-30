import 'package:flutter/material.dart';

import '../models/records.dart';
import '../viewmodels/graph_view_model.dart';
import 'case_screen.dart';
import 'sighting_screen.dart';
import 'ui.dart';

class CasesScreen extends StatefulWidget {
  final GraphViewModel vm;
  final VoidCallback? onReport;
  final VoidCallback? onPoliceLogin;
  const CasesScreen({super.key, required this.vm, this.onReport, this.onPoliceLogin});
  @override
  State<CasesScreen> createState() => _CasesScreenState();
}

class _CasesScreenState extends State<CasesScreen> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.vm,
      builder: (context, _) {
        final vm = widget.vm;
        final list = vm.searchCases(query);
        final now = vm.clock();
        return Scaffold(
          appBar: brandBar(actions: [
            if (vm.isModerator)
              const BandPill('Police moderator', Icons.shield_outlined)
            else
              TextButton.icon(
                onPressed: widget.onPoliceLogin,
                icon: const Icon(Icons.shield_outlined, size: 18),
                label: const Text('Police sign in', style: TextStyle(fontWeight: FontWeight.w600)),
              ),
          ]),
          body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
            const PageTitle('Help find someone', sub: 'Missing persons in Cebu City'),
            const EmergencyNote(),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: _bigCard('Report a missing person', 'Takes about 3 minutes', Icons.edit_note_rounded,
                    C.primary, Colors.white, widget.onReport ?? () {}),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _bigCard('I saw someone', 'No name needed', Icons.visibility_outlined, C.blue3, C.ink, () {
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => SightingScreen(vm: vm)));
                }),
              ),
            ]),
            const SizedBox(height: 18),
            TextField(
              onChanged: (v) => setState(() => query = v),
              style: const TextStyle(fontSize: 15),
              decoration: const InputDecoration(
                hintText: 'Search name, nickname or barangay',
                prefixIcon: Icon(Icons.search, size: 22),
                floatingLabelBehavior: FloatingLabelBehavior.never,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              _chip('${vm.openCount} open cases'),
              _chip('${vm.visibleNodeCount} graph nodes'),
              _chip('${vm.visibleEdgeCount} graph edges'),
            ]),
            const SizedBox(height: 20),
            const Text('Cases', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: C.ink)),
            const SizedBox(height: 10),
            if (list.isEmpty) const CardBox(child: Text('No cases match your search.', style: TextStyle(color: C.muted))),
            for (var i = 0; i < list.length; i++) ...[
              _CaseCard(
                c: list[i],
                now: now,
                shade: i % 3,
                sightings: vm.sightingsOf(list[i].id).length,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CaseScreen(vm: vm, caseId: list[i].id))),
              ),
              const SizedBox(height: 12),
            ],
          ]),
        );
      },
    );
  }

  Widget _bigCard(String title, String sub, IconData icon, Color bg, Color fg, VoidCallback onTap) => Material(
        color: bg,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: SizedBox(
            height: 140,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(icon, color: fg, size: 28),
                const Spacer(),
                Text(title, style: TextStyle(fontSize: 16.5, height: 1.2, fontWeight: FontWeight.w700, color: fg)),
                const SizedBox(height: 4),
                Text(sub, style: TextStyle(fontSize: 12.5, color: fg.withValues(alpha: 0.8))),
              ]),
            ),
          ),
        ),
      );

  Widget _chip(String t) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(color: const Color(0xFFE9ECF1), borderRadius: BorderRadius.circular(20)),
        child: Text(t, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: C.ink)),
      );
}

class _CaseCard extends StatelessWidget {
  final CaseReport c;
  final DateTime now;
  final int shade;
  final int sightings;
  final VoidCallback onTap;
  const _CaseCard({required this.c, required this.now, required this.shade, required this.sightings, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final bg = [C.primary, C.blue2, C.blue3][shade];
    final fg = shade == 2 ? C.ink : Colors.white;
    final sub = fg.withValues(alpha: shade == 2 ? 0.75 : 0.85);
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 16, 18),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(c.displayName, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: fg))),
                  if (c.status != CaseStatus.open)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(color: c.status == CaseStatus.found ? C.ok : C.muted, borderRadius: BorderRadius.circular(20)),
                      child: Text(c.status == CaseStatus.found ? 'Found' : 'Closed',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
                    ),
                ]),
                const SizedBox(height: 6),
                Text('${c.sex == 'M' ? 'Male' : 'Female'}, ${c.age} years old', style: TextStyle(fontSize: 13.5, color: sub)),
                const SizedBox(height: 3),
                Text('Last seen in ${c.barangay} · ${ago(c.lastSeen, now)}',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: fg)),
                if (sightings > 0) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: fg.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(20)),
                    child: Text('$sightings sighting${sightings > 1 ? 's' : ''} reported',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg)),
                  ),
                ],
              ]),
            ),
            Icon(Icons.chevron_right_rounded, color: fg, size: 28),
          ]),
        ),
      ),
    );
  }
}
