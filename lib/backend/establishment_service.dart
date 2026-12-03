import 'dart:math';
import '/auth/firebase_auth/auth_util.dart';
import '/backend/care_link_service.dart';
import '/backend/medical_profile_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import '/backend/dossier_relay_service.dart';
import '/backend/notification_service.dart';

/// Service centralisant la gestion des Établissements de santé (Cliniques, Hôpitaux, Laboratoires),
/// de leurs services métiers, de leurs membres (personnel) et des rôles associés.
class EstablishmentService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Inscrit directement un membre du personnel dans un service avec un mot de passe par défaut,
  /// envoie un e-mail de réinitialisation/connexion et force le changement de mot de passe à la 1ʳᵉ connexion.
  static Future<String> registerStaffMember({
    required String clinicId,
    required String clinicName,
    required String serviceId,
    required String serviceName,
    required String fullName,
    required String email,
    required String role,
    String defaultPassword = r'AlloDoc@2026',
  }) async {
    FirebaseApp? secondaryApp;
    try {
      secondaryApp = Firebase.apps.any((a) => a.name == 'staff_creator')
          ? Firebase.app('staff_creator')
          : await Firebase.initializeApp(name: 'staff_creator', options: Firebase.app().options);
      final secAuth = FirebaseAuth.instanceFor(app: secondaryApp);
      final cred = await secAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: defaultPassword,
      );
      final newUid = cred.user!.uid;
      await cred.user!.updateDisplayName(fullName.trim());

      // Envoie l'e-mail de définition/réinitialisation du mot de passe
      try {
        await secAuth.sendPasswordResetEmail(email: email.trim());
      } catch (_) {}
      await secAuth.signOut();

      // 1. Fiche utilisateur avec restriction au service attribué + changement de mot de passe obligatoire
      await _firestore.collection('users').doc(newUid).set({
        'uid': newUid,
        'email': email.trim(),
        'display_name': fullName.trim(),
        'role': 'staff_etablissement',
        'staff_role': role,
        'clinic_id': clinicId,
        'clinic_name': clinicName,
        'service_id': serviceId,
        'service_name': serviceName,
        'must_change_password': true,
        'created_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // 2. Adhésion active dans le service
      await _firestore.collection('establishment_memberships').doc('${clinicId}_$newUid').set({
        'clinic_id': clinicId,
        'clinic_name': clinicName,
        'user_uid': newUid,
        'user_name': fullName.trim(),
        'service_id': serviceId,
        'service_name': serviceName,
        'role': role,
        'is_on_duty': false,
        'status': 'active',
        'joined_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // 3. Fiche staff de la clinique
      await _firestore.collection('clinics').doc(clinicId).collection('staff').add({
        'name': fullName.trim(),
        'email': email.trim(),
        'role': role,
        'service_id': serviceId,
        'service_name': serviceName,
        'user_uid': newUid,
        'status': 'active',
        'created_at': FieldValue.serverTimestamp(),
      });

      return defaultPassword;
    } finally {
      // Garde l'app secondaire prête ou nettoyée sans déconnecter l'admin
    }
  }

  /// Modèles par défaut selon le type d'établissement
  static List<Map<String, dynamic>> getDefaultServices(String establishmentType) {
    switch (establishmentType.toLowerCase()) {
      case 'hopital':
      case 'chu':
        return [
          {'name': 'Accueil & Admissions', 'type': 'administration', 'code': 'accueil', 'can_admit': true},
          {'name': 'Urgences', 'type': 'urgences', 'code': 'urgences', 'can_admit': true, 'is_24h': true},
          {'name': 'Médecine Générale', 'type': 'consultation', 'code': 'med_gen'},
          {'name': 'Pédiatrie', 'type': 'pediatrie', 'code': 'pediatrie', 'is_24h': true},
          {'name': 'Gynécologie & Maternité', 'type': 'maternite', 'code': 'maternite', 'is_24h': true},
          {'name': 'Chirurgie', 'type': 'chirurgie', 'code': 'chirurgie'},
          {'name': 'Réanimation', 'type': 'reanimation', 'code': 'reanimation', 'is_24h': true},
          {'name': 'Laboratoire d\'analyses', 'type': 'laboratoire', 'code': 'labo'},
          {'name': 'Imagerie médicale (Radio/Écho)', 'type': 'imagerie', 'code': 'imagerie'},
          {'name': 'Pharmacie interne', 'type': 'pharmacie', 'code': 'pharmacie'},
          {'name': 'Caisse & Facturation', 'type': 'caisse', 'code': 'caisse'},
        ];
      case 'laboratoire':
        return [
          {'name': 'Accueil & Secrétariat', 'type': 'administration', 'code': 'labo_accueil'},
          {'name': 'Prélèvement sur place & domicile', 'type': 'prelevement', 'code': 'prelevement'},
          {'name': 'Hématologie & Biochimie', 'type': 'paillasse', 'code': 'analyse_bio'},
          {'name': 'Parasitologie & Bactériologie', 'type': 'paillasse', 'code': 'analyse_micro'},
          {'name': 'Sérologie & Immunologie', 'type': 'paillasse', 'code': 'analyse_sero'},
          {'name': 'Validation Biologique', 'type': 'validation', 'code': 'validation_bio'},
          {'name': 'Caisse & Encaissement', 'type': 'caisse', 'code': 'caisse'},
        ];
      case 'clinique':
      default:
        return [
          {'name': 'Accueil', 'type': 'administration', 'code': 'accueil', 'can_admit': true},
          {'name': 'Caisse', 'type': 'administration', 'code': 'caisse', 'can_admit': false},
          {'name': 'Urgences', 'type': 'urgences', 'code': 'urgences', 'can_admit': true, 'is_24h': true},
          {'name': 'Consultations Générales & Spécialisées', 'type': 'consultation', 'code': 'consultations'},
          {'name': 'Chirurgie & Bloc', 'type': 'chirurgie', 'code': 'chirurgie'},
          {'name': 'Maternité', 'type': 'maternite', 'code': 'maternite', 'is_24h': true},
          {'name': 'Hospitalisation', 'type': 'hospitalisation', 'code': 'hospitalisation'},
          {'name': 'Laboratoire', 'type': 'laboratoire', 'code': 'labo'},
          {'name': 'Pharmacie interne', 'type': 'pharmacie', 'code': 'pharmacie'},
        ];
    }
  }

  /// Les services sont saisis par le responsable : cette liste suggérée n'est appliquée
  /// que lorsqu'il le demande explicitement.
  static Future<void> applySuggestedServices(String clinicId, {String establishmentType = 'clinique'}) async {
    if (clinicId.isEmpty) return;
    final servCol = _firestore.collection('clinics').doc(clinicId).collection('services');
    final existing = await servCol.get();
    final existingCodes = existing.docs
        .map((d) => ((d.data()['code'] ?? d.data()['type'] ?? '') as String).toLowerCase())
        .toSet();
    final existingNames = existing.docs
        .map((d) => ((d.data()['name'] ?? '') as String).toLowerCase())
        .toSet();

    final batch = _firestore.batch();
    for (final s in getDefaultServices(establishmentType)) {
      final code = (s['code'] as String? ?? '').toLowerCase();
      final name = (s['name'] as String? ?? '').toLowerCase();
      if (!existingCodes.contains(code) && !existingNames.contains(name)) {
        batch.set(servCol.doc(), {
          ...s,
          'clinic_id': clinicId,
          'created_by': clinicId,
          'created_at': FieldValue.serverTimestamp(),
          'is_active': true,
        });
      }
    }
    await batch.commit();
  }

  /// Le compte établissement dispose d'une adhésion de pilotage (sans service).
  static Future<void> ensureOwnerMembership(String clinicId) async {
    if (clinicId.isEmpty) return;
    try {
      final memRef = _firestore.collection('establishment_memberships').doc('${clinicId}_$clinicId');
      if ((await memRef.get()).exists) return;
      await memRef.set({
        'clinic_id': clinicId,
        'clinic_name': 'Établissement',
        'user_uid': clinicId,
        'role': 'chef_service',
        'status': 'active',
        'is_on_duty': true,
        'updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  static Future<void> addService({
    required String clinicId,
    required String name,
    required String type,
    bool is24h = false,
  }) async {
    await _firestore.collection('clinics').doc(clinicId).collection('services').add({
      'name': name.trim(),
      'type': type,
      'code': type,
      'is_24h': is24h,
      'can_admit': type == 'administration' || type == 'urgences',
      'clinic_id': clinicId,
      'created_by': clinicId,
      'is_active': true,
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  /// Renomme un service et met à jour le nom recopié chez ses membres et ses patients.
  static Future<void> renameService({
    required String clinicId,
    required String serviceId,
    required String newName,
  }) async {
    final name = newName.trim();
    final batch = _firestore.batch();
    batch.update(_firestore.collection('clinics').doc(clinicId).collection('services').doc(serviceId), {
      'name': name,
      'updated_at': FieldValue.serverTimestamp(),
    });
    final members = await _firestore
        .collection('establishment_memberships')
        .where('clinic_id', isEqualTo: clinicId)
        .where('service_id', isEqualTo: serviceId)
        .get();
    for (final m in members.docs) {
      batch.update(m.reference, {'service_name': name});
    }
    final staffUsers = await _firestore
        .collection('users')
        .where('clinic_id', isEqualTo: clinicId)
        .where('service_id', isEqualTo: serviceId)
        .get();
    for (final u in staffUsers.docs) {
      batch.update(u.reference, {'service_name': name});
    }
    final staff = await _firestore
        .collection('clinics')
        .doc(clinicId)
        .collection('staff')
        .where('service_id', isEqualTo: serviceId)
        .get();
    for (final s in staff.docs) {
      batch.update(s.reference, {'service_name': name});
    }
    final episodes = await _firestore
        .collection('care_episodes')
        .where('clinic_id', isEqualTo: clinicId)
        .where('current_service_id', isEqualTo: serviceId)
        .get();
    for (final e in episodes.docs) {
      batch.update(e.reference, {'current_service_name': name, 'service_name': name});
    }
    await batch.commit();
  }

  /// Supprime un service vide. Refuse s'il a encore du personnel, des invitations ou des patients.
  static Future<void> deleteService({required String clinicId, required String serviceId}) async {
    final members = await _firestore
        .collection('establishment_memberships')
        .where('clinic_id', isEqualTo: clinicId)
        .where('service_id', isEqualTo: serviceId)
        .where('status', isEqualTo: 'active')
        .get();
    if (members.docs.any((m) => m.data()['user_uid'] != clinicId)) {
      throw StateError('Ce service a encore ${members.docs.length} membre(s) actif(s). '
          'Réaffectez ou retirez le personnel avant de le supprimer.');
    }
    final invitations = await _firestore
        .collection('establishment_invitations')
        .where('clinic_id', isEqualTo: clinicId)
        .where('service_id', isEqualTo: serviceId)
        .where('status', isEqualTo: 'pending')
        .get();
    if (invitations.docs.isNotEmpty) {
      throw StateError('Des invitations sont en attente pour ce service. Annulez-les avant de le supprimer.');
    }
    final episodes = await _firestore
        .collection('care_episodes')
        .where('clinic_id', isEqualTo: clinicId)
        .where('current_service_id', isEqualTo: serviceId)
        .get();
    final open = episodes.docs.where((e) => ['active', 'pending_consent'].contains(e.data()['status'])).length;
    if (open > 0) {
      throw StateError('$open patient(s) sont encore pris en charge dans ce service. '
          'Transférez-les ou faites leur sortie avant de le supprimer.');
    }
    await _firestore.collection('clinics').doc(clinicId).collection('services').doc(serviceId).delete();
  }

  /// Inviter un membre dans un service avec un rôle précis
  static Future<void> inviteMember({
    required String clinicId,
    required String clinicName,
    required String memberName,
    required String phone,
    required String serviceId,
    required String serviceName,
    required String role, // 'medecin', 'chef_service', 'interne', 'infirmier', 'aide_soignant', 'biologiste', 'technicien', 'accueil', 'caisse'
    String? email,
    String? userUid,
  }) async {
    final cleanPhone = phone.trim();

    // 1. Recherche si un utilisateur avec ce téléphone existe déjà dans 'users' (si userUid non fourni)
    String? foundUserUid = (userUid != null && userUid.trim().isNotEmpty) ? userUid.trim() : null;
    if (foundUserUid == null && cleanPhone.isNotEmpty) {
      var userSnap = await _firestore
          .collection('users')
          .where('phone_number', isEqualTo: cleanPhone)
          .limit(1)
          .get();
      if (userSnap.docs.isEmpty) {
        userSnap = await _firestore
            .collection('users')
            .where('phone', isEqualTo: cleanPhone)
            .limit(1)
            .get();
      }
      if (userSnap.docs.isNotEmpty) {
        foundUserUid = userSnap.docs.first.id;
      }
    }

    // 2. Enregistre dans clinics/{clinicId}/staff
    final staffRef = await _firestore.collection('clinics').doc(clinicId).collection('staff').add({
      'name': memberName.trim(),
      'phone': cleanPhone,
      'email': email?.trim() ?? '',
      'user_uid': foundUserUid ?? '',
      'clinic_uid': clinicId,
      'clinic_name': clinicName,
      'service_id': serviceId,
      'service_name': serviceName,
      'role': role,
      'is_active': true,
      'status': 'invited', // 'invited', 'active', 'suspended', 'left'
      'created_at': FieldValue.serverTimestamp(),
    });

    // 3. Crée l'invitation dans la collection globale 'establishment_invitations'
    await _firestore.collection('establishment_invitations').add({
      'staff_doc_id': staffRef.id,
      'clinic_id': clinicId,
      'clinic_name': clinicName,
      'member_name': memberName.trim(),
      'phone': cleanPhone,
      'service_id': serviceId,
      'service_name': serviceName,
      'role': role,
      'user_uid': foundUserUid ?? '',
      // Invitation ouverte : seul le compte à ce numéro peut la voir et l'accepter.
      'phone_key': phoneKey(cleanPhone),
      'status': 'pending', // 'pending', 'accepted', 'rejected'
      'created_at': FieldValue.serverTimestamp(),
    });

    // 4. Si l'utilisateur est déjà inscrit, lui envoyer une notification dans l'application
    if (foundUserUid != null && foundUserUid.isNotEmpty) {
      await _firestore.collection('notifications').add({
      'sender_uid': currentUserUid, // contrôlé par les règles
        'user_uid': foundUserUid,
        'recipient_uid': foundUserUid,
        'title': 'Invitation établissement : $clinicName',
        'message': '$clinicName vous invite à rejoindre le service "$serviceName" en tant que ${getRoleLabel(role)}.',
        'type': 'establishment_invitation',
        'clinic_id': clinicId,
        'staff_id': staffRef.id,
        'created_at': FieldValue.serverTimestamp(),
      });
    }
  }

  /// Clé de comparaison d'un numéro : ses 8 derniers chiffres (indicatif et espaces ignorés).
  static String phoneKey(String phone) {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    return digits.length <= 8 ? digits : digits.substring(digits.length - 8);
  }

  /// Accepter une invitation par le soignant
  static Future<void> acceptInvitation(String invitationId, String userUid) async {
    final invDoc = await _firestore.collection('establishment_invitations').doc(invitationId).get();
    if (!invDoc.exists) return;
    final data = invDoc.data()!;
    final clinicId = data['clinic_id'] as String;
    final staffDocId = data['staff_doc_id'] as String?;
    final serviceId = data['service_id'] as String?;
    final serviceName = data['service_name'] as String?;
    final role = data['role'] as String? ?? 'medecin';
    final clinicName = data['clinic_name'] as String? ?? 'Établissement';

    // Invitation, fiche du personnel et adhésion : en une seule opération.
    final batch = _firestore.batch();
    // 1. Met à jour l'invitation
    batch.update(_firestore.collection('establishment_invitations').doc(invitationId), {
      'status': 'accepted',
      'user_uid': userUid,
      'accepted_at': FieldValue.serverTimestamp(),
    });

    // 2. Met à jour la fiche staff dans l'établissement
    if (staffDocId != null && staffDocId.isNotEmpty) {
      batch.update(_firestore.collection('clinics').doc(clinicId).collection('staff').doc(staffDocId), {
        'status': 'active',
        'user_uid': userUid,
        'invitation_id': invitationId,
        'joined_at': FieldValue.serverTimestamp(),
      });
    }

    // 3. Crée l'adhésion soignant dans 'establishment_memberships'
    batch.set(_firestore.collection('establishment_memberships').doc('${clinicId}_$userUid'), {
      'clinic_id': clinicId,
      'clinic_name': clinicName,
      'user_uid': userUid,
      'user_name': (data['member_name'] as String?) ?? '',
      'invitation_id': invitationId,
      'service_id': serviceId ?? '',
      'service_name': serviceName ?? '',
      'role': role,
      'is_on_duty': false, // deviendra true lors de la prise de poste
      'status': 'active',
      'joined_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await batch.commit();
  }

  /// Un médecin titulaire de dossiers ne quitte pas sa garde sans avoir passé le relais.
  static Future<void> ensureNoHeldDossiers({required String clinicId, required String userUid}) async {
    final mem = await _firestore.collection('establishment_memberships').doc('${clinicId}_$userUid').get();
    final held = await DossierRelayService.heldEpisodeCount(
      clinicId: clinicId,
      serviceId: (mem.data()?['service_id'] as String?) ?? '',
      uid: userUid,
    );
    if (held > 0) {
      throw StateError(
        'Vous êtes titulaire de $held dossier(s). Passez le relais à un collègue en garde '
        'avant de quitter votre garde (bouton « Attribuer à un collègue » sur chaque patient).',
      );
    }
  }

  /// Prise de poste / Début de garde d'un membre
  static Future<void> setDutyStatus({
    required String clinicId,
    required String userUid,
    required bool isOnDuty,
  }) async {
    if (!isOnDuty) await ensureNoHeldDossiers(clinicId: clinicId, userUid: userUid);
    await _firestore.collection('establishment_memberships').doc('${clinicId}_$userUid').update({
      'is_on_duty': isOnDuty,
      'last_duty_toggle': FieldValue.serverTimestamp(),
    });
  }

  /// Retirer ou suspendre l'accès d'un membre à l'établissement (sans toucher son compte personnel)
  static Future<void> revokeMemberAccess({
    required String clinicId,
    required String staffId,
    String? userUid,
    bool deleteCompletely = false,
  }) async {
    if (deleteCompletely) {
      await _firestore.collection('clinics').doc(clinicId).collection('staff').doc(staffId).delete();
      if (userUid != null && userUid.isNotEmpty) {
        await _firestore.collection('establishment_memberships').doc('${clinicId}_$userUid').delete();
      }
    } else {
      await _firestore.collection('clinics').doc(clinicId).collection('staff').doc(staffId).update({
        'is_active': false,
        'status': 'suspended',
      });
      if (userUid != null && userUid.isNotEmpty) {
        await _firestore.collection('establishment_memberships').doc('${clinicId}_$userUid').set({
          'status': 'suspended',
          'is_on_duty': false,
        }, SetOptions(merge: true));
      }
    }
  }

  /// Réactiver l'accès d'un membre suspendu
  static Future<void> restoreMemberAccess({
    required String clinicId,
    required String staffId,
    String? userUid,
  }) async {
    await _firestore.collection('clinics').doc(clinicId).collection('staff').doc(staffId).update({
      'is_active': true,
      'status': 'active',
    });
    if (userUid != null && userUid.isNotEmpty) {
      await _firestore.collection('establishment_memberships').doc('${clinicId}_$userUid').set({
        'status': 'active',
      }, SetOptions(merge: true));
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // ÉTAPE 2 : DOSSIERS PAR SERVICE, INVITATIONS INTER-SERVICES, RELÈVE & JOURNAL
  // ═══════════════════════════════════════════════════════════════════════════

  /// Journal d'audit lisible par le patient (traçabilité complète)
  static Future<void> logAuditEvent({
    required String clinicId,
    required String clinicName,
    required String patientUid,
    required String actorUid,
    required String actorName,
    required String serviceName,
    required String action, // 'admission', 'ouverture_code', 'ouverture_urgence', 'invitation_service', 'transfert', 'releve', 'sortie'
    required String details,
    String? episodeId,
  }) async {
    await _firestore.collection('patient_audit_logs').add({
      'clinic_id': clinicId,
      'clinic_name': clinicName,
      'patient_uid': patientUid,
      'actor_uid': actorUid,
      'actor_name': actorName,
      'service_name': serviceName,
      'action': action,
      'details': details,
      'episode_id': episodeId ?? '',
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  /// Signalement par le patient d'un accès qu'il ne comprend pas dans le journal.
  /// Le journal lui-même reste immuable : le signalement est enregistré dans `audit_reports`.
  static Future<void> reportAuditAccess({
    required String auditLogId,
    required String patientUid,
    required String clinicId,
    required String clinicName,
    required String serviceName,
    required String actorName,
    required String reason,
  }) async {
    await _firestore.collection('audit_reports').add({
      'audit_log_id': auditLogId,
      'patient_uid': patientUid,
      'clinic_id': clinicId,
      'clinic_name': clinicName,
      'service_name': serviceName,
      'actor_name': actorName,
      'reason': reason,
      'status': 'pending', // 'pending' | 'answered'
      'chief_response': '',
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  /// Réponse du Chef de service au signalement d'un accès par le patient.
  static Future<void> respondAuditReport({
    required String reportId,
    required String patientUid,
    required String clinicName,
    required String chiefUid,
    required String chiefName,
    required String responseNote,
  }) async {
    await _firestore.collection('audit_reports').doc(reportId).update({
      'status': 'answered',
      'chief_uid': chiefUid,
      'chief_name': chiefName,
      'chief_response': responseNote,
      'answered_at': FieldValue.serverTimestamp(),
    });

    if (patientUid.isNotEmpty) {
      await NotificationService.sendNotification(
        recipientUid: patientUid,
        title: 'Réponse à votre signalement ($clinicName)',
        message: '$chiefName : $responseNote',
        type: 'audit_report_response',
      );
    }
  }

  // ─── Item 4 : Urgences — Carte santé d'urgence (sans code) ─────────────────

  /// Lit les données de la carte santé d'urgence (groupe sanguin, allergies,
  /// traitements en cours) SANS demander le code patient.
  /// Utilisé uniquement lors d'une admission en mode urgence (isUrgency: true).
  static Future<Map<String, dynamic>> getEmergencyCard(String patientUid) async {
    if (patientUid.isEmpty) return {};
    try {
      // Accès réservé aux établissements où le patient est admis ; chaque lecture est journalisée.
      final clinicId = await CareLinkService.myClinicId();
      if (!await CareLinkService.ensureForClinic(patientUid, clinicId: clinicId)) return {};
      try {
        await _firestore.collection('patient_audit_logs').add({
          'clinic_id': clinicId,
          'patient_uid': patientUid,
          'actor_uid': currentUserUid,
          'actor_name': currentUserDisplayName,
          'action': 'carte_urgence_consultee',
          'details': 'Carte santé d\x27urgence consultée lors d\x27une admission en urgence.',
          'created_at': FieldValue.serverTimestamp(),
        });
      } catch (_) {}
      final d = await MedicalProfileService.getMerged(patientUid);
      if (d.isEmpty) return {};
      String toStr(dynamic v) {
        if (v == null) return '';
        if (v is List) return v.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).join(', ');
        return v.toString().trim();
      }
      return {
        'blood_group': toStr(d['blood_group'] ?? d['groupe_sanguin']),
        'allergies': toStr(d['allergies']),
        'current_treatments': toStr(d['current_treatments'] ?? d['traitements_en_cours']),
        'emergency_contact': toStr(d['emergency_contact']),
        'emergency_contact_phone': toStr(d['emergency_contact_phone']),
      };
    } catch (_) {
      return {};
    }
  }

  // ─── Item 6 : Alertes vitales — Remontée automatique ────────────────────────

  /// Crée une alerte dans la collection `alert_escalation`.
  /// Appelé automatiquement lors de la saisie d'une valeur critique (labo ou constantes).
  static Future<void> createVitalAlert({
    required String clinicId,
    required String serviceId,
    required String serviceName,
    required String patientUid,
    required String patientName,
    required String alertType, // 'lab_critical' | 'vitals_critical'
    required String description,
    required String actorUid,
    required String actorName,
    String? chiefUid,
  }) async {
    await _firestore.collection('alert_escalations').add({
      'clinic_id': clinicId,
      'service_id': serviceId,
      'service_name': serviceName,
      'patient_uid': patientUid,
      'patient_name': patientName,
      'alert_type': alertType,
      'description': description,
      'actor_uid': actorUid,
      'actor_name': actorName,
      'chief_uid': chiefUid ?? '',
      'created_at': FieldValue.serverTimestamp(),
      'read_at': null,
      'escalated_to_chief': false,
      'escalated_to_chief_at': null,
      'escalated_to_astreinte': false,
      'escalated_to_astreinte_at': null,
    });
  }

  /// Vérifie les alertes non lues et escalade :
  /// - > 10 min sans lecture → notifie le chef de service
  /// - > 20 min sans lecture → notifie le membre d'astreinte
  static Future<void> checkAndEscalateAlerts({
    required String clinicId,
    required String serviceId,
    String? chiefUid,
    String? astreinteUid,
  }) async {
    try {
      final now = DateTime.now();
      final snap = await _firestore
          .collection('alert_escalations')
          .where('clinic_id', isEqualTo: clinicId)
          .where('service_id', isEqualTo: serviceId)
          .where('read_at', isNull: true)
          .get();

      for (final doc in snap.docs) {
        final d = doc.data();
        final created = (d['created_at'] as Timestamp?)?.toDate();
        if (created == null) continue;
        final age = now.difference(created);
        final alreadyChief = d['escalated_to_chief'] == true;
        final alreadyAstreinte = d['escalated_to_astreinte'] == true;
        final patientName = (d['patient_name'] as String?) ?? 'Patient';
        final alertDesc = (d['description'] as String?) ?? '';
        final alertType = (d['alert_type'] as String?) ?? '';

        // Escalade chef (10 min)
        if (!alreadyChief && age.inMinutes >= 10) {
          final chief = chiefUid ?? (d['chief_uid'] as String?);
          if (chief != null && chief.isNotEmpty) {
            await NotificationService.sendNotification(
              recipientUid: chief,
              title: '⚠ Alerte non lue — $patientName',
              message: 'Une alerte ($alertType) pour $patientName n\'a pas été prise en charge depuis ${age.inMinutes} min : $alertDesc',
              type: 'alert_escalation_chief',
            );
          }
          await doc.reference.update({
            'escalated_to_chief': true,
            'escalated_to_chief_at': FieldValue.serverTimestamp(),
          });
        }

        // Escalade astreinte (20 min)
        if (!alreadyAstreinte && age.inMinutes >= 20) {
          if (astreinteUid != null && astreinteUid.isNotEmpty) {
            await NotificationService.sendNotification(
              recipientUid: astreinteUid,
              title: '🚨 ALERTE CRITIQUE — $patientName (Astreinte)',
              message: 'Alerte ($alertType) toujours non traitée depuis ${age.inMinutes} min : $alertDesc. Intervention immédiate requise.',
              type: 'alert_escalation_astreinte',
            );
          }
          await doc.reference.update({
            'escalated_to_astreinte': true,
            'escalated_to_astreinte_at': FieldValue.serverTimestamp(),
          });
        }
      }
    } catch (_) {}
  }

  /// Marquer une alerte comme lue / prise en charge
  static Future<void> acknowledgeAlert(String alertId, String actorUid) async {
    await _firestore.collection('alert_escalations').doc(alertId).update({
      'read_at': FieldValue.serverTimestamp(),
      'acknowledged_by': actorUid,
    });
  }

  // ─── Item 5 : Cosignature des actes des internes ─────────────────────────────

  /// Enregistre un acte d'interne en attente de cosignature du titulaire.
  static Future<String> submitInternAct({
    required String clinicId,
    required String serviceId,
    required String serviceName,
    required String episodeId,
    required String patientUid,
    required String patientName,
    required String internUid,
    required String internName,
    required String responsibleDoctorUid,
    required String actType, // 'prescription' | 'consultation_note' | 'procedure'
    required String content,
  }) async {
    final ref = await _firestore.collection('intern_acts').add({
      'clinic_id': clinicId,
      'service_id': serviceId,
      'service_name': serviceName,
      'episode_id': episodeId,
      'patient_uid': patientUid,
      'patient_name': patientName,
      'intern_uid': internUid,
      'intern_name': internName,
      'responsible_doctor_uid': responsibleDoctorUid,
      'act_type': actType,
      'content': content.trim(),
      'needs_cosignature': true,
      'cosignature_status': 'pending', // 'pending' | 'signed' | 'rejected'
      'created_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    });

    // Notifier le titulaire
    if (responsibleDoctorUid.isNotEmpty) {
      await NotificationService.sendNotification(
        recipientUid: responsibleDoctorUid,
        title: '✍ Cosignature requise — $patientName',
        message: '$internName a rédigé un acte ($actType) pour $patientName en attente de votre cosignature.',
        type: 'cosignature_required',
      );
    }

    return ref.id;
  }

  /// Cosigner ou rejeter l'acte d'un interne.
  static Future<void> cosignInternAct({
    required String actId,
    required String chiefUid,
    required String chiefName,
    required bool accept,
    String? rejectReason,
  }) async {
    final ref = _firestore.collection('intern_acts').doc(actId);
    final snap = await ref.get();
    if (!snap.exists) return;
    final d = snap.data()!;

    await ref.update({
      'cosignature_status': accept ? 'signed' : 'rejected',
      'cosigned_by_uid': chiefUid,
      'cosigned_by_name': chiefName,
      'cosigned_at': FieldValue.serverTimestamp(),
      if (!accept && rejectReason != null) 'reject_reason': rejectReason.trim(),
      'updated_at': FieldValue.serverTimestamp(),
    });

    final internUid = (d['intern_uid'] as String?) ?? '';
    if (internUid.isNotEmpty) {
      await NotificationService.sendNotification(
        recipientUid: internUid,
        title: accept ? '✅ Acte cosigné par $chiefName' : '❌ Acte refusé par $chiefName',
        message: accept
            ? 'Votre acte pour ${(d['patient_name'] as String?) ?? 'Patient'} a été cosigné.'
            : 'Votre acte pour ${(d['patient_name'] as String?) ?? 'Patient'} a été refusé${rejectReason != null ? ' : $rejectReason' : ''}.',
        type: 'cosignature_response',
      );
    }
  }

  // ─── Item 8 : Appareils partagés — Code PIN ──────────────────────────────────

  /// Définir ou mettre à jour le PIN à 4 chiffres d'un membre sur un poste partagé.
  static Future<void> setSharedDevicePin({
    required String clinicId,
    required String userUid,
    required String pin, // 4 chiffres
  }) async {
    if (pin.length != 4 || int.tryParse(pin) == null) {
      throw ArgumentError('Le PIN doit être composé de 4 chiffres.');
    }
    // Stocké dans le document membership sous forme de hash simple (XOR + salt)
    // Note: Pour la production, utiliser bcrypt côté serveur. Ici on stocke en sha256-like via hash simple.
    final pinHash = _hashPin(pin, userUid);
    await _firestore
        .collection('establishment_memberships')
        .doc('${clinicId}_$userUid')
        .update({
      'shared_device_pin_hash': pinHash,
      'pin_set_at': FieldValue.serverTimestamp(),
    });
  }

  /// Vérifier le PIN d'un membre sur un appareil partagé.
  static Future<bool> verifySharedDevicePin({
    required String clinicId,
    required String userUid,
    required String pin,
  }) async {
    try {
      final snap = await _firestore
          .collection('establishment_memberships')
          .doc('${clinicId}_$userUid')
          .get();
      if (!snap.exists) return false;
      final stored = (snap.data()?['shared_device_pin_hash'] as String?) ?? '';
      if (stored.isEmpty) return false;
      return stored == _hashPin(pin, userUid);
    } catch (_) {
      return false;
    }
  }

  static String _hashPin(String pin, String salt) {
    // Hash simple déterministe (non cryptographique — suffisant pour usage local)
    int h = 5381;
    for (final c in '$pin:$salt'.codeUnits) {
      h = ((h << 5) + h) ^ c;
    }
    return h.toRadixString(16);
  }

  // ─── Item 9 : Labo — Validation biologique & valeur critique ─────────────────

  /// Enregistre la validation biologique d'un examen. Si valeur critique, crée
  /// une alerte dans `alert_escalations` avant d'autoriser la validation.
  static Future<void> submitBiologistValidation({
    required String labOrderId,
    required String clinicId,
    required String serviceId,
    required String serviceName,
    required String patientUid,
    required String patientName,
    required String examName,
    required String results,
    required String actorUid,
    required String actorName,
    required bool isCritical,
    String criticalNote = '',
    String? doctorUid,
    String? chiefUid,
    Map<String, dynamic>? previous, // résultat déjà validé : il s'agit d'une correction
    String correctionReason = '',
  }) async {
    final isCorrection = previous != null;
    // Alerte critique et validation dans une seule opération : jamais l'une sans l'autre.
    final batch = _firestore.batch();
    if (isCritical) {
      batch.set(_firestore.collection('alert_escalations').doc(), {
        'clinic_id': clinicId,
        'service_id': serviceId,
        'service_name': serviceName,
        'patient_uid': patientUid,
        'patient_name': patientName,
        'alert_type': 'lab_critical',
        'description': '$examName — Valeur critique : ${criticalNote.isNotEmpty ? criticalNote : results}',
        'actor_uid': actorUid,
        'actor_name': actorName,
        'chief_uid': chiefUid ?? '',
        'created_at': FieldValue.serverTimestamp(),
        'read_at': null,
        'escalated_to_chief': false,
        'escalated_to_chief_at': null,
        'escalated_to_astreinte': false,
        'escalated_to_astreinte_at': null,
      });
    }
    batch.update(_firestore.collection('lab_orders').doc(labOrderId), {
      'status': 'done',
      'lab_stage': 'done',
      'result_summary': results.trim(),
      'is_critical': isCritical,
      'critical_note': criticalNote.trim(),
      'validated_by': actorName,
      'validated_by_uid': actorUid,
      'validated_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
      if (isCorrection) ...{
        // L'ancien résultat reste consultable.
        'result_history': FieldValue.arrayUnion([
          {
            'result_summary': previous['result_summary'] ?? '',
            'is_critical': previous['is_critical'] == true,
            'critical_note': previous['critical_note'] ?? '',
            'validated_by': previous['validated_by'] ?? '',
            'validated_by_uid': previous['validated_by_uid'] ?? '',
            'replaced_at': Timestamp.now(),
            'replaced_by': actorName,
            'reason': correctionReason,
          }
        ]),
        'correction_reason': correctionReason,
        'corrected': true,
      },
    });
    await batch.commit();

    // 3. Notifier le médecin prescripteur
    if (doctorUid != null && doctorUid.isNotEmpty) {
      await NotificationService.sendNotification(
        recipientUid: doctorUid,
        title: isCorrection
            ? '✏️ RÉSULTAT CORRIGÉ : $examName — $patientName'
            : isCritical
            ? '🔴 RÉSULTAT CRITIQUE : $examName — $patientName'
            : '✅ Résultat validé : $examName — $patientName',
        message: isCorrection
            ? 'Le laboratoire a corrigé ce résultat (motif : $correctionReason). Nouveau résultat : $results'
            : isCritical
            ? 'Valeur critique détectée. ${criticalNote.isNotEmpty ? criticalNote : results}'
            : results.isNotEmpty ? results : 'Résultat disponible.',
        type: 'lab_result',
      );
    }

    // 4. Informer le patient que son résultat est disponible
    if (patientUid.isNotEmpty) {
      await NotificationService.sendNotification(
        recipientUid: patientUid,
        title: '🧪 Résultat disponible : $examName',
        message: 'Votre résultat a été validé par le laboratoire. Consultez-le dans votre carnet de santé.',
        type: 'lab_result',
      );
    }

    await logAuditEvent(
      clinicId: clinicId,
      clinicName: serviceName,
      patientUid: patientUid,
      actorUid: actorUid,
      actorName: actorName,
      serviceName: serviceName,
      action: 'validation_biologique',
      details: 'Validation biologique de $examName par $actorName'
          '${isCritical ? " — VALEUR CRITIQUE : ${criticalNote.isNotEmpty ? criticalNote : results}" : ""}',
    );
  }

  /// Ouvrir un épisode de prise en charge (admission dans un service précis)
  /// Ouvrir un épisode de soin pour un patient à l'accueil ou en urgence.
  /// - En mode 'code' (avec patientUid connu) : génère un code à 6 chiffres, met
  ///   l'épisode en 'pending_consent' et notifie le patient pour accord immédiat.
  /// - En mode 'urgence' : ouvre immédiatement l'accès ('active') avec trace d'audit
  ///   et notification d'information envoyée au patient.
  static Future<String> openCareEpisode({
    required String clinicId,
    required String clinicName,
    required String serviceId,
    required String serviceName,
    required String patientUid,
    required String patientName,
    required String actorUid,
    required String actorName,
    String patientPhone = '',
    String accessMode = 'code', // 'code' (accord patient) ou 'urgence'
    String motif = '',
    String alertNote = '',
    bool requirePatientConsent = true,
    String triageColor = '', // Item 4 : 'rouge' | 'orange' | 'jaune' | 'vert' (urgences seulement)
  }) async {
    final isUrgence = accessMode == 'urgence';
    // Patient inscrit : son accord est toujours demandé, sauf urgence (tracée et notifiée).
    final needsConsent = !isUrgence && patientUid.isNotEmpty;
    final accessCode = needsConsent
        ? (100000 + Random().nextInt(900000)).toString()
        : '';

    final docRef = _firestore.collection('care_episodes').doc();
    final batch = _firestore.batch();
    batch.set(docRef, {
      'clinic_id': clinicId,
      'clinic_name': clinicName,
      'current_service_id': serviceId,
      'current_service_name': serviceName,
      'service_name': serviceName,
      'consulting_service_ids': <String>[],
      'patient_uid': patientUid,
      'patient_name': patientName.trim(),
      'patient_phone': patientPhone.trim(),
      'access_mode': accessMode,
      'consent_status': isUrgence ? 'urgence' : (needsConsent ? 'pending' : 'granted'),
      'motif': motif.trim(),
      'bed': '',
      'vitals': <Map<String, dynamic>>[],
      'alerts': alertNote.trim().isNotEmpty ? [alertNote.trim()] : <String>[],
      'handover_notes': '',
      'status': needsConsent ? 'pending_consent' : 'active', // 'pending_consent' | 'active' | 'discharged' | 'rejected'
      'admitted_by_uid': actorUid,
      'admitted_by_name': actorName,
      // Item 4 : tri par couleur (urgences seulement)
      if (isUrgence && triageColor.isNotEmpty) 'triage_color': triageColor,
      'created_at': FieldValue.serverTimestamp(),
      'opened_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    });
    // Code d'accord : lisible par le patient seul, vérifié par les règles.
    if (needsConsent) {
      batch.set(_firestore.collection('care_consent_codes').doc(docRef.id), {
        'code': accessCode,
        'patient_uid': patientUid,
        'clinic_id': clinicId,
        'episode_id': docRef.id,
        'created_at': FieldValue.serverTimestamp(),
      });
    }
    // Urgence : journal d'accès et information du patient, dans la même opération.
    if (isUrgence && patientUid.isNotEmpty) {
      batch.set(_firestore.collection('patient_audit_logs').doc(docRef.id), {
        'clinic_id': clinicId,
        'clinic_name': clinicName,
        'patient_uid': patientUid,
        'actor_uid': actorUid,
        'actor_name': actorName,
        'service_name': serviceName,
        'action': 'ouverture_urgence',
        'details': 'Ouverture d\'urgence du dossier par $serviceName ($actorName). Motif : ${motif.isNotEmpty ? motif : "Urgence vitale"}',
        'episode_id': docRef.id,
        'created_at': FieldValue.serverTimestamp(),
      });
      batch.set(_firestore.collection('notifications').doc(docRef.id), {
        'sender_uid': actorUid,
        'recipient_uid': patientUid,
        'user_uid': patientUid,
        'title': '🚨 Accès d\'urgence à votre dossier',
        'message': '$clinicName ($serviceName) a ouvert votre dossier en mode urgence. Cette consultation est enregistrée dans votre Journal d\'accès.',
        'type': 'care_episode_urgence',
        'is_read': false,
        'created_at': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();

    // Accès au dossier : immédiat en urgence ; sinon à l'accord du patient.
    if (patientUid.isNotEmpty && isUrgence) {
      await CareLinkService.ensureForClinic(patientUid, clinicId: clinicId, episodeId: docRef.id);
    }

    if (patientUid.isNotEmpty) {
      if (needsConsent) {
        await NotificationService.sendNotification(
          recipientUid: patientUid,
          title: '🏥 Demande d\'accès à votre dossier',
          message: '$clinicName ($serviceName) demande l\'accès à votre dossier médical. Autorisez depuis votre accueil ou communiquez le code : $accessCode.',
          type: 'care_episode_consent',
        );
      }
    }

    if (!isUrgence) await logAuditEvent(
      clinicId: clinicId,
      clinicName: clinicName,
      patientUid: patientUid,
      actorUid: actorUid,
      actorName: actorName,
      serviceName: serviceName,
      episodeId: docRef.id,
      action: 'admission',
      details: isUrgence
          ? 'Ouverture d\'urgence du dossier par $serviceName ($actorName). Motif : ${motif.isNotEmpty ? motif : "Urgence vitale"}'
          : (needsConsent
              ? 'Demande d\'admission envoyée au patient pour $serviceName (en attente d\'accord).'
              : 'Prise en charge ouverte au service $serviceName.'),
    );

    return docRef.id;
  }

  /// Réponse du patient à une demande d'accès d'un établissement (Autoriser / Refuser)
  static Future<void> respondCareEpisodeConsent({
    required String episodeId,
    required bool accept,
    required String patientUid,
  }) async {
    final ref = _firestore.collection('care_episodes').doc(episodeId);
    final snap = await ref.get();
    if (!snap.exists) return;
    final d = snap.data()!;

    await ref.update({
      'status': accept ? 'active' : 'rejected',
      'consent_status': accept ? 'granted' : 'rejected',
      'consented_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    });
    if (accept) {
      await CareLinkService.ensureForClinic(patientUid,
          clinicId: (d['clinic_id'] as String?) ?? '', episodeId: episodeId);
    }

    await logAuditEvent(
      clinicId: (d['clinic_id'] as String?) ?? '',
      clinicName: (d['clinic_name'] as String?) ?? '',
      patientUid: patientUid,
      actorUid: patientUid,
      actorName: (d['patient_name'] as String?) ?? 'Patient',
      serviceName: (d['current_service_name'] as String?) ?? '',
      episodeId: episodeId,
      action: accept ? 'accord_patient' : 'refus_patient',
      details: accept
          ? 'Le patient a autorisé l\'accès à son dossier.'
          : 'Le patient a refusé l\'accès à son dossier.',
    );
  }

  /// Validation manuelle à l'accueil via le code à 6 chiffres communiqué par le patient
  static Future<bool> verifyCareEpisodeCode({
    required String episodeId,
    required String code,
    required String actorUid,
    required String actorName,
  }) async {
    final ref = _firestore.collection('care_episodes').doc(episodeId);
    final snap = await ref.get();
    if (!snap.exists) return false;
    final d = snap.data()!;
    if (code.trim().length != 6) return false;
    try {
      await ref.update({
        'status': 'active',
        'consent_status': 'granted_by_code',
        'consent_proof': code.trim(),
        'consented_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      return false; // code refusé par les règles
    }
    final pUid = (d['patient_uid'] as String?) ?? '';
    if (pUid.isNotEmpty) {
      await CareLinkService.ensureForClinic(pUid, clinicId: (d['clinic_id'] as String?) ?? '', episodeId: episodeId);
    }

    await logAuditEvent(
      clinicId: (d['clinic_id'] as String?) ?? '',
      clinicName: (d['clinic_name'] as String?) ?? '',
      patientUid: (d['patient_uid'] as String?) ?? '',
      actorUid: actorUid,
      actorName: actorName,
      serviceName: (d['current_service_name'] as String?) ?? '',
      episodeId: episodeId,
      action: 'accord_code',
      details: 'Accès validé à l\'accueil par code patient ($actorName).',
    );
    return true;
  }

  /// Saisie des constantes (Infirmier / Médecin)
  static Future<void> addEpisodeVitals({
    required String episodeId,
    required String actorUid,
    required String actorName,
    required String tension,
    required String temperature,
    required String pouls,
    String spo2 = '',
    String notes = '',
  }) async {
    final ref = _firestore.collection('care_episodes').doc(episodeId);
    final snap = await ref.get();
    if (!snap.exists) return;
    final d = snap.data()!;

    final entry = {
      'tension': tension.trim(),
      'temperature': temperature.trim(),
      'pouls': pouls.trim(),
      'spo2': spo2.trim(),
      'notes': notes.trim(),
      'recorded_by': actorName,
      'recorded_at': DateTime.now().toIso8601String(),
    };

    await ref.update({
      'vitals': FieldValue.arrayUnion([entry]),
      'updated_at': FieldValue.serverTimestamp(),
    });

    await logAuditEvent(
      clinicId: (d['clinic_id'] as String?) ?? '',
      clinicName: (d['clinic_name'] as String?) ?? '',
      patientUid: (d['patient_uid'] as String?) ?? '',
      actorUid: actorUid,
      actorName: actorName,
      serviceName: (d['current_service_name'] as String?) ?? '',
      episodeId: episodeId,
      action: 'constantes',
      details: 'Constantes enregistrées par $actorName (TA: $tension, T°: $temperature, Pouls: $pouls).',
    );
  }

  /// Assignation de lit / chambre (Aide-soignant / Brancardier / Infirmier)
  static Future<void> assignEpisodeBed({
    required String episodeId,
    required String bed,
    required String actorUid,
    required String actorName,
  }) async {
    await _firestore.collection('care_episodes').doc(episodeId).update({
      'bed': bed.trim(),
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  /// Réattribution par le Chef de service d'une invitation inter-services expirée
  static Future<void> reassignServiceInvitation({
    required String invitationId,
    required String toServiceId,
    required String toServiceName,
    required String actorUid,
    required String actorName,
  }) async {
    final invRef = _firestore.collection('service_invitations').doc(invitationId);
    final snap = await invRef.get();
    if (!snap.exists) return;
    final d = snap.data()!;
    final oldService = (d['to_service_name'] as String?) ?? '';

    await invRef.update({
      'to_service_id': toServiceId,
      'to_service_name': toServiceName,
      'redirected_from_services': FieldValue.arrayUnion([oldService]),
      'expires_at': Timestamp.fromDate(DateTime.now().add(const Duration(hours: 2))),
      'reassigned_by_uid': actorUid,
      'reassigned_by_name': actorName,
      'updated_at': FieldValue.serverTimestamp(),
    });

    await logAuditEvent(
      clinicId: (d['clinic_id'] as String?) ?? '',
      clinicName: (d['clinic_name'] as String?) ?? '',
      patientUid: (d['patient_uid'] as String?) ?? '',
      actorUid: actorUid,
      actorName: actorName,
      serviceName: toServiceName,
      episodeId: (d['episode_id'] as String?) ?? '',
      action: 'reattribution_chef',
      details: 'Invitation expirée ($oldService) réattribuée à $toServiceName par le chef de service ($actorName).',
    );
  }

  /// Clôturer la prise en charge (sortie du patient -> fin d'accès du service)
  static Future<void> closeCareEpisode({
    required String episodeId,
    required String actorUid,
    required String actorName,
    String? counterReferenceNote,
  }) async {
    final epSnap = await _firestore.collection('care_episodes').doc(episodeId).get();
    if (!epSnap.exists) return;
    final data = epSnap.data()!;

    final bool crRequired = data['counter_reference_required'] == true;
    final bool crAlreadySent = data['counter_reference_sent'] == true;
    final String crNote = (counterReferenceNote ?? '').trim();
    final bool crPending = crRequired && !crAlreadySent && crNote.isEmpty;

    await _firestore.collection('care_episodes').doc(episodeId).update({
      'status': 'discharged',
      'discharged_by_uid': actorUid,
      'discharged_by_name': actorName,
      'discharged_at': FieldValue.serverTimestamp(),
      'counter_reference_pending': crPending,
      'updated_at': FieldValue.serverTimestamp(),
    });

    if (crRequired && !crAlreadySent && crNote.isNotEmpty) {
      await submitCounterReference(
        episodeId: episodeId,
        actorUid: actorUid,
        actorName: actorName,
        summary: crNote,
      );
    }

    // Libère le lit éventuellement occupé -> passe en nettoyage
    final clinicId = (data['clinic_id'] as String?) ?? '';
    if (clinicId.isNotEmpty) {
      try {
        final bedsSnap = await _firestore
            .collection('clinics')
            .doc(clinicId)
            .collection('beds')
            .where('episode_id', isEqualTo: episodeId)
            .get();
        for (final b in bedsSnap.docs) {
          await b.reference.update({
            'status': 'nettoyage',
            'patient_name': '',
            'episode_id': '',
            'updated_at': FieldValue.serverTimestamp(),
          });
        }
      } catch (_) {}
    }

    await logAuditEvent(
      clinicId: (data['clinic_id'] as String?) ?? '',
      clinicName: (data['clinic_name'] as String?) ?? '',
      patientUid: (data['patient_uid'] as String?) ?? '',
      actorUid: actorUid,
      actorName: actorName,
      serviceName: (data['current_service_name'] as String?) ?? '',
      episodeId: episodeId,
      action: 'sortie',
      details: 'Fin de prise en charge / Sortie du patient validée par $actorName.',
    );
  }

  /// Envoi de la lettre de contre-référence vers l'établissement/médecin d'origine
  static Future<void> submitCounterReference({
    required String episodeId,
    required String actorUid,
    required String actorName,
    required String summary,
  }) async {
    final epRef = _firestore.collection('care_episodes').doc(episodeId);
    final epSnap = await epRef.get();
    if (!epSnap.exists) return;
    final data = epSnap.data()!;

    await epRef.update({
      'counter_reference_sent': true,
      'counter_reference_pending': false,
      'counter_reference_note': summary.trim(),
      'counter_reference_by_uid': actorUid,
      'counter_reference_by_name': actorName,
      'counter_reference_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    });

    final fromDocUid = (data['referred_from_doctor_uid'] as String?) ?? '';
    final fromClinicId = (data['referred_from_clinic_id'] as String?) ?? '';
    final patientName = (data['patient_name'] as String?) ?? 'Patient';
    final clinicName = (data['clinic_name'] as String?) ?? 'Établissement';

    final recipient = fromDocUid.isNotEmpty ? fromDocUid : fromClinicId;
    if (recipient.isNotEmpty) {
      await NotificationService.sendNotification(
        recipientUid: recipient,
        title: '📩 Contre-référence reçue ($clinicName)',
        message: 'Patient $patientName — Retour rédigé par $actorName : ${summary.trim()}',
        type: 'counter_reference',
      );
    }

    await logAuditEvent(
      clinicId: (data['clinic_id'] as String?) ?? '',
      clinicName: clinicName,
      patientUid: (data['patient_uid'] as String?) ?? '',
      actorUid: actorUid,
      actorName: actorName,
      serviceName: (data['current_service_name'] as String?) ?? '',
      episodeId: episodeId,
      action: 'contre_reference',
      details: 'Lettre de contre-référence envoyée à ${(data['referred_from_clinic_name'] as String?) ?? 'l\'établissement d\'origine'}.',
    );
  }

  static bool _isSensitiveOrExternal({
    required bool isExternal,
    required String toServiceName,
    required List<String> sharedScopes,
  }) {
    if (isExternal) return true;
    final joined = '${toServiceName.toLowerCase()} ${sharedScopes.join(' ').toLowerCase()}';
    return joined.contains('mentale') ||
        joined.contains('psychiatrie') ||
        joined.contains('planning familial');
  }

  /// Envoyer une invitation entre services (ou vers un autre établissement)
  static Future<void> sendServiceInvitation({
    required String episodeId,
    required String clinicId,
    required String clinicName,
    required String patientUid,
    required String patientName,
    required String fromServiceId,
    required String fromServiceName,
    required String toServiceId,
    required String toServiceName,
    required String type, // 'avis', 'transfert', 'examen'
    required String message,
    required String senderUid,
    required String senderName,
    String urgency = 'dans_l_heure', // 'dans_l_heure', 'aujourdhui', 'programmee'
    List<String> sharedScopes = const ['Consultation du jour', 'Constantes'],
    String patientAge = '',
    String? targetClinicId,
    String? targetClinicName,
    bool isExternal = false,
  }) async {
    final now = DateTime.now();
    final expiresAt = urgency == 'dans_l_heure'
        ? now.add(const Duration(hours: 1))
        : (urgency == 'aujourdhui'
            ? now.add(const Duration(hours: 12))
            : now.add(const Duration(hours: 48)));

    final effectiveTargetClinicId = (targetClinicId ?? '').isNotEmpty ? targetClinicId! : clinicId;
    final effectiveTargetClinicName = (targetClinicName ?? '').isNotEmpty ? targetClinicName! : clinicName;
    final bool external = isExternal || effectiveTargetClinicId != clinicId;
    final bool requiresConsent = _isSensitiveOrExternal(
      isExternal: external,
      toServiceName: toServiceName,
      sharedScopes: sharedScopes,
    );

    await _firestore.collection('service_invitations').add({
      'episode_id': episodeId,
      'clinic_id': clinicId,
      'clinic_name': clinicName,
      'target_clinic_id': effectiveTargetClinicId,
      'target_clinic_name': effectiveTargetClinicName,
      'is_external': external,
      'requires_patient_consent': requiresConsent && patientUid.isNotEmpty,
      'patient_consent_status': (requiresConsent && patientUid.isNotEmpty) ? 'pending' : 'not_required',
      'patient_uid': patientUid,
      'patient_name': patientName,
      'patient_age': patientAge,
      'from_service_id': fromServiceId,
      'from_service_name': fromServiceName,
      'to_service_id': toServiceId,
      'to_service_name': toServiceName,
      'type': type,
      'urgency': urgency,
      'shared_scopes': sharedScopes,
      'redirected_from_services': <String>[],
      'message': message.trim(),
      'sender_uid': senderUid,
      'sender_name': senderName,
      'status': 'pending', // 'pending', 'accepted', 'rejected', 'closed'
      'expires_at': Timestamp.fromDate(expiresAt),
      'created_at': FieldValue.serverTimestamp(),
    });

    if (requiresConsent && patientUid.isNotEmpty) {
      await NotificationService.sendNotification(
        recipientUid: patientUid,
        title: external
            ? '🏥 Accord requis : transfert vers $effectiveTargetClinicName'
            : '🔒 Accord requis : partage vers $toServiceName',
        message: '$clinicName ($fromServiceName) souhaite partager votre dossier avec $effectiveTargetClinicName ($toServiceName). Autorisez ou refusez depuis votre accueil.',
        type: 'patient_invitation_consent',
      );
    } else if (patientUid.isNotEmpty) {
      await NotificationService.sendNotification(
        recipientUid: patientUid,
        title: '$clinicName · Demande de $type',
        message: 'Le service $fromServiceName a envoyé une demande ($type) vers $effectiveTargetClinicName ($toServiceName).',
        type: 'service_invitation_info',
      );
    }

    await logAuditEvent(
      clinicId: clinicId,
      clinicName: clinicName,
      patientUid: patientUid,
      actorUid: senderUid,
      actorName: senderName,
      serviceName: fromServiceName,
      episodeId: episodeId,
      action: external ? 'invitation_externe' : 'invitation_service',
      details: 'Demande ($type, urgence: $urgency) envoyée à $effectiveTargetClinicName · $toServiceName par $fromServiceName.',
    );
  }

  /// Accord ou refus du patient pour une invitation inter-établissement ou sensible
  static Future<void> respondInvitationPatientConsent({
    required String invitationId,
    required bool allow,
    required String patientUid,
  }) async {
    final invRef = _firestore.collection('service_invitations').doc(invitationId);
    final snap = await invRef.get();
    if (!snap.exists) return;
    final d = snap.data()!;

    await invRef.update({
      'patient_consent_status': allow ? 'granted' : 'denied',
      if (!allow) 'status': 'rejected',
      if (!allow) 'rejection_reason': 'Refusé par le patient',
      'patient_consented_at': FieldValue.serverTimestamp(),
    });

    await logAuditEvent(
      clinicId: (d['clinic_id'] as String?) ?? '',
      clinicName: (d['clinic_name'] as String?) ?? '',
      patientUid: patientUid,
      actorUid: patientUid,
      actorName: (d['patient_name'] as String?) ?? 'Patient',
      serviceName: (d['to_service_name'] as String?) ?? '',
      episodeId: (d['episode_id'] as String?) ?? '',
      action: allow ? 'accord_invitation' : 'refus_invitation_patient',
      details: allow
          ? 'Le patient a autorisé le partage vers ${(d['target_clinic_name'] as String?) ?? ''} (${(d['to_service_name'] as String?) ?? ''}).'
          : 'Le patient a refusé le partage vers ${(d['target_clinic_name'] as String?) ?? ''} (${(d['to_service_name'] as String?) ?? ''}).',
    );
  }

  /// Répondre à une invitation entre services (avec motif obligatoire si refus + notification patient si accepté)
  static Future<void> respondServiceInvitation({
    required String invitationId,
    required bool accept,
    required String responderUid,
    required String responderName,
    String rejectionReason = '',
  }) async {
    final invRef = _firestore.collection('service_invitations').doc(invitationId);
    final invSnap = await invRef.get();
    if (!invSnap.exists) return;
    final d = invSnap.data()!;

    if (accept &&
        d['requires_patient_consent'] == true &&
        d['patient_consent_status'] != 'granted') {
      throw StateError('L\'accord préalable du patient est requis avant d\'accepter cette invitation.');
    }

    final episodeId = (d['episode_id'] as String?) ?? '';
    final type = (d['type'] as String?) ?? 'avis';
    final toServiceId = (d['to_service_id'] as String?) ?? '';
    final toServiceName = (d['to_service_name'] as String?) ?? '';
    final patientUid = (d['patient_uid'] as String?) ?? '';
    final clinicId = (d['clinic_id'] as String?) ?? '';
    final clinicName = (d['clinic_name'] as String?) ?? '';
    final targetClinicId = (d['target_clinic_id'] as String?) ?? clinicId;
    final targetClinicName = (d['target_clinic_name'] as String?) ?? clinicName;
    final bool isExternal = d['is_external'] == true || targetClinicId != clinicId;

    await invRef.update({
      'status': accept ? 'accepted' : 'rejected',
      'rejection_reason': accept ? '' : rejectionReason.trim(),
      'responder_uid': responderUid,
      'responder_name': responderName,
      'responded_at': FieldValue.serverTimestamp(),
    });

    if (!accept) {
      await logAuditEvent(
        clinicId: clinicId,
        clinicName: clinicName,
        patientUid: patientUid,
        actorUid: responderUid,
        actorName: responderName,
        serviceName: toServiceName,
        episodeId: episodeId,
        action: 'invitation_refusee',
        details: 'Invitation ($type) refusée par $toServiceName. Motif : ${rejectionReason.trim().isNotEmpty ? rejectionReason.trim() : "Non précisé"}',
      );
      return;
    }

    if (episodeId.isNotEmpty) {
      if (type == 'transfert') {
        await _firestore.collection('care_episodes').doc(episodeId).update({
          if (isExternal) 'clinic_id': targetClinicId,
          if (isExternal) 'clinic_name': targetClinicName,
          if (isExternal) 'referred_from_clinic_id': clinicId,
          if (isExternal) 'transfer_invitation_id': invRef.id,
          if (isExternal) 'referred_from_clinic_name': clinicName,
          if (isExternal) 'referred_from_doctor_uid': (d['sender_uid'] as String?) ?? '',
          if (isExternal) 'referred_from_doctor_name': (d['sender_name'] as String?) ?? '',
          if (isExternal) 'counter_reference_required': true,
          if (isExternal) 'counter_reference_sent': false,
          'current_service_id': toServiceId,
          'service_invitation_id': invRef.id,
          'current_service_name': toServiceName,
          // Le service d'accueil désigne son propre médecin titulaire.
          'attending_uid': '',
          'attending_name': '',
          'pending_handover': FieldValue.delete(),
          'updated_at': FieldValue.serverTimestamp(),
        });
      } else {
        await _firestore.collection('care_episodes').doc(episodeId).update({
          'consulting_service_ids': FieldValue.arrayUnion([toServiceId]),
          'service_invitation_id': invRef.id,
          'updated_at': FieldValue.serverTimestamp(),
        });
      }

      await logAuditEvent(
        clinicId: targetClinicId,
        clinicName: targetClinicName,
        patientUid: patientUid,
        actorUid: responderUid,
        actorName: responderName,
        serviceName: toServiceName,
        episodeId: episodeId,
        action: type == 'transfert' ? 'transfert' : 'invitation_service',
        details: type == 'transfert'
            ? 'Transfert accepté : le dossier passe à $targetClinicName · $toServiceName.'
            : 'Accès accordé à $targetClinicName · $toServiceName pour $type.',
      );

      // Prévenir le patient dès qu'une invitation est acceptée
      if (patientUid.isNotEmpty) {
        await NotificationService.sendNotification(
          recipientUid: patientUid,
          title: '$targetClinicName · $toServiceName',
          message: type == 'transfert'
              ? 'Votre dossier a été transféré vers $targetClinicName ($toServiceName).'
              : 'Le service $toServiceName ($targetClinicName) a accepté la demande ($type) pour votre prise en charge.',
          type: 'patient_access_update',
        );
      }
    }
  }

  /// Rediriger une invitation vers un autre service en gardant la trace du premier service invité
  static Future<void> redirectServiceInvitation({
    required String invitationId,
    required String fromServiceName,
    required String newToServiceId,
    required String newToServiceName,
    required String actorUid,
    required String actorName,
    String reason = '',
  }) async {
    final invRef = _firestore.collection('service_invitations').doc(invitationId);
    final invSnap = await invRef.get();
    if (!invSnap.exists) return;
    final d = invSnap.data()!;

    await invRef.update({
      'to_service_id': newToServiceId,
      'to_service_name': newToServiceName,
      'redirected_from_services': FieldValue.arrayUnion([fromServiceName]),
      'redirect_reason': reason.trim(),
      'updated_at': FieldValue.serverTimestamp(),
    });

    await logAuditEvent(
      clinicId: (d['clinic_id'] as String?) ?? '',
      clinicName: (d['clinic_name'] as String?) ?? '',
      patientUid: (d['patient_uid'] as String?) ?? '',
      actorUid: actorUid,
      actorName: actorName,
      serviceName: fromServiceName,
      episodeId: (d['episode_id'] as String?) ?? '',
      action: 'invitation_redirection',
      details: 'Demande redirigée de $fromServiceName vers $newToServiceName${reason.trim().isNotEmpty ? " (${reason.trim()})" : ""}.',
    );
  }

  /// Rendre un avis spécialisé et refermer l'accès temporaire du service consulté
  static Future<void> submitConsultingOpinion({
    required String episodeId,
    required String serviceId,
    required String serviceName,
    required String opinionText,
    required String actorUid,
    required String actorName,
  }) async {
    final epRef = _firestore.collection('care_episodes').doc(episodeId);
    final epSnap = await epRef.get();
    if (!epSnap.exists) return;
    final d = epSnap.data()!;

    await epRef.update({
      'consulting_service_ids': FieldValue.arrayRemove([serviceId]),
      'consulting_opinions': FieldValue.arrayUnion([
        {
          'service_id': serviceId,
          'service_name': serviceName,
          'author_name': actorName,
          'opinion': opinionText.trim(),
          'created_at': DateTime.now().toIso8601String(),
        }
      ]),
      'updated_at': FieldValue.serverTimestamp(),
    });

    await logAuditEvent(
      clinicId: (d['clinic_id'] as String?) ?? '',
      clinicName: (d['clinic_name'] as String?) ?? '',
      patientUid: (d['patient_uid'] as String?) ?? '',
      actorUid: actorUid,
      actorName: actorName,
      serviceName: serviceName,
      episodeId: episodeId,
      action: 'avis_rendu',
      details: 'Avis rendu par $serviceName ($actorName) et accès temporaire refermé.',
    );
  }

  /// Passer la relève à l'équipe entrante et quitter la garde
  static Future<void> submitShiftHandover({
    required String clinicId,
    required String clinicName,
    required String serviceId,
    required String serviceName,
    required String outgoingUid,
    required String outgoingName,
    required String summaryNote,
    required List<String> activeEpisodeIds,
    String criticalAlerts = '',
  }) async {
    await ensureNoHeldDossiers(clinicId: clinicId, userUid: outgoingUid);

    // 1. Enregistre la fiche de relève
    await _firestore.collection('shift_handovers').add({
      'clinic_id': clinicId,
      'clinic_name': clinicName,
      'service_id': serviceId,
      'service_name': serviceName,
      'outgoing_uid': outgoingUid,
      'outgoing_name': outgoingName,
      'summary_note': summaryNote.trim(),
      'critical_alerts': criticalAlerts.trim(),
      'episode_ids': activeEpisodeIds,
      'created_at': FieldValue.serverTimestamp(),
    });

    // 2. Met à jour la note de relève sur chaque dossier actif du service
    final batch = _firestore.batch();
    for (final epId in activeEpisodeIds) {
      final ref = _firestore.collection('care_episodes').doc(epId);
      final updates = <String, dynamic>{
        'handover_notes': summaryNote.trim(),
        'updated_at': FieldValue.serverTimestamp(),
      };
      if (criticalAlerts.trim().isNotEmpty) {
        updates['alerts'] = FieldValue.arrayUnion([criticalAlerts.trim()]);
      }
      batch.update(ref, updates);
    }
    await batch.commit();

    // 3. Termine la garde du soignant sortant
    await setDutyStatus(clinicId: clinicId, userUid: outgoingUid, isOnDuty: false);

    // 4. Notifie tous les autres membres actifs du service (équipe entrante / relève)
    try {
      final membersSnap = await _firestore
          .collection('establishment_memberships')
          .where('clinic_id', isEqualTo: clinicId)
          .where('service_id', isEqualTo: serviceId)
          .where('status', isEqualTo: 'active')
          .get();

      final alertSuffix = criticalAlerts.trim().isNotEmpty ? ' · ⚠ ${criticalAlerts.trim()}' : '';
      final msgBody = summaryNote.trim().isNotEmpty
          ? '$outgoingName a transmis la relève : ${summaryNote.trim()}$alertSuffix'
          : '$outgoingName a transmis la relève de garde ($serviceName)$alertSuffix';

      for (final m in membersSnap.docs) {
        final targetUid = (m.data()['user_uid'] as String?) ?? '';
        if (targetUid.isEmpty || targetUid == outgoingUid) continue;
        await NotificationService.sendNotification(
          recipientUid: targetUid,
          title: '📋 Relève — $clinicName ($serviceName)',
          message: msgBody,
          type: 'shift_handover',
        );
      }
    } catch (_) {}
  }

  /// Traduction lisible des rôles hospitaliers
  static String getRoleLabel(String role) {
    switch (role.toLowerCase()) {
      case 'chef_service':
        return 'Chef de Service';
      case 'medecin':
        return 'Médecin Praticien';
      case 'interne':
        return 'Médecin Interne';
      case 'infirmier':
      case 'infirmiere':
        return 'Infirmier(ère)';
      case 'aide_soignant':
        return 'Aide-soignant(e)';
      case 'brancardier':
        return 'Brancardier';
      case 'biologiste':
        return 'Biologiste médical';
      case 'technicien':
        return 'Technicien de laboratoire';
      case 'preleveur':
        return 'Préleveur';
      case 'accueil':
      case 'secretaire':
        return 'Accueil & Secrétariat';
      case 'caisse':
        return 'Caisse & Facturation';
      default:
        return 'Soignant / Collaborateur';
    }
  }
}
