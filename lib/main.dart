import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'demo.dart';
import 'models/graph.dart';
import 'models/records.dart';
import 'viewmodels/graph_view_model.dart';
import 'views/case_screen.dart';
import 'views/cases_screen.dart';
import 'views/graph_screen.dart';
import 'views/moderator_screen.dart';
import 'views/report_screen.dart';
import 'views/ui.dart';

const _saveKey = 'findthem_graph_v1';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _deepLink = Uri.base.fragment; // e.g. #case-3 from a shared link or QR code
  // ?shot=<name> replays a test case with fixed inputs (used for screenshots).
  final shot = Uri.base.queryParameters['shot'];
  final setup = shot == null ? null : buildShot(shot);
  // ?rec=1 turns on the accessibility layer (screen readers, browser automation)
  // and fixes the clock, so recorded walkthroughs show the same times as the tests.
  final rec = Uri.base.queryParameters['rec'] == '1';
  GraphViewModel vm;
  if (setup != null) {
    vm = setup.vm;
  } else if (rec) {
    vm = GraphViewModel(clock: () => demoNow)..seedSampleCases();
  } else {
    // Normal use: load the saved graph, or start with the sample cases.
    vm = GraphViewModel();
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {}
    if (!vm.loadJson(prefs?.getString(_saveKey))) vm.seedSampleCases();
    vm.onSave = (json) => prefs?.setString(_saveKey, json);
  }
  runApp(FindThemApp(vm: vm, setup: setup));
  if (rec) _semantics = SemanticsBinding.instance.ensureSemantics();
}

String _deepLink = '';

// Kept alive so the accessibility layer stays on while recording.
// ignore: unused_element
SemanticsHandle? _semantics;

class FindThemApp extends StatelessWidget {
  final GraphViewModel vm;
  final ShotSetup? setup;
  const FindThemApp({super.key, required this.vm, this.setup});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'FindThem.ph',
        debugShowCheckedModeBanner: false,
        theme: appTheme(),
        home: MainShell(vm: vm, setup: setup),
      );
}

class MainShell extends StatefulWidget {
  final GraphViewModel vm;
  final ShotSetup? setup;
  const MainShell({super.key, required this.vm, this.setup});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int tab = widget.setup?.tab ?? 0;
  late bool started = widget.setup != null; // screenshot replays skip the welcome screen

  @override
  void initState() {
    super.initState();
    final m = RegExp(r'case-(\d+)').firstMatch(_deepLink);
    if (m != null && widget.vm.cases.containsKey('case:${m.group(1)}')) {
      started = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => CaseScreen(vm: widget.vm, caseId: 'case:${m.group(1)}'))));
    }
    final push = widget.setup?.push;
    if (push != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final page in push) {
          Navigator.of(context).push(PageRouteBuilder(pageBuilder: (_, __, ___) => page(widget.vm), transitionDuration: Duration.zero));
        }
      });
    }
  }

  void _policeLogin() => Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => PoliceLoginPage(
          vm: widget.vm,
          onDone: () {
            Navigator.of(context).pop();
            setState(() {
              started = true;
              tab = 3;
            });
          })));

  @override
  Widget build(BuildContext context) {
    if (!started) {
      return WelcomeScreen(onResident: () => setState(() => started = true), onPolice: _policeLogin);
    }
    final s = widget.setup;
    final CaseInput? reportInitial = s?.reportInput;
    final List<GraphEdge>? confirmed = s?.confirmed;
    return ListenableBuilder(
      listenable: widget.vm,
      builder: (context, _) {
        // Residents get Home, Report and Graph. Review exists only for a signed-in moderator.
        final mod = widget.vm.isModerator;
        if (tab == 3 && !mod) tab = 0;
        return Scaffold(
          body: IndexedStack(index: tab, children: [
            CasesScreen(vm: widget.vm, onReport: () => setState(() => tab = 1), onPoliceLogin: _policeLogin),
            ReportScreen(vm: widget.vm, initial: reportInitial, autoSubmit: s?.reportAutoSubmit ?? false),
            GraphScreen(vm: widget.vm, focusCaseId: s?.graphFocus),
            if (mod) ModeratorScreen(vm: widget.vm, lastConfirmed: confirmed),
          ]),
          bottomNavigationBar: BottomBar(
            index: tab,
            moderator: mod,
            onTap: (i) => setState(() => tab = i),
          ),
        );
      },
    );
  }
}

/// Bottom bar: icon tabs with a round "+" (Report) button in the middle.
class BottomBar extends StatelessWidget {
  final int index;
  final bool moderator;
  final ValueChanged<int> onTap;
  const BottomBar({super.key, required this.index, required this.moderator, required this.onTap});

  Widget _item(IconData icon, String label, int i) {
    final on = index == i;
    final c = on ? C.primary : C.muted;
    return Expanded(
      child: InkWell(
        onTap: () => onTap(i),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: c, size: 25),
          const SizedBox(height: 3),
          Text(label, style: TextStyle(fontSize: 12, fontWeight: on ? FontWeight.w700 : FontWeight.w500, color: c)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: C.border))),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 70,
            child: Row(children: [
              _item(Icons.home_outlined, 'Home', 0),
              if (moderator) _item(Icons.hub_outlined, 'Graph', 2),
              Expanded(
                child: Center(
                  child: Semantics(
                    button: true,
                    label: 'Report',
                    child: InkWell(
                      onTap: () => onTap(1),
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        width: 76,
                        height: 42,
                        decoration: BoxDecoration(color: C.primary, borderRadius: BorderRadius.circular(24)),
                        child: const Icon(Icons.add, color: Colors.white, size: 28),
                      ),
                    ),
                  ),
                ),
              ),
              if (moderator) _item(Icons.fact_check_outlined, 'Review', 3) else _item(Icons.hub_outlined, 'Graph', 2),
            ]),
          ),
        ),
      );
}

/// First screen: residents continue without an account, police sign in.
class WelcomeScreen extends StatelessWidget {
  final VoidCallback onResident, onPolice;
  const WelcomeScreen({super.key, required this.onResident, required this.onPolice});
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: C.primary,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(children: [
              const Spacer(flex: 3),
              const Wordmark(size: 58, color: Colors.white),
              const SizedBox(height: 10),
              const Text('Report and search missing persons\nin Cebu City',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 16, height: 1.4, color: Color(0xFFDCE5F7))),
              const Spacer(flex: 3),
              FilledButton(
                onPressed: onResident,
                style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: C.primary),
                child: const Text('Report or search a case'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: onPolice,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white, width: 1.4),
                ),
                child: const Text('Police sign in'),
              ),
              const SizedBox(height: 14),
              const Text('No account needed to report or search.', style: TextStyle(fontSize: 13, color: Color(0xFFC4D3F0))),
              const Spacer(),
            ]),
          ),
        ),
      );
}
