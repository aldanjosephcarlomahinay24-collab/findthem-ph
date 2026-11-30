// The knowledge graph model of FindThem.ph (Specific Objective 2): persons, cases,
// sightings, barangays, descriptions and reporters, and the relationships between them.

/// The eight kinds of node in the graph.
enum NodeType { person, kase, sighting, barangay, description, trait, reporter, station }

extension NodeTypeName on NodeType {
  String get label => switch (this) {
        NodeType.person => 'Person',
        NodeType.kase => 'Case',
        NodeType.description => 'Description',
        NodeType.sighting => 'Sighting',
        NodeType.barangay => 'Barangay',
        NodeType.reporter => 'Reporter',
        NodeType.trait => 'Trait',
        NodeType.station => 'Police station',
      };
}

/// The nine kinds of edge. Each one has a fixed "from" and "to" node type.
enum EdgeType {
  about, // Case -> Person (the person the case is about)
  describedAs, // Case -> Description (hair, height, clothing)
  lastSeenIn, // Case -> Barangay
  reportedBy, // Case -> Reporter (moderators only)
  hasTrait, // Case -> Trait
  seenIn, // Sighting -> Barangay
  possibleMatch, // Sighting -> Case (suggested by the engine)
  confirmedAs, // Sighting -> Case (confirmed by a moderator)
  routedTo, // Case -> Police station
}

extension EdgeTypeName on EdgeType {
  String get label => switch (this) {
        EdgeType.about => 'ABOUT',
        EdgeType.describedAs => 'DESCRIBED_AS',
        EdgeType.lastSeenIn => 'LAST_SEEN_IN',
        EdgeType.reportedBy => 'REPORTED_BY',
        EdgeType.hasTrait => 'HAS_TRAIT',
        EdgeType.seenIn => 'SEEN_IN',
        EdgeType.possibleMatch => 'POSSIBLE_MATCH',
        EdgeType.confirmedAs => 'CONFIRMED_AS',
        EdgeType.routedTo => 'ROUTED_TO',
      };

  /// Edges the public is never allowed to see.
  bool get isPrivate => this == EdgeType.reportedBy;
}

class GraphNode {
  final String id;
  final NodeType type;
  final String label;
  const GraphNode(this.id, this.type, this.label);

  bool get isPrivate => type == NodeType.reporter;
}

class GraphEdge {
  final String from;
  final String to;
  final EdgeType type;
  final double? score; // only on POSSIBLE_MATCH
  final List<String> reasons; // why the engine suggested it
  final List<String> against; // what does not fit
  final String? by; // who created it, for moderator decisions
  final DateTime createdAt;

  GraphEdge(this.from, this.to, this.type,
      {this.score, this.reasons = const [], this.against = const [], this.by, DateTime? createdAt})
      : createdAt = createdAt ?? DateTime.now();
}

// ---------------------------------------------------------------- saving
Map<String, Object?> nodeToJson(GraphNode n) => {'id': n.id, 't': n.type.name, 'l': n.label};
GraphNode nodeFromJson(Map<String, dynamic> j) =>
    GraphNode(j['id'] as String, NodeType.values.byName(j['t'] as String), j['l'] as String);

Map<String, Object?> edgeToJson(GraphEdge e) => {
      'f': e.from, 'to': e.to, 't': e.type.name, 's': e.score, 'r': e.reasons, 'a': e.against, 'b': e.by,
      'c': e.createdAt.toIso8601String(),
    };
GraphEdge edgeFromJson(Map<String, dynamic> j) => GraphEdge(j['f'] as String, j['to'] as String, EdgeType.values.byName(j['t'] as String),
    score: (j['s'] as num?)?.toDouble(),
    reasons: List<String>.from(j['r'] as List),
    against: List<String>.from(j['a'] as List),
    by: j['b'] as String?,
    createdAt: DateTime.parse(j['c'] as String));
