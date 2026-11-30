// Test-case replays. Each one feeds the fixed test inputs through the same
// ViewModel methods the buttons call, then opens the screen to capture.
import 'package:flutter/widgets.dart';

import 'models/graph.dart';
import 'models/records.dart';
import 'viewmodels/graph_view_model.dart';
import 'views/case_screen.dart';
import 'views/engine_test_screen.dart';
import 'views/share_screen.dart';
import 'views/sighting_screen.dart';

/// Fixed "now" so every screenshot shows the same times.
final demoNow = DateTime(2026, 11, 23, 11, 0);

CaseInput tc01Input() => CaseInput(
      givenName: 'Juan', surname: 'Dela Cruz', nickname: '', sex: 'M', age: '17', height: '165',
      hair: 'Black', marks: 'Mole on left cheek', clothing: 'Gray hoodie, black shorts',
      barangay: 'Lahug', lastSeen: DateTime(2026, 11, 22, 18, 0),
      reporterName: 'Ana Dela Cruz', reporterPhone: '0917 555 0123',
    );

SightingInput tc02Input() => SightingInput(
      barangay: 'Apas', seenAt: DateTime(2026, 11, 23, 9, 0), sex: 'M',
      ageGuess: 'Teenage boy', nameHeard: 'Jun', marks: 'Mole on cheek', clothing: 'Gray hoodie',
    );

class ShotSetup {
  final GraphViewModel vm;
  int tab = 0;
  CaseInput? reportInput;
  bool reportAutoSubmit = false;
  String? graphFocus;
  List<GraphEdge>? confirmed;
  List<Widget Function(GraphViewModel)>? push;
  ShotSetup(this.vm);
}

ShotSetup buildShot(String shot) {
  final vm = GraphViewModel(clock: () => demoNow)..seedSampleCases();
  final s = ShotSetup(vm);
  String juan() => vm.submitCase(tc01Input()).id!;
  String jun() => vm.submitSighting(tc02Input()).id!;

  switch (shot) {
    case 'home':
      juan();
    case 'tc01_input':
      s.tab = 1;
      s.reportInput = tc01Input();
    case 'tc01_saved':
      s.tab = 1;
      s.reportInput = tc01Input();
      s.reportAutoSubmit = true;
    case 'tc01_graph':
      s.graphFocus = juan();
      s.tab = 2;
    case 'tc02_input':
      juan();
      s.push = [(vm) => SightingScreen(vm: vm, initial: tc02Input())];
    case 'tc02_saved':
      juan();
      s.push = [(vm) => SightingScreen(vm: vm, initial: tc02Input(), autoSubmit: true)];
    case 'tc02_graph':
      s.graphFocus = juan();
      jun();
      s.tab = 2;
    case 'tc03_queue':
      juan();
      jun();
      vm.login('moderator', 'findthem2026');
      s.tab = 3;
    case 'tc03_done':
      final c = juan();
      final x = jun();
      vm.login('moderator', 'findthem2026');
      s.confirmed = vm.confirmMatch(x, c, seconds: 38);
      s.tab = 3;
    case 'tc03_graph':
      final c = juan();
      final x = jun();
      vm.login('moderator', 'findthem2026');
      vm.confirmMatch(x, c, seconds: 38);
      s.graphFocus = c;
      s.tab = 2;
    case 'tc04_public':
      final c = juan();
      s.push = [(vm) => CaseScreen(vm: vm, caseId: c)];
    case 'tc04_mod':
      final c = juan();
      vm.login('moderator', 'findthem2026');
      s.push = [(vm) => CaseScreen(vm: vm, caseId: c)];
    case 'tc05a':
      s.tab = 1;
      s.reportInput = tc01Input()
        ..barangay = ''
        ..marks = ''
        ..clothing = '';
      s.reportAutoSubmit = true;
    case 'tc05b':
      s.tab = 1;
      s.reportInput = tc01Input()..lastSeen = DateTime(2026, 11, 30, 18, 0);
      s.reportAutoSubmit = true;
    case 'tc05c':
      s.tab = 1;
      s.reportInput = tc01Input()
        ..age = 'abc'
        ..barangay = 'Brgy. Narnia';
      s.reportAutoSubmit = true;
    case 'tracker':
      final c = juan();
      final x = jun();
      vm.login('moderator', 'findthem2026');
      vm.confirmMatch(x, c, seconds: 38);
      s.push = [(vm) => CaseScreen(vm: vm, caseId: c)];
    case 'found':
      final c = juan();
      final x = jun();
      vm.login('moderator', 'findthem2026');
      vm.confirmMatch(x, c, seconds: 38);
      vm.setCaseStatus(c, CaseStatus.found);
      s.push = [(vm) => CaseScreen(vm: vm, caseId: c)];
    case 'share':
      final c = juan();
      s.push = [(vm) => ShareScreen(vm: vm, caseId: c)];
    case 'engine':
      s.push = [(vm) => const EngineTestScreen()];
    case 'tc05_after':
      for (final bad in [
        tc01Input()..barangay = ''..marks = ''..clothing = '',
        tc01Input()..lastSeen = DateTime(2026, 11, 30, 18, 0),
        tc01Input()..age = 'abc'..barangay = 'Brgy. Narnia',
      ]) {
        vm.submitCase(bad);
      }
  }
  return s;
}
