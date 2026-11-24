// Automated checks for the Objective 2 test cases (TC-01 to TC-05).
import 'package:findthem/demo.dart';
import 'package:findthem/models/graph.dart';
import 'package:findthem/models/records.dart';
import 'package:findthem/viewmodels/graph_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

GraphViewModel fresh() => GraphViewModel(clock: () => demoNow)..seedSampleCases();

void main() {
  test('TC-01 valid report creates Case, Person, Description, Trait and Reporter nodes with their edges', () {
    final vm = fresh();
    final r = vm.submitCase(tc01Input());
    expect(r.ok, isTrue);
    expect(vm.cases[r.id]!.status, CaseStatus.open);
    final types = vm.edges.where((e) => e.from == r.id).map((e) => e.type).toSet();
    expect(types, {EdgeType.about, EdgeType.describedAs, EdgeType.lastSeenIn, EdgeType.hasTrait, EdgeType.reportedBy});
    expect(r.newNodes.map((n) => n.type).toSet(),
        {NodeType.kase, NodeType.person, NodeType.description, NodeType.trait, NodeType.reporter});
    expect(vm.edges.firstWhere((e) => e.from == r.id && e.type == EdgeType.lastSeenIn).to, 'brgy:Lahug');
  });

  test('TC-02 sighting gets SEEN_IN and a POSSIBLE_MATCH to the TC-01 case', () {
    final vm = fresh();
    final c = vm.submitCase(tc01Input()).id!;
    final s = vm.submitSighting(tc02Input());
    expect(s.ok, isTrue);
    expect(s.newEdges.any((e) => e.type == EdgeType.seenIn && e.to == 'brgy:Apas'), isTrue);
    final m = s.newEdges.firstWhere((e) => e.type == EdgeType.possibleMatch);
    expect(m.to, c);
    expect(m.score, greaterThanOrEqualTo(0.5));
    expect(m.score, greaterThanOrEqualTo(0.55)); // threshold in section 3.6
    expect(m.reasons.join(' '), contains('nickname'));
  });

  test('TC-03 confirming creates CONFIRMED_AS and ROUTED_TO the Lahug station', () {
    final vm = fresh();
    final c = vm.submitCase(tc01Input()).id!;
    final s = vm.submitSighting(tc02Input()).id!;
    expect(() => vm.confirmMatch(s, c), throwsStateError); // residents cannot confirm
    vm.login('moderator', 'findthem2026');
    final added = vm.confirmMatch(s, c, seconds: 38);
    expect(added.map((e) => e.type), [EdgeType.confirmedAs, EdgeType.routedTo]);
    expect(added.last.to, 'station:Police Station 1 (sample)');
    expect(vm.reviewLogs.single.decision, 'confirmed');
    // the sighting now reaches the person: Sighting -CONFIRMED_AS-> Case -ABOUT-> Person
    final person = vm.edges.firstWhere((e) => e.from == c && e.type == EdgeType.about).to;
    expect(vm.nodes[person]!.type, NodeType.person);
  });

  test('TC-04 residents do not see REPORTED_BY; moderators do', () {
    final vm = fresh();
    final c = vm.submitCase(tc01Input()).id!;
    expect(vm.edgesOf(c).any((e) => e.type == EdgeType.reportedBy), isFalse);
    vm.login('moderator', 'findthem2026');
    expect(vm.edgesOf(c).any((e) => e.type == EdgeType.reportedBy), isTrue);
  });

  test('TC-05 invalid input is rejected and the graph does not change', () {
    final vm = fresh();
    final nodes = vm.nodes.length, edges = vm.edges.length;
    final a = vm.submitCase(tc01Input()..barangay = ''..marks = ''..clothing = '');
    final b = vm.submitCase(tc01Input()..lastSeen = DateTime(2026, 11, 30, 18, 0));
    final c = vm.submitCase(tc01Input()..age = 'abc'..barangay = 'Brgy. Narnia');
    expect(a.errors.keys, containsAll(['barangay', 'marks']));
    expect(b.errors.keys, ['lastSeen']);
    expect(c.errors.keys, containsAll(['age', 'barangay']));
    expect(vm.nodes.length, nodes);
    expect(vm.edges.length, edges);
  });
}
