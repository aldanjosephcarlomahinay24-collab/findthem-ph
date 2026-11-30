// The ViewModel: owns the knowledge graph and every rule that changes it.
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../data/barangays.dart';
import '../engine/matcher.dart';
import '../models/graph.dart';
import '../models/records.dart';

class SaveResult {
  final Map<String, String> errors; // field -> message
  final String? id; // new case or sighting id when saved
  final List<GraphNode> newNodes;
  final List<GraphEdge> newEdges;
  const SaveResult(this.errors, this.id, this.newNodes, this.newEdges);
  bool get ok => errors.isEmpty;
}

class ReviewLog {
  final String sightingId, caseId, decision, moderator;
  final int seconds;
  ReviewLog(this.sightingId, this.caseId, this.decision, this.moderator, this.seconds);
  Map<String, Object?> toJson() => {'s': sightingId, 'c': caseId, 'd': decision, 'm': moderator, 'sec': seconds};
  static ReviewLog fromJson(Map<String, dynamic> j) =>
      ReviewLog(j['s'] as String, j['c'] as String, j['d'] as String, j['m'] as String, j['sec'] as int);
}

class GraphViewModel extends ChangeNotifier {
  final Map<String, GraphNode> nodes = {};
  final List<GraphEdge> edges = [];
  final Map<String, CaseReport> cases = {};
  final Map<String, Sighting> sightings = {};
  final List<ReviewLog> reviewLogs = [];
  final Map<String, List<CaseEvent>> history = {}; // case id -> tracker steps

  /// Called with the whole graph as JSON after every change, so it can be saved.
  void Function(String json)? onSave;
  DateTime Function() clock;
  int _caseSeq = 0, _sightSeq = 0;

  String? moderator; // logged in moderator, or null for a resident
  bool get isModerator => moderator != null;

  GraphViewModel({DateTime Function()? clock}) : clock = clock ?? DateTime.now {
    // Barangays and stations exist before any report arrives.
    for (final b in barangays) {
      nodes['brgy:${b.name}'] = GraphNode('brgy:${b.name}', NodeType.barangay, b.name);
    }
    for (final s in stations) {
      nodes['station:$s'] = GraphNode('station:$s', NodeType.station, s);
    }
  }

  // ---------------------------------------------------------------- reads
  int get openCount => cases.values.where((c) => c.status == CaseStatus.open).length;

  List<CaseReport> searchCases(String query) {
    final q = query.trim().toLowerCase();
    final list = cases.values.where((c) {
      if (q.isEmpty) return true;
      return '${c.givenName} ${c.surname} ${c.nickname} ${c.barangay}'.toLowerCase().contains(q);
    }).toList()
      ..sort((a, b) => a.status == b.status ? b.lastSeen.compareTo(a.lastSeen) : a.status.index.compareTo(b.status.index));
    return list;
  }

  /// Edges touching a node. Residents never see private edges or nodes.
  List<GraphEdge> edgesOf(String nodeId) => edges
      .where((e) => e.from == nodeId || e.to == nodeId)
      .where((e) => isModerator || !e.type.isPrivate)
      .toList();

  int get visibleNodeCount => nodes.values.where((n) => isModerator || !n.isPrivate).length;
  int get visibleEdgeCount => edges.where((e) => isModerator || !e.type.isPrivate).length;

  List<Sighting> sightingsOf(String caseId) => edges
      .where((e) => e.to == caseId && (e.type == EdgeType.confirmedAs || e.type == EdgeType.possibleMatch))
      .map((e) => sightings[e.from]!)
      .toSet()
      .toList();

  List<GraphEdge> get pendingMatches => edges
      .where((e) =>
          e.type == EdgeType.possibleMatch &&
          sightings[e.from]!.status == SightingStatus.unverified &&
          cases[e.to]!.status == CaseStatus.open)
      .toList()
    ..sort((a, b) => b.score!.compareTo(a.score!));

