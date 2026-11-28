import 'dart:convert';

import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/inspection.dart';

/// Saves the half-filled form on the phone, so nothing is lost if the app
/// closes or there's no signal. Also remembers last-used names (contractor,
/// supervisors) to pre-fill tomorrow's form.
class LocalStore {
  LocalStore._();

  static String _draftKey(String messId, String date) => 'draft_${messId}_$date';
  static const _lastHeaderKey = 'last_header';

  static Future<Inspection?> loadDraft(String messId, String date) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_draftKey(messId, date));
    if (raw == null) return null;
    try {
      return Inspection.fromDraftJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  static Future<bool> hasDraft(String messId, String date) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(_draftKey(messId, date));
  }

  static Future<void> saveDraft(Inspection insp) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _draftKey(insp.messId, insp.date),
      jsonEncode(insp.toDraftJson()),
    );
  }

  /// Removes the draft after submitting, plus any old drafts from past days.
  static Future<void> clearDrafts() async {
    final prefs = await SharedPreferences.getInstance();
    for (final k in prefs.getKeys().where((k) => k.startsWith('draft_')).toList()) {
      await prefs.remove(k);
    }
  }

  static Future<void> saveLastHeader(Inspection insp) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _lastHeaderKey,
      jsonEncode({
        'messType': insp.messType,
        'contractorName': insp.contractorName,
        'asstSupervisor': insp.asstSupervisor,
        'messSupervisor': insp.messSupervisor,
      }),
    );
  }

  /// A fresh inspection for today, pre-filled with yesterday's names.
  static Future<Inspection> newInspection(String messId) async {
    final prefs = await SharedPreferences.getInstance();
    final insp = Inspection(
      messId: messId,
      date: todayKey(),
      auditTime: DateFormat('HH:mm').format(DateTime.now()),
    );
    final raw = prefs.getString(_lastHeaderKey);
    if (raw != null) {
      try {
        final m = jsonDecode(raw) as Map<String, dynamic>;
        insp
          ..messType = m['messType'] as String? ?? ''
          ..contractorName = m['contractorName'] as String? ?? ''
          ..asstSupervisor = m['asstSupervisor'] as String? ?? ''
          ..messSupervisor = m['messSupervisor'] as String? ?? '';
      } catch (_) {}
    }
    return insp;
  }
}

/// yyyy-MM-dd for today (phone's local date).
String todayKey() => dateKey(DateTime.now());

String dateKey(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

DateTime parseDateKey(String s) => DateFormat('yyyy-MM-dd').parse(s);

/// e.g. "Sat, 28 Nov 2026"
String prettyDate(String key) {
  try {
    return DateFormat('EEE, d MMM yyyy').format(parseDateKey(key));
  } catch (_) {
    return key;
  }
}

/// e.g. "28/11/2026"
String shortDate(String key) {
  try {
    return DateFormat('dd/MM/yyyy').format(parseDateKey(key));
  } catch (_) {
    return key;
  }
}
