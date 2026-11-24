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
