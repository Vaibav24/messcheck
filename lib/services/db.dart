import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';
import '../models/inspection.dart';

class AlreadySubmittedException implements Exception {}

class OfflineException implements Exception {}

/// All Firebase reads/writes in one place.
class Db {
  Db._();

  static final _fs = FirebaseFirestore.instance;
  static final _auth = FirebaseAuth.instance;

  static CollectionReference<Map<String, dynamic>> get _users =>
      _fs.collection('users');
  static CollectionReference<Map<String, dynamic>> get _inspections =>
      _fs.collection('inspections');

  // ---------- Auth ----------

  static Stream<User?> authChanges() => _auth.authStateChanges();

  static Future<void> login(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email.trim(), password: password);

  static Future<void> register(String email, String password) => _auth
      .createUserWithEmailAndPassword(email: email.trim(), password: password);

  static Future<void> resetPassword(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  static Future<void> logout() => _auth.signOut();

  // ---------- Users ----------

  static Stream<AppUser?> watchUser(String uid) => _users.doc(uid).snapshots().map(
        (doc) => doc.exists ? AppUser.fromDoc(doc) : null,
      );

  /// First-time profile. Always created as an unapproved inspector;
  /// the Firestore rules refuse anything else.
  static Future<void> createProfile({
    required String name,
    required String phone,
    required String designation,
    required String messId,
  }) {
    final u = _auth.currentUser!;
    return _users.doc(u.uid).set({
      'email': u.email ?? '',
      'name': name.trim(),
      'phone': phone.trim(),
      'designation': designation.trim(),
      'messId': messId,
      'role': 'inspector',
      'approved': false,
      'removed': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Warden only: every inspector account.
  static Stream<List<AppUser>> watchInspectors() => _users
      .where('role', isEqualTo: 'inspector')
      .snapshots()
      .map((s) => s.docs.map(AppUser.fromDoc).toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())));

  static Future<void> setApproved(String uid, bool approved) => _users
      .doc(uid)
      .update({'approved': approved, 'removed': !approved});

  static Future<void> setMess(String uid, String messId) =>
      _users.doc(uid).update({'messId': messId});

  // ---------- Inspections ----------

  /// Today's (or any day's) inspection for one mess, live.
  static Stream<Inspection?> watchInspection(String messId, String date) =>
      _inspections.doc('${messId}_$date').snapshots().map(
            (doc) => doc.exists ? Inspection.fromFirestore(doc) : null,
          );

  /// All inspections of one mess, newest first.
  static Stream<List<Inspection>> watchMessHistory(String messId) => _inspections
      .where('messId', isEqualTo: messId)
      .snapshots()
      .map((s) => s.docs.map(Inspection.fromFirestore).toList()
        ..sort((a, b) => b.date.compareTo(a.date)));

  /// Warden only: all inspections for a date.
  static Stream<List<Inspection>> watchDay(String date) => _inspections
      .where('date', isEqualTo: date)
      .snapshots()
      .map((s) => s.docs.map(Inspection.fromFirestore).toList());

  /// Submit once. Fails if this mess already has an inspection for the day.
  /// Needs internet (transactions don't run offline), so nothing gets
  /// "half submitted".
  static Future<void> submit(Inspection insp) async {
    final ref = _inspections.doc(insp.docId);
    try {
      await _fs.runTransaction((tx) async {
        final existing = await tx.get(ref);
        if (existing.exists) throw AlreadySubmittedException();
        tx.set(ref, insp.toFirestore());
      }).timeout(const Duration(seconds: 20));
    } on AlreadySubmittedException {
      rethrow;
    } on TimeoutException {
      throw OfflineException();
    } on FirebaseException catch (e) {
      if (e.code == 'unavailable' || e.code == 'deadline-exceeded') {
        throw OfflineException();
      }
      if (e.code == 'permission-denied') {
        // Most likely someone else submitted first (rules forbid overwrite).
        DocumentSnapshot<Map<String, dynamic>> snap;
        try {
          snap = await ref.get(const GetOptions(source: Source.server));
        } catch (_) {
          throw OfflineException();
        }
        if (snap.exists) throw AlreadySubmittedException();
      }
      rethrow;
    }
  }
}
