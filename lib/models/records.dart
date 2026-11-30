// The details kept on case and sighting nodes.

enum CaseStatus { open, found, closed }

enum SightingStatus { unverified, verified, rejected }

class CaseReport {
  final String id;
  final String givenName;
  final String surname;
  final String nickname;
  final String sex; // 'M' or 'F'
  final int age;
  final int? heightCm;
  final String hair;
  final String marks;
  final String clothing;
  final String barangay;
  final DateTime lastSeen;
  final String reporterName; // private
  final String reporterPhone; // private
  CaseStatus status;

  CaseReport({
    required this.id,
    required this.givenName,
    required this.surname,
    required this.nickname,
    required this.sex,
    required this.age,
    required this.heightCm,
    required this.hair,
    required this.marks,
    required this.clothing,
    required this.barangay,
    required this.lastSeen,
    required this.reporterName,
    required this.reporterPhone,
    this.status = CaseStatus.open,
  });

  String get displayName => nickname.isEmpty
      ? '$givenName $surname'
      : '$givenName "$nickname" $surname';
}

class Sighting {
  final String id;
  final String barangay;
  final DateTime seenAt;
  final String sex; // '', 'M' or 'F'
  final String ageGuess;
  final String hair;
  final String nameHeard;
  final String marks;
  final String clothing;
  final String source;
  SightingStatus status;

  Sighting({
    required this.id,
    required this.barangay,
    required this.seenAt,
    required this.sex,
    required this.ageGuess,
    this.hair = '',
    required this.nameHeard,
    required this.marks,
    required this.clothing,
    required this.source,
    this.status = SightingStatus.unverified,
  });

  String get summary {
    final parts = <String>[
      if (ageGuess.isNotEmpty) ageGuess,
      if (marks.isNotEmpty) marks,
      if (nameHeard.isNotEmpty) 'called "$nameHeard"',
    ];
    return parts.join(', ');
  }
}

/// Raw text typed into the report form, before validation.
class CaseInput {
  String givenName,
      surname,
      nickname,
      sex,
      age,
      height,
      hair,
      marks,
      clothing,
      barangay,
      reporterName,
      reporterPhone;
  DateTime? lastSeen;

  CaseInput({
    this.givenName = '',
    this.surname = '',
    this.nickname = '',
    this.sex = '',
    this.age = '',
    this.height = '',
    this.hair = '',
    this.marks = '',
    this.clothing = '',
    this.barangay = '',
    this.reporterName = '',
    this.reporterPhone = '',
    this.lastSeen,
  });
}

/// Raw text typed into the sighting form, before validation.
class SightingInput {
  String barangay, sex, ageGuess, hair, nameHeard, marks, clothing;
  DateTime? seenAt;

  SightingInput({
    this.barangay = '',
    this.sex = '',
    this.ageGuess = '',
    this.hair = '',
    this.nameHeard = '',
    this.marks = '',
    this.clothing = '',
    this.seenAt,
  });
}

/// One step in a case's history, shown in the case tracker.
class CaseEvent {
  final DateTime at;
  final String title;
  final String detail;
  const CaseEvent(this.at, this.title, this.detail);
  Map<String, Object?> toJson() => {'at': at.toIso8601String(), 't': title, 'd': detail};
  static CaseEvent fromJson(Map<String, dynamic> j) => CaseEvent(DateTime.parse(j['at'] as String), j['t'] as String, j['d'] as String);
}

Map<String, Object?> caseToJson(CaseReport c) => {
      'id': c.id, 'g': c.givenName, 'sn': c.surname, 'n': c.nickname, 'sx': c.sex, 'a': c.age, 'h': c.heightCm,
      'hr': c.hair, 'm': c.marks, 'cl': c.clothing, 'b': c.barangay, 'ls': c.lastSeen.toIso8601String(),
      'rn': c.reporterName, 'rp': c.reporterPhone, 'st': c.status.name,
    };
CaseReport caseFromJson(Map<String, dynamic> j) => CaseReport(
      id: j['id'] as String, givenName: j['g'] as String, surname: j['sn'] as String, nickname: j['n'] as String,
      sex: j['sx'] as String, age: j['a'] as int, heightCm: j['h'] as int?, hair: j['hr'] as String, marks: j['m'] as String,
      clothing: j['cl'] as String, barangay: j['b'] as String, lastSeen: DateTime.parse(j['ls'] as String),
      reporterName: j['rn'] as String, reporterPhone: j['rp'] as String, status: CaseStatus.values.byName(j['st'] as String),
    );

Map<String, Object?> sightingToJson(Sighting s) => {
      'id': s.id, 'b': s.barangay, 'at': s.seenAt.toIso8601String(), 'sx': s.sex, 'ag': s.ageGuess, 'hr': s.hair,
      'n': s.nameHeard, 'm': s.marks, 'cl': s.clothing, 'src': s.source, 'st': s.status.name,
    };
Sighting sightingFromJson(Map<String, dynamic> j) => Sighting(
      id: j['id'] as String, barangay: j['b'] as String, seenAt: DateTime.parse(j['at'] as String), sex: j['sx'] as String,
      ageGuess: j['ag'] as String, hair: j['hr'] as String, nameHeard: j['n'] as String, marks: j['m'] as String,
      clothing: j['cl'] as String, source: j['src'] as String, status: SightingStatus.values.byName(j['st'] as String),
    );
