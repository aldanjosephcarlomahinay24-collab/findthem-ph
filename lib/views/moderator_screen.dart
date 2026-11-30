// Police moderator: log in, review suggested matches, confirm or reject.
import 'package:flutter/material.dart';

import '../models/graph.dart';
import '../viewmodels/graph_view_model.dart';
import 'case_screen.dart';
import 'engine_test_screen.dart';
import 'ui.dart';

class ModeratorScreen extends StatefulWidget {
  final GraphViewModel vm;
  final List<GraphEdge>? lastConfirmed;
  const ModeratorScreen({super.key, required this.vm, this.lastConfirmed});
  @override
  State<ModeratorScreen> createState() => _ModeratorScreenState();
}

class _ModeratorScreenState extends State<ModeratorScreen> {
  final user = TextEditingController(), pass = TextEditingController();
  String? loginError;
  List<GraphEdge>? confirmed;
  // Verification time (Objective 6): starts when a match is first shown, stops at the decision.
  final Map<String, Stopwatch> watches = {};
  int _seconds(String key) => watches.remove(key)?.elapsed.inSeconds ?? 0;

  @override
  void initState() {
    super.initState();
    confirmed = widget.lastConfirmed;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.vm,
      builder: (context, _) => widget.vm.isModerator ? _queue(context) : _login(),
    );
  }

  Widget _login() => Scaffold(
        appBar: brandBar(),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const SizedBox(height: 20),
          const Icon(Icons.shield_outlined, size: 48, color: C.primary),
          const SizedBox(height: 10),
          const Text('Police moderator sign in', textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          const Text('Review suggested matches and route confirmed cases.', textAlign: TextAlign.center, style: TextStyle(color: C.muted, fontSize: 13)),
          const SizedBox(height: 20),
          TextField(controller: user, decoration: const InputDecoration(labelText: 'Username')),
          const SizedBox(height: 10),
          TextField(controller: pass, obscureText: true, decoration: InputDecoration(labelText: 'Password', errorText: loginError)),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => setState(() => loginError = widget.vm.login(user.text, pass.text) ? null : 'Wrong username or password'),
            style: FilledButton.styleFrom(backgroundColor: C.primary),
            child: const Text('Sign in'),
          ),
          const SizedBox(height: 12),
          const Text('Prototype login: moderator / findthem2026', textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, color: C.muted)),
        ]),
      );

  Widget _queue(BuildContext context) {
    final vm = widget.vm;
    final pending = vm.pendingMatches;
    final now = vm.clock();
    return Scaffold(
      appBar: brandBar(actions: [TextButton(onPressed: vm.logout, child: const Text('Sign out'))]),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
        const PageTitle('Review queue', sub: 'Suggested matches waiting for a decision'),
        Row(children: [
          const Icon(Icons.shield, size: 16, color: C.private),
          const SizedBox(width: 6),
          Text('Signed in as ${vm.moderator}', style: const TextStyle(fontSize: 12.5, color: C.private, fontWeight: FontWeight.w600)),
        ]),
        if (confirmed != null) ...[
          const Section('Match confirmed'),
          CardBox(
            color: const Color(0xFFE9F6EF),
            borderColor: const Color(0xFFBFE3CE),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Edges created by your decision', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: C.ok)),
              const SizedBox(height: 6),
              for (final e in confirmed!)
                EdgeRow(edge: e, fromLabel: vm.nodes[e.from]!.type == NodeType.sighting ? 'Sighting ${e.from.split(':').last}' : vm.cases[e.from]!.givenName, toLabel: vm.nodes[e.to]!.type == NodeType.kase ? vm.cases[e.to]!.givenName : vm.nodes[e.to]!.label, isNew: true),
              const SizedBox(height: 6),
              Text('Logged: ${vm.reviewLogs.last.decision} by ${vm.reviewLogs.last.moderator}, ${vm.reviewLogs.last.seconds} s to verify.',
                  style: const TextStyle(fontSize: 12, color: C.muted)),
            ]),
          ),
        ],
        if (vm.reviewLogs.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              Pill('${vm.reviewLogs.length} decisions logged', color: C.primary, icon: Icons.fact_check_outlined),
              Pill('Average ${(vm.reviewLogs.fold(0, (a, l) => a + l.seconds) / vm.reviewLogs.length).round()} s to verify', color: C.primary, icon: Icons.timer_outlined),
            ]),
          ),
        Section('Suggested matches (${pending.length})'),
        if (pending.isEmpty) const CardBox(child: Text('Nothing to review.', style: TextStyle(color: C.muted, fontSize: 13))),
        for (final m in pending) ...[
          Builder(builder: (context) {
            final s = vm.sightings[m.from]!;
            final c = vm.cases[m.to]!;
            final key = '${m.from}|${m.to}';
            watches.putIfAbsent(key, () => Stopwatch()..start());
            return CardBox(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Sighting ${m.from.split(':').last} · ${s.barangay}', style: const TextStyle(fontSize: 12, color: C.muted)),
                      Text(s.summary, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                      Text(ago(s.seenAt, now), style: const TextStyle(fontSize: 11.5, color: C.muted)),
                    ]),
                  ),
                  Column(children: [
                    Text('${(m.score! * 100).round()}%', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: C.primary)),
                    const Text('match', style: TextStyle(fontSize: 11, color: C.muted)),
                  ]),
                ]),
                const Divider(height: 20),
                InkWell(
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CaseScreen(vm: vm, caseId: c.id))),
                  child: Row(children: [
                    const Icon(Icons.person_outline, size: 18, color: C.primary),
                    const SizedBox(width: 6),
                    Expanded(child: Text('${c.displayName}, last seen ${c.barangay}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: C.primary))),
                  ]),
                ),
                const SizedBox(height: 8),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final r in m.reasons) Pill(r, color: C.ok, icon: Icons.add),
                  for (final r in m.against) Pill(r, color: C.danger, icon: Icons.remove),
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => vm.rejectMatch(m.from, m.to, seconds: _seconds(key)),
                      child: const Text('Reject'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => setState(() => confirmed = vm.confirmMatch(m.from, m.to, seconds: _seconds(key))),
                      style: FilledButton.styleFrom(backgroundColor: C.ok),
                      child: const Text('Confirm'),
                    ),
                  ),
                ]),
              ]),
            );
          }),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const EngineTestScreen())),
          icon: const Icon(Icons.science_outlined, size: 18),
          label: const Text('Engine test (Objectives 4 and 5)'),
        ),
        const SizedBox(height: 18),
        Center(
          child: TextButton.icon(
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (d) => AlertDialog(
                  title: const Text('Reset demo data?'),
                  content: const Text('This removes every report and sighting you added and brings back the 2 sample cases.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
                    FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Reset')),
                  ],
                ),
              );
              if (ok == true) {
                vm.resetDemo();
                setState(() => confirmed = null);
              }
            },
            icon: const Icon(Icons.restart_alt, size: 18),
            label: const Text('Reset demo data'),
          ),
        ),
      ]),
    );
  }
}

