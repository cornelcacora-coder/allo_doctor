import '/auth/firebase_auth/auth_util.dart';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import '/backend/notification_service.dart';

/// Médecin titulaire d'un dossier (care_episode) et relais entre médecins d'un même service.
///
/// Un dossier n'a qu'un titulaire. Pour le transmettre, le titulaire désigne un collègue en garde :
/// un code à usage unique (30 min) est généré, que le titulaire communique en personne.
/// Le code est stocké dans `episode_handover_codes`, illisible par tous : seules les règles
/// Firestore le comparent. La prise de relais n'est acceptée que si, dans le même lot d'écritures,
/// l'accès est inscrit au journal du patient et le responsable de l'établissement est notifié.
class DossierRelayService {
  static final _db = FirebaseFirestore.instance;
  static const holderRoles = ['medecin', 'chef_service', 'interne'];
  static const codeValidity = Duration(minutes: 30);
  static const _codeAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  static bool canHoldDossier(String role) => holderRoles.contains(role.toLowerCase());

  static DocumentReference<Map<String, dynamic>> _episode(String id) =>
      _db.collection('care_episodes').doc(id);

  static String _generateCode() {
    final rnd = Random.secure();
    return List.generate(6, (_) => _codeAlphabet[rnd.nextInt(_codeAlphabet.length)]).join();
  }

  static String formatWhen(DateTime t) => DateFormat("dd/MM/yyyy 'à' HH:mm").format(t);

  /// Médecins actifs du service (hors soi-même), avec leur statut de garde.
  static Future<List<Map<String, dynamic>>> serviceDoctors({
    required String clinicId,
    required String serviceId,
    required String excludeUid,
  }) async {
    final snap = await _db
        .collection('establishment_memberships')
        .where('clinic_id', isEqualTo: clinicId)
        .where('service_id', isEqualTo: serviceId)
        .where('status', isEqualTo: 'active')
        .get();
    return snap.docs
        .map((d) => d.data())
        .where((m) =>
            (m['user_uid'] ?? '') != excludeUid &&
            (m['user_uid'] ?? '').toString().isNotEmpty &&
            canHoldDossier((m['role'] ?? '').toString()))
        .toList();
  }

  /// Nombre de dossiers actifs dont l'utilisateur est titulaire dans son service.
  static Future<int> heldEpisodeCount({
    required String clinicId,
    required String serviceId,
    required String uid,
  }) async {
    if (serviceId.isEmpty) return 0;
    final snap = await heldEpisodes(clinicId: clinicId, serviceId: serviceId, uid: uid).get();
    return snap.docs.length;
  }

  /// Dossiers actifs dont l'utilisateur est titulaire dans son service.
  static Query<Map<String, dynamic>> heldEpisodes({
    required String clinicId,
    required String serviceId,
    required String uid,
  }) =>
      _db
          .collection('care_episodes')
          .where('clinic_id', isEqualTo: clinicId)
          .where('current_service_id', isEqualTo: serviceId)
          .where('attending_uid', isEqualTo: uid)
          .where('status', isEqualTo: 'active');

  /// Soignants sans titulariat médical : préfixe des champs du dossier ('nurse' ou 'aide'),
  /// null si le métier n'a pas de patients confiés.
  static String? carePrefix(String role) {
    final r = role.toLowerCase();
    if (r == 'infirmier' || r == 'infirmiere') return 'nurse';
    if (r == 'aide_soignant') return 'aide';
    return null;
  }

