import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

FirebaseAuth get _auth => FirebaseAuth.instance;

User? get currentUser => _auth.currentUser;

bool get loggedIn => currentUser != null;

String get currentUserUid => currentUser?.uid ?? '';

String get currentUserEmail => currentUser?.email ?? '';

String get currentUserDisplayName => currentUser?.displayName ?? '';

String get currentUserPhoto => currentUser?.photoURL ?? '';

DocumentReference? get currentUserReference => loggedIn
    ? FirebaseFirestore.instance.collection('users').doc(currentUserUid)
    : null;


/// [role] : rôle cible ('patient', 'medecin', 'pharmacie', 'clinique', 'livreur')
/// [forceRole] : si true, met à jour le rôle de l'utilisateur dans Firestore.
Future<UserCredential?> signInWithGoogle({
  String role = 'patient',
  bool forceRole = false,
}) async {
  try {
    final GoogleAuthProvider googleProvider = GoogleAuthProvider();
    googleProvider.addScope('email');
    googleProvider.addScope('profile');

    UserCredential credential;
    if (kIsWeb) {
      credential = await _auth.signInWithPopup(googleProvider);
    } else {
      credential = await _auth.signInWithProvider(googleProvider);
    }

    final user = credential.user;
    if (user != null) {
      final userEmail = (user.email ?? '').toLowerCase().trim();

      // ── Vérification : l'email Google doit correspondre à un compte existant ──
      // On cherche dans la collection 'users' si un document existe avec cet email
      // Si l'utilisateur existe déjà par UID, c'est OK (connexion normale)
      final userDoc = FirebaseFirestore.instance.collection('users').doc(user.uid);
      final snap = await userDoc.get();

      // Recherche par email seulement sans fiche à cet UID. Les fiches patients n'étant
      // pas lisibles par un autre compte, une lecture refusée vaut « aucun compte ».
      bool emailKnown = false;
      if (!snap.exists) {
        try {
          final existingByEmail = await FirebaseFirestore.instance
              .collection('users')
              .where('email', isEqualTo: userEmail)
              .limit(1)
              .get();
          emailKnown = existingByEmail.docs.isNotEmpty;
        } catch (_) {}
      }

      // Si ni le UID ni l'email ne correspondent → compte inexistant → bloquer
      if (!snap.exists && !emailKnown) {
        // Déconnexion immédiate — aucun compte Allô Docteur pour cette adresse Google
        await _auth.signOut();
        throw FirebaseAuthException(
          code: 'account-not-found',
          message: 'Aucun compte Allô Docteur trouvé pour l\'adresse ${user.email}. '
              'Veuillez vous connecter avec l\'adresse utilisée lors de votre inscription.',
        );
      }

      final existingRole = snap.data()?['role'] ?? snap.data()?['userCategory'];
      final String effectiveRole = forceRole
          ? role
          : (existingRole != null && existingRole.toString().isNotEmpty
              ? existingRole.toString()
              : role);

      if (!snap.exists) {
        await userDoc.set({
          'uid': user.uid,
          'email': user.email ?? '',
          'display_name': user.displayName ?? '',
          'photo_url': user.photoURL ?? '',
          'role': effectiveRole,
          if (const ['medecin', 'clinique', 'pharmacie', 'livreur'].contains(effectiveRole)) 'verification_status': 'pending',
          'userCategory': effectiveRole,
          'created_time': FieldValue.serverTimestamp(),
          'last_active_time': FieldValue.serverTimestamp(),
        });
      } else {
        final updates = <String, dynamic>{
          'last_active_time': FieldValue.serverTimestamp(),
        };
        if (forceRole || existingRole == null || existingRole.toString().isEmpty) {
          updates['role'] = effectiveRole;
          updates['userCategory'] = effectiveRole;
          if (const ['medecin', 'clinique', 'pharmacie', 'livreur'].contains(effectiveRole)) updates['verification_status'] = 'pending';
        }
        await userDoc.update(updates);
      }

      // Provisionnement des collections de rôle pour valider les gardes d'accès (role_guard.dart)
      if (effectiveRole == 'patient') {
        try {
          final pDoc = await FirebaseFirestore.instance.collection('practitioners').doc(user.uid).get();
          if (pDoc.exists) {
            await FirebaseFirestore.instance.collection('practitioners').doc(user.uid).set({
              'status': 'inactif',
              'is_available': false,
              'is_online': false,
              'updated_at': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
          }
        } catch (_) {}
      } else if (const ['medecin', 'pharmacie', 'clinique'].contains(effectiveRole)) {
        // Fiches créées une seule fois, jamais réécrites à la connexion : le statut et la note
        // ne sont fixés que par l'administrateur et par les avis des patients.
        final db = FirebaseFirestore.instance;
        final verified = ((await db.collection('users').doc(user.uid).get()).data()?['verification_status'] ??
                'verified') ==
            'verified';
        Future<void> createIfMissing(String col, Map<String, dynamic> data) async {
          try {
            final ref = db.collection(col).doc(user.uid);
            if (!(await ref.get()).exists) await ref.set(data);
          } catch (_) {}
        }
        final base = {
          'uid': user.uid,
          'id': user.uid,
          'email': user.email ?? '',
          'created_at': FieldValue.serverTimestamp(),
        };
        if (effectiveRole == 'medecin') {
          await createIfMissing('practitioners', {
            ...base,
            'name': user.displayName ?? 'Médecin',
            'type': 'medecin',
            'role': 'medecin',
            'status': verified ? 'validé' : 'en_attente',
            'is_available': true,
            'is_online': true,
            'specialty': 'Médecine Générale',
          });
        } else if (effectiveRole == 'pharmacie') {
          await createIfMissing('pharmacies', {
            ...base,
            'name': user.displayName ?? 'Pharmacie',
            'status': 'actif',
            'is_available': true,
            'verification_status': verified ? 'verified' : 'pending',
          });
        } else {
          await createIfMissing('clinics', {
            ...base,
            'name': user.displayName ?? 'Clinique',
            'status': 'actif',
          });
        }
      } else if (effectiveRole == 'livreur') {
        await FirebaseFirestore.instance.collection('livreurs').doc(user.uid).set({
          'id': user.uid,
          'uid': user.uid,
          'name': user.displayName ?? 'Livreur',
          'email': user.email ?? '',
          'status': 'actif',
          'is_online': true,
          'vehicle': 'Moto',
          'rating': 5.0,
          'created_at': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    }
    return credential;
  } catch (e) {
    rethrow;
  }
}