/// Separate sign-in page for police moderators, opened from "Police sign in".
class PoliceLoginPage extends StatefulWidget {
  final GraphViewModel vm;
  final VoidCallback onDone;
  const PoliceLoginPage({super.key, required this.vm, required this.onDone});
  @override
  State<PoliceLoginPage> createState() => _PoliceLoginPageState();
}

class _PoliceLoginPageState extends State<PoliceLoginPage> {
  final user = TextEditingController(), pass = TextEditingController();
  String? error;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: brandBar(),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          PageTitle('Police sign in'),
          const SizedBox(height: 16),
          const Icon(Icons.shield_outlined, size: 48, color: C.primary),
          const SizedBox(height: 10),
          const Text('For police moderators only', textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          const Text('Residents do not need an account to report or search.', textAlign: TextAlign.center, style: TextStyle(color: C.muted, fontSize: 13.5)),
          const SizedBox(height: 22),
          TextField(controller: user, decoration: const InputDecoration(labelText: 'Username')),
          const SizedBox(height: 12),
          TextField(controller: pass, obscureText: true, decoration: InputDecoration(labelText: 'Password', errorText: error)),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: () {
              if (widget.vm.login(user.text, pass.text)) {
                widget.onDone();
              } else {
                setState(() => error = 'Wrong username or password');
              }
            },
            child: const Text('Sign in'),
          ),
          const SizedBox(height: 12),
          const Text('Prototype login: moderator / findthem2026', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: C.muted)),
        ]),
      );
}