  // ---------------------------------------------------------------- validation
  Map<String, String> validateCase(CaseInput i) {
    final e = <String, String>{};
    final now = clock();
    if (i.givenName.trim().isEmpty) e['givenName'] = 'Enter the given name';
    if (i.sex != 'M' && i.sex != 'F') e['sex'] = 'Choose M or F';
    final age = int.tryParse(i.age.trim());
    if (age == null || age < 0 || age > 120) e['age'] = 'Numbers only, 0 to 120';
    if (i.height.trim().isNotEmpty) {
      final h = int.tryParse(i.height.trim());
      if (h == null || h < 40 || h > 230) e['height'] = 'Height in cm, 40 to 230';
    }
    if (i.marks.trim().isEmpty && i.clothing.trim().isEmpty) {
      e['marks'] = 'Describe at least one mark or the clothing';
    }
    if (i.barangay.trim().isEmpty) {
      e['barangay'] = 'Enter the barangay where they were last seen';
    } else if (findBarangay(i.barangay) == null) {
      e['barangay'] = 'Not a Cebu City barangay in our list';
    }
    if (i.lastSeen == null) {
      e['lastSeen'] = 'Enter when they were last seen';
    } else if (i.lastSeen!.isAfter(now)) {
      e['lastSeen'] = 'Last seen time cannot be in the future';
    }
    if (i.reporterName.trim().isEmpty) e['reporterName'] = 'Enter your name';
    if (!RegExp(r'^(09|\+639)\d{9}$').hasMatch(i.reporterPhone.replaceAll(' ', ''))) {
      e['reporterPhone'] = 'Enter a PH mobile number, e.g. 0917 123 4567';
    }
    return e;
  }

  Map<String, String> validateSighting(SightingInput i) {
    final e = <String, String>{};
    if (i.barangay.trim().isEmpty) {
      e['barangay'] = 'Enter the barangay';
    } else if (findBarangay(i.barangay) == null) {
      e['barangay'] = 'Not a Cebu City barangay in our list';
    }
    if (i.seenAt == null) {
      e['seenAt'] = 'Enter when you saw them';
    } else if (i.seenAt!.isAfter(clock())) {
      e['seenAt'] = 'Time cannot be in the future';
    }
    if (i.marks.trim().isEmpty && i.clothing.trim().isEmpty && i.nameHeard.trim().isEmpty) {
      e['marks'] = 'Tell us at least one thing you noticed';
    }
    return e;
  }

  // ---------------------------------------------------------------- writes
  /// Saves a report. On any error nothing is written to the graph.
  SaveResult submitCase(CaseInput i) {
    final errors = validateCase(i);
    if (errors.isNotEmpty) return SaveResult(errors, null, const [], const []);

    final b = findBarangay(i.barangay)!;
    final id = 'case:${++_caseSeq}';
    final c = CaseReport(
      id: id,
      givenName: i.givenName.trim(),
      surname: i.surname.trim(),
      nickname: i.nickname.trim(),
      sex: i.sex,
      age: int.parse(i.age.trim()),
      heightCm: int.tryParse(i.height.trim()),
      hair: i.hair.trim(),
      marks: i.marks.trim(),
      clothing: i.clothing.trim(),
      barangay: b.name,
      lastSeen: i.lastSeen!,
      reporterName: i.reporterName.trim(),
      reporterPhone: i.reporterPhone.trim(),
    );
    final n = _caseSeq;
    final newNodes = <GraphNode>[
      GraphNode(id, NodeType.kase, 'Case: ${c.givenName} ${c.surname}'.trim()),
      GraphNode('person:$n', NodeType.person, c.displayName),
      GraphNode('reporter:$n', NodeType.reporter, c.reporterName),
    ];
    final newEdges = <GraphEdge>[
      GraphEdge(id, 'person:$n', EdgeType.about),
      GraphEdge(id, 'brgy:${b.name}', EdgeType.lastSeenIn),
      GraphEdge(id, 'reporter:$n', EdgeType.reportedBy),
    ];
    final desc = [
      if (c.hair.isNotEmpty) '${c.hair} hair',
      if (c.heightCm != null) '${c.heightCm} cm',
      if (c.clothing.isNotEmpty) c.clothing,
    ].join(', ');
    if (desc.isNotEmpty) {
      newNodes.add(GraphNode('desc:$n', NodeType.description, desc));
      newEdges.add(GraphEdge(id, 'desc:$n', EdgeType.describedAs));
    }
    if (c.marks.isNotEmpty) {
      final t = 'trait:$n';
      newNodes.add(GraphNode(t, NodeType.trait, c.marks));
      newEdges.add(GraphEdge(id, t, EdgeType.hasTrait));
    }
    cases[id] = c;
    _event(id, 'Report submitted', 'Last seen in ${b.name}. Status: Open.', at: clock());
    for (final n in newNodes) {
      nodes[n.id] = n;
    }
    edges.addAll(newEdges);
    notifyListeners();
    return SaveResult(const {}, id, newNodes, newEdges);
  }

