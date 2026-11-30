// Objective 3 features added to the prototype.
import 'package:findthem/demo.dart';
import 'package:findthem/models/graph.dart';
import 'package:findthem/models/records.dart';
import 'package:findthem/viewmodels/graph_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

GraphViewModel fresh() => GraphViewModel(clock: () => demoNow)..seedSampleCases();

void main() {
  test('case tracker records each step from report to routing', () {
    final vm = fresh();
    final c = vm.submitCase(tc01Input()).id!;
    final s = vm.submitSighting(tc02Input()).id!;
    vm.login('moderator', 'findthem2026');
    vm.confirmMatch(s, c, seconds: 12);
    expect(vm.history[c]!.map((e) => e.title).toList(),
        ['Report submitted', 'Sighting received', 'Match confirmed', 'Routed to police']);
  });

  test('only a moderator can mark a case as found, and it leaves the review queue', () {
    final vm = fresh();
    final c = vm.submitCase(tc01Input()).id!;
    vm.submitSighting(tc02Input());
    expect(() => vm.setCaseStatus(c, CaseStatus.found), throwsStateError);
    vm.login('moderator', 'findthem2026');
    vm.setCaseStatus(c, CaseStatus.found);
    expect(vm.cases[c]!.status, CaseStatus.found);
    expect(vm.history[c]!.last.title, 'Marked as found');
    expect(vm.pendingMatches, isEmpty); // found cases are not reviewed any more
  });

  test('the whole graph survives saving and loading (no data lost on refresh)', () {
    final vm = fresh();
    final c = vm.submitCase(tc01Input()).id!;
    vm.submitSighting(tc02Input());
    final saved = vm.toJson();
    final back = GraphViewModel(clock: () => demoNow);
    expect(back.loadJson(saved), isTrue);
    expect(back.nodes.length, vm.nodes.length);
    expect(back.edges.length, vm.edges.length);
    expect(back.cases[c]!.displayName, 'Juan Dela Cruz');
    expect(back.edges.where((e) => e.type == EdgeType.possibleMatch).single.score, closeTo(0.92, 0.01));
    expect(back.history[c]!.length, 2);
  });

  test('broken saved data is ignored instead of crashing the app', () {
    expect(GraphViewModel().loadJson('{not json'), isFalse);
    expect(GraphViewModel().loadJson(null), isFalse);
  });
}
