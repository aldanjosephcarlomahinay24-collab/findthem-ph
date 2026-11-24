import 'package:flutter/material.dart';

import '../models/records.dart';
import '../viewmodels/graph_view_model.dart';
import 'case_screen.dart';
import 'sighting_screen.dart';
import 'ui.dart';

class CasesScreen extends StatefulWidget {
  final GraphViewModel vm;
  final VoidCallback? onReport;
  const CasesScreen({super.key, required this.vm, this.onReport});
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
          appBar: AppBar(
            toolbarHeight: 64,
            title: Row(children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(color: C.primary, borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.person_search_rounded, color: Colors.white, size: 21),
              ),
              const SizedBox(width: 10),
              const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('FindThem.ph'),
                Text('Missing persons · Cebu City', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: C.muted)),
              ]),
            ]),
            actions: [
              if (vm.isModerator)
                const Padding(padding: EdgeInsets.only(right: 14), child: Pill('Police moderator', color: C.private, icon: Icons.shield_outlined)),
            ],
          ),
          body: ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 24), children: [
            const EmergencyNote(),
            const SizedBox(height: 14),
            const Text('What do you need to do?', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: _action(Icons.edit_note_rounded, 'Report a\nmissing person', true, widget.onReport ?? () {}),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _action(Icons.visibility_outlined, 'I saw\nsomeone', false, () {
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => SightingScreen(vm: vm)));
                }),
              ),
            ]),
            const SizedBox(height: 18),
            const Text('Search missing persons', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            TextField(
              onChanged: (v) => setState(() => query = v),
              style: const TextStyle(fontSize: 15),
              decoration: const InputDecoration(
                hintText: 'Name, nickname or barangay',
                prefixIcon: Icon(Icons.search, size: 22),
                floatingLabelBehavior: FloatingLabelBehavior.never,
              ),
            ),
            const SizedBox(height: 10),
            Row(children: [
              _stat('${list.length}', 'Open cases'),
              const SizedBox(width: 8),
              _stat('${vm.visibleNodeCount}', 'Graph nodes'),
              const SizedBox(width: 8),
              _stat('${vm.visibleEdgeCount}', 'Graph edges'),
            ]),
            Section('Open cases (${list.length})'),
            if (list.isEmpty)
              const CardBox(child: Text('No cases match your search.', style: TextStyle(color: C.muted))),
            for (final c in list) ...[
              _CaseCard(c: c, now: now, sightings: vm.sightingsOf(c.id).length, onTap: () {
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => CaseScreen(vm: vm, caseId: c.id)));
              }),
              const SizedBox(height: 10),
            ],
          ]),
        );
      },
    );
  }

  Widget _action(IconData icon, String label, bool primary, VoidCallback onTap) => Material(
        color: primary ? C.primary : Colors.white,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            height: 96,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: primary ? C.primary : C.border),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Icon(icon, color: primary ? Colors.white : C.primary, size: 26),
              Text(label, style: TextStyle(fontSize: 15, height: 1.2, fontWeight: FontWeight.w700, color: primary ? Colors.white : C.ink)),
            ]),
          ),
        ),
      );

  Widget _stat(String n, String label) => Expanded(
        child: CardBox(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(n, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: C.ink)),
            Text(label, style: const TextStyle(fontSize: 12, color: C.muted)),
          ]),
        ),
      );
}

class _CaseCard extends StatelessWidget {
  final CaseReport c;
  final DateTime now;
  final int sightings;
  final VoidCallback onTap;
  const _CaseCard({required this.c, required this.now, required this.sightings, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: CardBox(
        child: Row(children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: const Color(0xFFE6ECF6), borderRadius: BorderRadius.circular(8)),
            child: Text(c.givenName[0], style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: C.primary)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(c.displayName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: C.ink))),
                const Pill('Missing', color: C.danger),
              ]),
              const SizedBox(height: 3),
              Text('${c.sex == 'M' ? 'Male' : 'Female'}, ${c.age} years old',
                  style: const TextStyle(fontSize: 13.5, color: C.muted)),
              const SizedBox(height: 6),
              Row(children: [
                const Icon(Icons.place_outlined, size: 16, color: C.ink),
                const SizedBox(width: 4),
                Expanded(
                  child: Text('Last seen in ${c.barangay} · ${ago(c.lastSeen, now)}',
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: C.ink)),
                ),
              ]),
              if (sightings > 0) ...[
                const SizedBox(height: 6),
                Pill('$sightings sighting${sightings > 1 ? 's' : ''} reported', color: C.warn, icon: Icons.visibility_outlined),
              ],
            ]),
          ),
          const Icon(Icons.chevron_right, color: C.muted),
        ]),
      ),
    );
  }
}
