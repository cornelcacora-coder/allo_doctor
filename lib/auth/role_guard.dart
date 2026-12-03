import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '/index.dart';
import 'staff_access.dart';

/// Roles applicatifs de l'app mobile.
/// Le role 'admin' n'existe que dans la console web.
const kAppRoles = ['patient', 'medecin', 'pharmacie', 'clinique', 'livreur'];

/// Normalise un libellé de rôle (supporte les synonymes français et anglais).
String normalizeRole(String? raw) {
  if (raw == null) return 'patient';
  final r = raw.trim().toLowerCase();
  if (r == 'pharmacie' || r == 'pharmacien' || r == 'pharmacy') return 'pharmacie';
  if (r == 'medecin' || r == 'docteur' || r == 'doctor' || r == 'praticien') return 'medecin';
  if (r == 'clinique' || r == 'clinic' || r == 'hopital') return 'clinique';
  if (r == 'livreur' || r == 'delivery') return 'livreur';
  // Seul le rôle exact « admin » donne l'espace administrateur (comme dans les règles Firestore).
  if (r == 'admin') return 'admin';
  return r;
}

/// Route d'accueil correspondant a un role.
String homeRouteForRole(String? role) {
  final norm = normalizeRole(role);
  switch (norm) {
    case 'medecin':
      return HomeDoctorWidget.routeName;
    case 'pharmacie':
      return HomePharmacyWidget.routeName;
    case 'clinique':
      return HomeCliniqueWidget.routeName;
    case 'livreur':
      return 'HomeLivreur';
    case 'admin':
      return 'AdminHome';
    default:
      return HomeHubWidget.routeName;
  }
}

/// Libelle lisible d'un role.
String roleLabel(String? role) {
  final norm = normalizeRole(role);
  switch (norm) {
    case 'medecin':
      return 'médecin';
    case 'pharmacie':
      return 'pharmacie';
    case 'clinique':
      return 'clinique';
    case 'livreur':
      return 'livreur';
    case 'admin':
      return 'administrateur';
    default:
      return 'patient';
  }
}

/// Lit le role de l'utilisateur connecte (null si inconnu / illisible).
///
/// Le profil Firestore fait foi. En complement, un dossier d'agrement
/// VALIDE dans 'practitioners' ou une pharmacie dans 'pharmacies' prime.
Future<String?> currentUserRole() async {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return null;

  String? role;
  try {
    final snap =
        await FirebaseFirestore.instance.collection('users').doc(uid).get();
    final data = snap.data();
    if (data != null) {
      final value = (data['role'] ?? data['userCategory'] ?? '').toString();
      if (value.isNotEmpty) role = normalizeRole(value);
    }
  } catch (_) {
    role = null;
  }

  // Si rôle non défini ou égal à 'patient', vérifier s'il existe une pharmacie enregistrée
  if (role == null || role.isEmpty || role == 'patient') {
    try {
      final pharmaSnap =
          await FirebaseFirestore.instance.collection('pharmacies').doc(uid).get();
      if (pharmaSnap.exists) {
        return 'pharmacie';
      }
    } catch (_) {}
  }

  // Vérifier par repli dans 'practitioners'
  if (role == null || role.isEmpty || role == 'patient') {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('practitioners')
          .doc(uid)
          .get();
      final data = snap.data();
      if (snap.exists && data != null) {
        final status = (data['status'] ?? '').toString().toLowerCase();
        if (status == 'validé' || status == 'valide' || status == 'active') {
          final type = (data['type'] ?? '').toString().trim();
          final norm = normalizeRole(type);
          if (norm != 'patient') role = norm;
        }
      }
    } catch (_) {
      // Dossier illisible : on conserve le role du profil.
    }
  }

  return role != null ? normalizeRole(role) : null;
}

/// L'utilisateur connecte a-t-il le role attendu ?
Future<bool> hasRole(String expectedRole) async {
  final role = await currentUserRole();
  if (role == null) return false;
  if (role == 'admin') return true;
  return role == normalizeRole(expectedRole);
}

/// Redirige l'utilisateur vers l'accueil correspondant a son role.
Future<void> redirectToOwnHome(BuildContext context) async {
  final role = await currentUserRole();
  if (!context.mounted) return;
  context.goNamed(homeRouteForRole(role));
}

/// Verifie l'acces a un espace de role.
/// Retourne true si l'acces est autorise.
Future<bool> guardRole(BuildContext context, String expectedRole) async {
  try {
    final user = FirebaseAuth.instance.currentUser;
    final normExpected = normalizeRole(expectedRole);

    if (user == null) {
      if (!context.mounted) return false;
      if (normExpected == 'medecin') {
        context.goNamed(LoginDoctorWidget.routeName);
      } else if (normExpected == 'pharmacie') {
        context.goNamed(LoginPharmacyWidget.routeName);
      } else if (normExpected == 'clinique') {
        context.goNamed(LoginClinicWidget.routeName);
      } else if (normExpected == 'livreur') {
        context.goNamed('LoginLivreur');
      } else {
        context.goNamed(WelcomeWidget.routeName);
      }
      return false;
    }

    final rawRole = await currentUserRole();
    final role = normalizeRole(rawRole);

    if (role == kStaffRole) {
      final staff = await currentStaffProfile();
      if (staff != null && context.mounted) await continueStaffLogin(context, staff);
      return false;
    }

    // Un administrateur n'est pas bloque par un garde-fou de role.
    if (role == normExpected || role == 'admin') return true;

    // Si on attend une pharmacie, vérifier aussi dans la collection 'pharmacies'
    if (normExpected == 'pharmacie') {
      try {
        final pDoc = await FirebaseFirestore.instance.collection('pharmacies').doc(user.uid).get();
        if (pDoc.exists) return true;
      } catch (_) {}
    }

    if (!context.mounted) return false;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Cet espace est réservé aux comptes ${roleLabel(normExpected)}. '
          'Vous êtes connecté en tant que ${roleLabel(role)}.',
          style: const TextStyle(color: Colors.white),
        ),
        backgroundColor: const Color(0xFF007560),
      ),
    );

    context.goNamed(homeRouteForRole(role));
    return false;
  } catch (e) {
    print('Error in guardRole: $e');
    return false;
  }
}