  /// Saves a sighting, links it to its barangay, then asks the engine for matches.
  SaveResult submitSighting(SightingInput i, {String source = 'Resident'}) {
    final errors = validateSighting(i);
    if (errors.isNotEmpty) return SaveResult(errors, null, const [], const []);

    final b = findBarangay(i.barangay)!;
    final id = 'sighting:${++_sightSeq}';
    final s = Sighting(
      id: id,
      barangay: b.name,
      seenAt: i.seenAt!,
      sex: i.sex,
      ageGuess: i.ageGuess.trim(),
      hair: i.hair.trim(),
      nameHeard: i.nameHeard.trim(),
      marks: i.marks.trim(),
      clothing: i.clothing.trim(),
      source: source,
    );
    sightings[id] = s;
    final node = GraphNode(id, NodeType.sighting, 'Sighting $_sightSeq · ${b.name}');
    nodes[id] = node;
    final newEdges = <GraphEdge>[GraphEdge(id, 'brgy:${b.name}', EdgeType.seenIn)];
    final open = cases.values.where((c) => c.status == CaseStatus.open);
    for (final m in rankCases(s, open)) {
      newEdges.add(GraphEdge(id, m.caseId, EdgeType.possibleMatch, score: m.total, reasons: m.reasons, against: m.against));
      _event(m.caseId, 'Sighting received', 'Seen in ${b.name}. Waiting for a police moderator.', at: clock());
    }
    edges.addAll(newEdges);
    notifyListeners();
    return SaveResult(const {}, id, [node], newEdges);
  }

  void _event(String caseId, String title, String detail, {required DateTime at}) =>
      (history[caseId] ??= []).add(CaseEvent(at, title, detail));

  /// Moderator updates a case: Found or Closed (Objective 3b).
  void setCaseStatus(String caseId, CaseStatus status) {
    if (!isModerator) throw StateError('Only moderators can change a case status');
    final c = cases[caseId]!;
    if (c.status == status) return;
    c.status = status;
    _event(caseId, switch (status) {
      CaseStatus.found => 'Marked as found',
      CaseStatus.closed => 'Case closed',
      CaseStatus.open => 'Case reopened',
    }, 'Updated by $moderator.', at: clock());
    notifyListeners();
  }

  // ---------------------------------------------------------------- saving
  bool _loading = false;

  @override
  void notifyListeners() {
    super.notifyListeners();
    if (!_loading) onSave?.call(toJson());
  }

  String toJson() => jsonEncode({
        'v': 1,
        'cs': _caseSeq,
        'ss': _sightSeq,
        'nodes': nodes.values.map(nodeToJson).toList(),
        'edges': edges.map(edgeToJson).toList(),
        'cases': cases.values.map(caseToJson).toList(),
        'sightings': sightings.values.map(sightingToJson).toList(),
        'logs': reviewLogs.map((l) => l.toJson()).toList(),
        'history': history.map((k, v) => MapEntry(k, v.map((e) => e.toJson()).toList())),
      });