  /// Confie des patients à un collègue du même métier, avec trace de qui, à qui et quand.
  static Future<void> assignCare({
    required String prefix,
    required String clinicId,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> episodes,
    required String fromUid,
    required String fromName,
    required String toUid,
    required String toName,
  }) async {
    final names = episodes.map((e) => (e.data()['patient_name'] ?? 'Patient').toString()).join(', ');
    final details = '$fromName a confié ${episodes.length} patient(s) à $toName le '
        '${formatWhen(DateTime.now())} : $names.';

    final batch = _db.batch();
    for (final e in episodes) {
      final data = e.data();
      batch.update(e.reference, {
        '${prefix}_uid': toUid,
        '${prefix}_name': toName,
        '${prefix}_from_name': fromName,
        '${prefix}_since': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      });
      batch.set(_db.collection('patient_audit_logs').doc(), {
        'clinic_id': clinicId,
        'clinic_name': data['clinic_name'] ?? '',
        'patient_uid': data['patient_uid'] ?? '',
        'actor_uid': fromUid,
        'actor_name': fromName,
        'service_name': data['current_service_name'] ?? '',
        'action': 'patient_confie',
        'details': '$fromName a confié ${data['patient_name'] ?? 'le patient'} à $toName.',
        'episode_id': e.id,
        'created_at': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();

    // Le patient reste confié même si une notification échoue.
    for (final recipient in [toUid, clinicId]) {
      try {
        await NotificationService.sendNotification(
          recipientUid: recipient,
          title: '📁 Patients confiés',
          message: details,
          type: 'dossier_attribue',
          referenceId: episodes.first.id,
        );
      } catch (_) {}
    }
  }

  /// Un médecin en garde prend en charge un dossier sans titulaire.
  static Future<void> claim({
    required String episodeId,
    required Map<String, dynamic> episode,
    required String uid,
    required String name,
  }) async {
    await _db.runTransaction((tx) async {
      final snap = await tx.get(_episode(episodeId));
      if (((snap.data()?['attending_uid'] as String?) ?? '').isNotEmpty) {
        throw StateError('Ce dossier vient d\'être pris en charge par un autre médecin.');
      }
      tx.update(_episode(episodeId), {
        'attending_uid': uid,
        'attending_name': name,
        'attending_since': FieldValue.serverTimestamp(),
        'handover_from_name': FieldValue.delete(),
        'updated_at': FieldValue.serverTimestamp(),
      });
    });
    await _audit(
      episode: episode,
      episodeId: episodeId,
      actorUid: uid,
      actorName: name,
      action: 'prise_en_charge',
      details: '$name devient médecin titulaire du dossier.',
    );
  }

  /// Le titulaire désigne un collègue en garde. Renvoie le code à lui communiquer.
  static Future<String> startHandover({
    required String episodeId,
    required Map<String, dynamic> episode,
    required String fromUid,
    required String fromName,
    required String toUid,
    required String toName,
  }) async {
    final code = _generateCode();
    final codeRef = _db.collection('episode_handover_codes').doc();
    final expiresAt = DateTime.now().add(codeValidity);

    final batch = _db.batch();
    batch.set(codeRef, {
      'episode_id': episodeId,
      'clinic_id': episode['clinic_id'],
      'from_uid': fromUid,
      'to_uid': toUid,
      'code': code,
      'created_at': FieldValue.serverTimestamp(),
    });
    batch.update(_episode(episodeId), {
      'pending_handover': {
        'id': codeRef.id,
        'from_uid': fromUid,
        'from_name': fromName,
        'to_uid': toUid,
        'to_name': toName,
        'expires_at': Timestamp.fromDate(expiresAt),
      },
      'updated_at': FieldValue.serverTimestamp(),
    });
    await batch.commit();

    await NotificationService.sendNotification(
      recipientUid: toUid,
      title: '🔁 Relais de dossier',
      message: '$fromName vous transmet le dossier de ${episode['patient_name'] ?? 'un patient'} '
          '(${episode['current_service_name'] ?? ''}). Demandez-lui le code de relais, valable jusqu\'à '
          '${DateFormat('HH:mm').format(expiresAt)}.',
      type: 'dossier_relais_demande',
      referenceId: episodeId,
    );
    return code;
  }

  static Future<void> cancelHandover(String episodeId) async {
    await _episode(episodeId).update({
      'pending_handover': FieldValue.delete(),
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  /// Le collègue désigné saisit le code : il devient titulaire et le responsable est notifié.
  static Future<void> acceptHandover({
    required String episodeId,
    required Map<String, dynamic> episode,
    required String code,
    required String uid,
    required String name,
  }) async {
    final pending = (episode['pending_handover'] as Map?)?.cast<String, dynamic>();
    if (pending == null || pending['to_uid'] != uid) {
      throw StateError('Aucun relais ne vous est destiné pour ce dossier.');
    }
    final expiresAt = (pending['expires_at'] as Timestamp?)?.toDate();
    if (expiresAt == null || DateTime.now().isAfter(expiresAt)) {
      throw StateError('Ce code de relais a expiré. Demandez un nouveau relais au médecin titulaire.');
    }

    final handoverId = pending['id'] as String;
    final now = DateTime.now();
    final clinicId = (episode['clinic_id'] ?? '').toString();
    final patientName = (episode['patient_name'] ?? 'Patient').toString();
    final serviceName = (episode['current_service_name'] ?? '').toString();
    final fromName = (pending['from_name'] ?? '').toString();
    final details = '$name a pris le relais et a accédé au dossier de $patientName le ${formatWhen(now)} '
        '(transmis par $fromName${serviceName.isNotEmpty ? ', service $serviceName' : ''}).';

    final batch = _db.batch();
    batch.update(_episode(episodeId), {
      'attending_uid': uid,
      'attending_name': name,
      'attending_since': FieldValue.serverTimestamp(),
      'pending_handover': FieldValue.delete(),
      'handover_proof': code.trim().toUpperCase(),
      'handover_from_name': fromName,
      'updated_at': FieldValue.serverTimestamp(),
    });
    batch.set(_db.collection('patient_audit_logs').doc(handoverId), {
      'clinic_id': clinicId,
      'clinic_name': episode['clinic_name'] ?? '',
      'patient_uid': episode['patient_uid'] ?? '',
      'actor_uid': uid,
      'actor_name': name,
      'service_name': serviceName,
      'action': 'relais_dossier',
      'details': details,
      'episode_id': episodeId,
      'from_uid': pending['from_uid'],
      'from_name': fromName,
      'created_at': FieldValue.serverTimestamp(),
    });
    batch.set(_db.collection('notifications').doc(handoverId), {
      'sender_uid': currentUserUid, // contrôlé par les règles
      'recipient_uid': clinicId,
      'user_uid': clinicId,
      'title': '🔐 Accès à un dossier patient',
      'message': details,
      'type': 'dossier_relais',
      'reference_id': episodeId,
      'additional_data': {
        'episode_id': episodeId,
        'patient_name': patientName,
        'from_uid': pending['from_uid'],
        'from_name': fromName,
        'to_uid': uid,
        'to_name': name,
        'accessed_at': Timestamp.fromDate(now),
      },
      'is_read': false,
      'created_at': Timestamp.fromDate(now),
    });

    try {
      await batch.commit();
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw StateError('Code de relais incorrect, expiré, ou vous n\'êtes pas en garde dans ce service.');
      }
      rethrow;
    }

    await NotificationService.sendNotification(
      recipientUid: (pending['from_uid'] ?? '').toString(),
      title: '✅ Relais effectué',
      message: 'Le dossier de $patientName est attribué à $name depuis le ${formatWhen(now)}.',
      type: 'dossier_relais_effectue',
      referenceId: episodeId,
    );
  }

  /// Réattribution par le chef de service ou le responsable (titulaire absent sans relais).
  static Future<void> forceReassign({
    required String episodeId,
    required Map<String, dynamic> episode,
    required String toUid,
    required String toName,
    required String reason,
    required String actorUid,
    required String actorName,
  }) async {
    final clinicId = (episode['clinic_id'] ?? '').toString();
    final patientName = (episode['patient_name'] ?? 'Patient').toString();
    final previous = (episode['attending_name'] ?? '').toString();
    final logId = _db.collection('patient_audit_logs').doc().id;
    final now = DateTime.now();
    final details = '$actorName a réattribué le dossier de $patientName à $toName le ${formatWhen(now)}'
        '${previous.isNotEmpty ? ' (titulaire précédent : $previous)' : ''}. Motif : ${reason.trim()}';

    final batch = _db.batch();
    batch.update(_episode(episodeId), {
      'attending_uid': toUid,
      'attending_name': toName,
      'attending_since': FieldValue.serverTimestamp(),
      'pending_handover': FieldValue.delete(),
      'reassign_log_id': logId,
      'handover_from_name': previous.isNotEmpty ? previous : FieldValue.delete(),
      'updated_at': FieldValue.serverTimestamp(),
    });
    batch.set(_db.collection('patient_audit_logs').doc(logId), {
      'clinic_id': clinicId,
      'clinic_name': episode['clinic_name'] ?? '',
      'patient_uid': episode['patient_uid'] ?? '',
      'actor_uid': actorUid,
      'actor_name': actorName,
      'service_name': episode['current_service_name'] ?? '',
      'action': 'reattribution_dossier',
      'details': details,
      'episode_id': episodeId,
      'created_at': FieldValue.serverTimestamp(),
    });
    if (actorUid != clinicId) {
      batch.set(_db.collection('notifications').doc(logId), {
      'sender_uid': currentUserUid, // contrôlé par les règles
        'recipient_uid': clinicId,
        'user_uid': clinicId,
        'title': '⚠️ Dossier réattribué',
        'message': details,
        'type': 'dossier_reattribution',
        'reference_id': episodeId,
        'is_read': false,
        'created_at': Timestamp.fromDate(now),
      });
    }
    await batch.commit();

    await NotificationService.sendNotification(
      recipientUid: toUid,
      title: '📁 Dossier attribué',
      message: '$actorName vous a attribué le dossier de $patientName. Motif : ${reason.trim()}',
      type: 'dossier_attribue',
      referenceId: episodeId,
    );
  }

  static Future<void> _audit({
    required Map<String, dynamic> episode,
    required String episodeId,
    required String actorUid,
    required String actorName,
    required String action,
    required String details,
  }) async {
    await _db.collection('patient_audit_logs').add({
      'clinic_id': episode['clinic_id'] ?? '',
      'clinic_name': episode['clinic_name'] ?? '',
      'patient_uid': episode['patient_uid'] ?? '',
      'actor_uid': actorUid,
      'actor_name': actorName,
      'service_name': episode['current_service_name'] ?? '',
      'action': action,
      'details': details,
      'episode_id': episodeId,
      'created_at': FieldValue.serverTimestamp(),
    });
  }
}
