import 'package:cloud_firestore/cloud_firestore.dart';

/// A MessCheck account, stored at users/{uid} in Firestore.
///
/// role: 'inspector' or 'warden'. New accounts are always inspectors with
/// approved = false. The warden role can only be set from the Firebase console.
class AppUser {
  final String uid;
  final String email;
  final String name;
  final String phone;
  final String designation;
  final String messId;
  final String role;
  final bool approved;
  final bool removed;
  final DateTime? createdAt;

  const AppUser({
    required this.uid,
    required this.email,
    required this.name,
    required this.phone,
    required this.designation,
    required this.messId,
    required this.role,
    required this.approved,
    required this.removed,
    this.createdAt,
  });

  bool get isWarden => role == 'warden';

  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return AppUser(
      uid: doc.id,
      email: d['email'] as String? ?? '',
      name: d['name'] as String? ?? '',
      phone: d['phone'] as String? ?? '',
      designation: d['designation'] as String? ?? '',
      messId: d['messId'] as String? ?? '',
      role: d['role'] as String? ?? 'inspector',
      approved: d['approved'] as bool? ?? false,
      removed: d['removed'] as bool? ?? false,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}