  /// Loads a saved graph. Returns false if the data is missing or unreadable.
  bool loadJson(String? raw) {
    if (raw == null) return false;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      _loading = true;
      nodes
        ..clear()
        ..addEntries((j['nodes'] as List).map((x) => nodeFromJson(x as Map<String, dynamic>)).map((n) => MapEntry(n.id, n)));
      edges
        ..clear()
        ..addAll((j['edges'] as List).map((x) => edgeFromJson(x as Map<String, dynamic>)));
      cases
        ..clear()
        ..addEntries((j['cases'] as List).map((x) => caseFromJson(x as Map<String, dynamic>)).map((c) => MapEntry(c.id, c)));
      sightings
        ..clear()
        ..addEntries((j['sightings'] as List).map((x) => sightingFromJson(x as Map<String, dynamic>)).map((x) => MapEntry(x.id, x)));
      reviewLogs
        ..clear()
        ..addAll((j['logs'] as List).map((x) => ReviewLog.fromJson(x as Map<String, dynamic>)));
      history
        ..clear()
        ..addAll((j['history'] as Map<String, dynamic>).map((k, v) =>
            MapEntry(k, (v as List).map((e) => CaseEvent.fromJson(e as Map<String, dynamic>)).toList())));
      _caseSeq = j['cs'] as int;
      _sightSeq = j['ss'] as int;
      return true;
    } catch (_) {
      return false;
    } finally {
      _loading = false;
    }
  }

  /// Starts over with only the sample cases.
  void resetDemo() {
    _loading = true;
    for (final k in nodes.keys.toList()) {
      if (!k.startsWith('brgy:') && !k.startsWith('station:')) nodes.remove(k);
    }
    edges.clear();
    cases.clear();
    sightings.clear();
    reviewLogs.clear();
    history.clear();
    _caseSeq = 0;
    _sightSeq = 0;
    seedSampleCases();
    _loading = false;
    notifyListeners();
  }

  bool login(String user, String pass) {
    if (user.trim() == 'moderator' && pass == 'findthem2026') {
      moderator = 'Moderator (demo account)';
      notifyListeners();
      return true;
    }
    return false;
  }

  void logout() {
    moderator = null;
    notifyListeners();
  }

  /// Moderator confirms a suggested match: CONFIRMED_AS, then ROUTED_TO.
  List<GraphEdge> confirmMatch(String sightingId, String caseId, {int seconds = 0}) {
    if (!isModerator) throw StateError('Only moderators can confirm a match');
    final c = cases[caseId]!;
    final station = findBarangay(c.barangay)!.station;
    final added = <GraphEdge>[GraphEdge(sightingId, caseId, EdgeType.confirmedAs, by: moderator)];
    final routed = edges.any((e) => e.from == caseId && e.type == EdgeType.routedTo);
    if (!routed) added.add(GraphEdge(caseId, 'station:$station', EdgeType.routedTo, by: moderator));
    sightings[sightingId]!.status = SightingStatus.verified;
    edges.addAll(added);
    _event(caseId, 'Match confirmed', 'A moderator confirmed the sighting in ${sightings[sightingId]!.barangay}.', at: clock());
    if (!routed) _event(caseId, 'Routed to police', 'Sent to ${station.replaceAll(' (sample)', '')}, which covers ${c.barangay}.', at: clock());
    reviewLogs.add(ReviewLog(sightingId, caseId, 'confirmed', moderator!, seconds));
    notifyListeners();
    return added;
  }

  void rejectMatch(String sightingId, String caseId, {int seconds = 0}) {
    if (!isModerator) throw StateError('Only moderators can reject a match');
    sightings[sightingId]!.status = SightingStatus.rejected;
    _event(caseId, 'Sighting rejected', 'A moderator found it was not this person.', at: clock());
    reviewLogs.add(ReviewLog(sightingId, caseId, 'rejected', moderator!, seconds));
    notifyListeners();
  }

  /// Two earlier cases so the lists are not empty. Invented people.
  void seedSampleCases() {
    final now = clock();
    submitCase(CaseInput(
      givenName: 'Maria', surname: 'Santos', nickname: 'Mia', sex: 'F', age: '9', height: '125',
      hair: 'Long, black', marks: 'Scar on right knee', clothing: 'Yellow school uniform',
      barangay: 'Guadalupe', lastSeen: now.subtract(const Duration(days: 2, hours: 3)),
      reporterName: 'Liza Santos', reporterPhone: '09171112222',
    ));
    submitCase(CaseInput(
      givenName: 'Roberto', surname: 'Lim', nickname: 'Obet', sex: 'M', age: '72', height: '160',
      hair: 'Gray, short', marks: 'Walks with a cane', clothing: 'Blue polo, brown slippers',
      barangay: 'Talamban', lastSeen: now.subtract(const Duration(days: 5)),
      reporterName: 'Carlo Lim', reporterPhone: '09183334444',
    ));
  }
}
