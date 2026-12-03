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
      final existingByEmail = await FirebaseFirestore.instance
          .collection('users')
          .where('email', isEqualTo: userEmail)
          .limit(1)
          .get();

      // Si l'utilisateur existe déjà par UID, c'est OK (connexion normale)
      final userDoc = FirebaseFirestore.instance.collection('users').doc(user.uid);
      final snap = await userDoc.get();

      // Si ni le UID ni l'email ne correspondent → compte inexistant → bloquer
      if (!snap.exists && existingByEmail.docs.isEmpty) {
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
      } else if (effectiveRole == 'medecin') {
        await FirebaseFirestore.instance.collection('practitioners').doc(user.uid).set({
          'uid': user.uid,
          'id': user.uid,
          'name': user.displayName ?? 'Médecin',
          'email': user.email ?? '',
          'type': 'medecin',
          'role': 'medecin',
          'status': 'validé',
          'is_available': true,
          'is_online': true,
          'specialty': 'Médecine Générale',
          'created_at': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } else if (effectiveRole == 'pharmacie') {
        await FirebaseFirestore.instance.collection('practitioners').doc(user.uid).set({
          'uid': user.uid,
          'id': user.uid,
          'name': user.displayName ?? 'Pharmacie',
          'email': user.email ?? '',
          'type': 'pharmacie',
          'role': 'pharmacie',
          'status': 'validé',
          'is_available': true,
          'created_at': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        await FirebaseFirestore.instance.collection('pharmacies').doc(user.uid).set({
          'id': user.uid,
          'uid': user.uid,
          'name': user.displayName ?? 'Pharmacie',
          'email': user.email ?? '',
          'status': 'actif',
          'is_available': true,
          'created_at': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } else if (effectiveRole == 'clinique') {
        await FirebaseFirestore.instance.collection('practitioners').doc(user.uid).set({
          'uid': user.uid,
          'id': user.uid,
          'name': user.displayName ?? 'Clinique',
          'email': user.email ?? '',
          'type': 'clinique',
          'role': 'clinique',
          'status': 'validé',
          'is_available': true,
          'created_at': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        await FirebaseFirestore.instance.collection('clinics').doc(user.uid).set({
          'id': user.uid,
          'uid': user.uid,
          'name': user.displayName ?? 'Clinique',
          'email': user.email ?? '',
          'status': 'actif',
          'created_at': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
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


