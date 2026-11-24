import 'package:flutter/material.dart';

import 'demo.dart';
import 'models/graph.dart';
import 'models/records.dart';
import 'viewmodels/graph_view_model.dart';
import 'views/cases_screen.dart';
import 'views/graph_screen.dart';
import 'views/moderator_screen.dart';
import 'views/report_screen.dart';
import 'views/ui.dart';

void main() {
  // ?shot=<name> replays a test case with fixed inputs (used for screenshots).
  final shot = Uri.base.queryParameters['shot'];
  final setup = shot == null ? null : buildShot(shot);
  final vm = setup?.vm ?? (GraphViewModel()..seedSampleCases());
  runApp(FindThemApp(vm: vm, setup: setup));
}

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

  @override
  void initState() {
    super.initState();
    final push = widget.setup?.push;
    if (push != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final page in push) {
          Navigator.of(context).push(PageRouteBuilder(pageBuilder: (_, __, ___) => page(widget.vm), transitionDuration: Duration.zero));
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.setup;
    final CaseInput? reportInitial = s?.reportInput;
    final List<GraphEdge>? confirmed = s?.confirmed;
    return Scaffold(
      body: IndexedStack(index: tab, children: [
        CasesScreen(vm: widget.vm, onReport: () => setState(() => tab = 1)),
        ReportScreen(vm: widget.vm, initial: reportInitial, autoSubmit: s?.reportAutoSubmit ?? false),
        GraphScreen(vm: widget.vm, focusCaseId: s?.graphFocus),
        ModeratorScreen(vm: widget.vm, lastConfirmed: confirmed),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.edit_note_outlined), selectedIcon: Icon(Icons.edit_note), label: 'Report'),
          NavigationDestination(icon: Icon(Icons.hub_outlined), selectedIcon: Icon(Icons.hub), label: 'Graph'),
          NavigationDestination(icon: Icon(Icons.shield_outlined), selectedIcon: Icon(Icons.shield), label: 'Police'),
        ],
      ),
    );
  }
}
