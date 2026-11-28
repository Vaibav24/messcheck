import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/checklist.dart';

/// One row of the "Defect & corrective action summary" table.
class Defect {
  int? itemNo; // which checklist point it came from (null = added by hand)
  String defect;
  String action;
  String responsible;
  String targetDate; // yyyy-MM-dd, or '' if not picked

  Defect({
    this.itemNo,
    this.defect = '',
    this.action = '',
    this.responsible = '',
    this.targetDate = '',
  });

  Map<String, dynamic> toMap() => {
        'itemNo': itemNo,
        'defect': defect,
        'action': action,
        'responsible': responsible,
        'targetDate': targetDate,
      };

  factory Defect.fromMap(Map<String, dynamic> m) => Defect(
        itemNo: (m['itemNo'] as num?)?.toInt(),
        defect: m['defect'] as String? ?? '',
        action: m['action'] as String? ?? '',
        responsible: m['responsible'] as String? ?? '',
        targetDate: m['targetDate'] as String? ?? '',
      );

  bool get isEmpty =>
      defect.trim().isEmpty &&
      action.trim().isEmpty &&
      responsible.trim().isEmpty &&
      targetDate.isEmpty;
}

/// A daily inspection. Stored at inspections/{messId}_{yyyy-MM-dd}, so a mess
/// can only have one inspection per day, and it is locked once created.
class Inspection {
  String messId;
  String date; // yyyy-MM-dd
  String shift; // always 'AM' for now (morning inspection)
  String messType; // 'college' | 'contractor' | ''
  String contractorName;
  String studentsFed;
  String auditTime; // HH:mm
  String asstSupervisor;
  String messSupervisor;
  bool supervisorSeen;

  /// itemNo -> true (pass) / false (fail). Missing = not answered yet.
  Map<int, bool> answers;

  /// itemNo -> note typed when the point failed.
  Map<int, String> notes;

  List<Defect> defects;
  String rating; // 'satisfactory' | 'action'

  // Filled on submit
  String inspectorUid;
  String inspectorName;
  DateTime? submittedAt;

  Inspection({
    required this.messId,
    required this.date,
    this.shift = 'AM',
    this.messType = '',
    this.contractorName = '',
    this.studentsFed = '',
    this.auditTime = '',
    this.asstSupervisor = '',
    this.messSupervisor = '',
    this.supervisorSeen = false,
    Map<int, bool>? answers,
    Map<int, String>? notes,
    List<Defect>? defects,
    this.rating = '',
    this.inspectorUid = '',
    this.inspectorName = '',
    this.submittedAt,
  })  : answers = answers ?? {},
        notes = notes ?? {},
        defects = defects ?? [];

  String get docId => '${messId}_$date';

  int get passCount => answers.values.where((v) => v).length;
  int get failCount => answers.values.where((v) => !v).length;
  bool get allAnswered => allItems.every((i) => answers.containsKey(i.no));
  List<int> get failedItems =>
      allItems.where((i) => answers[i.no] == false).map((i) => i.no).toList();

  String get suggestedRating =>
      (allAnswered && failCount == 0) ? 'satisfactory' : 'action';

  // ---- Firestore ----

  Map<String, dynamic> toFirestore() => {
        ..._baseMap(),
        'submittedAt': FieldValue.serverTimestamp(),
      };

  Map<String, dynamic> _baseMap() => {
        'messId': messId,
        'date': date,
        'shift': shift,
        'messType': messType,
        'contractorName': contractorName.trim(),
        'studentsFed': int.tryParse(studentsFed.trim()) ?? 0,
        'auditTime': auditTime,
        'asstSupervisor': asstSupervisor.trim(),
        'messSupervisor': messSupervisor.trim(),
        'supervisorSeen': supervisorSeen,
        'answers': {for (final e in answers.entries) '${e.key}': e.value},
        'notes': {
          for (final e in notes.entries)
            if (e.value.trim().isNotEmpty) '${e.key}': e.value.trim(),
        },
        'defects': defects.where((d) => !d.isEmpty).map((d) => d.toMap()).toList(),
        'passCount': passCount,
        'rating': rating.isEmpty ? suggestedRating : rating,
        'inspectorUid': inspectorUid,
        'inspectorName': inspectorName,
      };

  factory Inspection.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return Inspection._fromMap(d)
      ..submittedAt = (d['submittedAt'] as Timestamp?)?.toDate();
  }

  // ---- Local draft (saved on the phone while filling) ----

  Map<String, dynamic> toDraftJson() {
    final m = _baseMap();
    m['studentsFed'] = studentsFed; // keep exactly what was typed
    m['defects'] = defects.map((d) => d.toMap()).toList(); // keep empty rows too
    m['rating'] = rating;
    return m;
  }

  factory Inspection.fromDraftJson(Map<String, dynamic> m) => Inspection._fromMap(m);

  factory Inspection._fromMap(Map<String, dynamic> d) {
    final rawAnswers = (d['answers'] as Map?) ?? {};
    final rawNotes = (d['notes'] as Map?) ?? {};
    return Inspection(
      messId: d['messId'] as String? ?? '',
      date: d['date'] as String? ?? '',
      shift: d['shift'] as String? ?? 'AM',
      messType: d['messType'] as String? ?? '',
      contractorName: d['contractorName'] as String? ?? '',
      studentsFed: '${d['studentsFed'] ?? ''}',
      auditTime: d['auditTime'] as String? ?? '',
      asstSupervisor: d['asstSupervisor'] as String? ?? '',
      messSupervisor: d['messSupervisor'] as String? ?? '',
      supervisorSeen: d['supervisorSeen'] as bool? ?? false,
      answers: {
        for (final e in rawAnswers.entries)
          if (int.tryParse('${e.key}') != null) int.parse('${e.key}'): e.value == true,
      },
      notes: {
        for (final e in rawNotes.entries)
          if (int.tryParse('${e.key}') != null) int.parse('${e.key}'): '${e.value}',
      },
      defects: [
        for (final x in (d['defects'] as List?) ?? const [])
          Defect.fromMap(Map<String, dynamic>.from(x as Map)),
      ],
      rating: d['rating'] as String? ?? '',
      inspectorUid: d['inspectorUid'] as String? ?? '',
      inspectorName: d['inspectorName'] as String? ?? '',
    );
  }
}
