/// The 6 CEG hostel messes (same ids as CEGrub, so data can be linked later).
class Mess {
  final String id;
  final String nameEn;
  final String nameTa;
  final String emoji;

  const Mess({
    required this.id,
    required this.nameEn,
    required this.nameTa,
    required this.emoji,
  });

  String name(String lang) => lang == 'ta' ? nameTa : nameEn;
}

const List<Mess> messes = [
  Mess(
    id: 'international',
    nameEn: 'International Hostel (NRI)',
    nameTa: 'சர்வதேச விடுதி (NRI)',
    emoji: '🌍',
  ),
  Mess(id: 'senior_veg', nameEn: 'Veg Mess', nameTa: 'சைவ உணவகம்', emoji: '🥦'),
  Mess(id: 'mega', nameEn: 'Mega Mess', nameTa: 'மெகா உணவகம்', emoji: '🏛️'),
  Mess(id: 'junior', nameEn: 'Junior Mess', nameTa: 'ஜூனியர் உணவகம்', emoji: '🧑‍🎓'),
  Mess(
    id: 'senior_nonveg',
    nameEn: 'Non-Veg Mess',
    nameTa: 'அசைவ உணவகம்',
    emoji: '🍗',
  ),
  Mess(id: 'pg', nameEn: 'PG Mess', nameTa: 'முதுநிலை (PG) உணவகம்', emoji: '🎓'),
];

Mess messById(String? id) =>
    messes.firstWhere((m) => m.id == id, orElse: () => messes.first);
