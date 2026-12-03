import 'package:cloud_firestore/cloud_firestore.dart';

/// Places par créneau de rendez-vous, comptées sans exposer les rendez-vous des autres patients.
class SlotCounterService {
  static final _db = FirebaseFirestore.instance;

  /// Nombre maximal de patients par créneau.
  static const capacity = 4;

  static const _weekdays = {
    'lundi': DateTime.monday,
    'mardi': DateTime.tuesday,
    'mercredi': DateTime.wednesday,
    'jeudi': DateTime.thursday,
    'vendredi': DateTime.friday,
    'samedi': DateTime.saturday,
    'dimanche': DateTime.sunday,
  };

  /// Prochaine date (aujourd'hui compris) correspondant au jour choisi, ex. « Jeudi ».
  static DateTime nextDateFor(String dayName) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = _weekdays[dayName.toLowerCase().trim()] ?? today.weekday;
    final diff = (target - today.weekday + 7) % 7;
    return today.add(Duration(days: diff));
  }

  static String dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String keyFor(String ownerId, DateTime date, String slot) =>
      '${ownerId}_${dateKey(date)}_${slot.replaceAll(RegExp(r'[^0-9a-zA-Z]'), '')}';

  /// Réserve une place ; false si le créneau est complet.
  static Future<bool> reserve(String slotKey) {
    final ref = _db.collection('slot_counters').doc(slotKey);
    return _db.runTransaction<bool>((tx) async {
      final snap = await tx.get(ref);
      final count = (snap.data()?['count'] as num?)?.toInt() ?? 0;
      if (count >= capacity) return false;
      if (snap.exists) {
        tx.update(ref, {'count': count + 1});
      } else {
        tx.set(ref, {'count': 1});
      }
      return true;
    });
  }

  /// Libère la place d'un rendez-vous annulé ou refusé.
  static Future<void> release(Map<String, dynamic> appointment) async {
    final key = (appointment['slot_key'] ?? '').toString();
    if (key.isEmpty) return;
    final ref = _db.collection('slot_counters').doc(key);
    try {
      await _db.runTransaction((tx) async {
        final snap = await tx.get(ref);
        final count = (snap.data()?['count'] as num?)?.toInt() ?? 0;
        if (count > 0) tx.update(ref, {'count': count - 1});
      });
    } catch (_) {}
  }
}
