import 'package:cloud_firestore/cloud_firestore.dart';
import '/flutter_flow/anim3d.dart';
import '/flutter_flow/buttons3d.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '/clinique/service_workspace_page.dart';
import '/connect/login_clinic/login_clinic_widget.dart';

const kStaffRole = 'staff_etablissement';

/// Profil Firestore de l'utilisateur connecté s'il s'agit d'un membre du personnel d'un établissement.
Future<Map<String, dynamic>?> currentStaffProfile() async {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return null;
  final data = (await FirebaseFirestore.instance.collection('users').doc(uid).get()).data();
  if (data == null || data['role'] != kStaffRole) return null;
  return data;
}

/// Après connexion d'un membre du personnel : changement de mot de passe obligatoire, puis son service.
Future<void> continueStaffLogin(BuildContext context, Map<String, dynamic> profile) async {
  if (!context.mounted) return;
  final Widget next = profile['must_change_password'] == true
      ? ForcePasswordChangePage(profile: profile)
      : _workspaceFor(profile);
  await Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => next),
    (_) => false,
  );
}

Widget _workspaceFor(Map<String, dynamic> p) => ServiceWorkspacePage(
      clinicId: (p['clinic_id'] ?? '').toString(),
      clinicName: (p['clinic_name'] ?? '').toString(),
      serviceId: (p['service_id'] ?? '').toString(),
      serviceName: (p['service_name'] ?? '').toString(),
      role: (p['staff_role'] ?? '').toString(),
    );

class ForcePasswordChangePage extends StatefulWidget {
  const ForcePasswordChangePage({super.key, required this.profile});

  final Map<String, dynamic> profile;

  @override
  State<ForcePasswordChangePage> createState() => _ForcePasswordChangePageState();
}

class _ForcePasswordChangePageState extends State<ForcePasswordChangePage> {
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _saving = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  String? _validate(String pwd, String confirm) {
    if (pwd.length < 8) return 'Le mot de passe doit contenir au moins 8 caractères.';
    if (!RegExp(r'[A-Z]').hasMatch(pwd) || !RegExp(r'[0-9]').hasMatch(pwd)) {
      return 'Ajoutez au moins une majuscule et un chiffre.';
    }
    if (pwd == 'AlloDoc@2026') return 'Choisissez un mot de passe différent du mot de passe par défaut.';
    if (pwd != confirm) return 'Les deux mots de passe ne correspondent pas.';
    return null;
  }

  Future<void> _submit() async {
    final pwd = _newCtrl.text;
    final err = _validate(pwd, _confirmCtrl.text);
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final user = FirebaseAuth.instance.currentUser!;
      await user.updatePassword(pwd);
      await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
        'must_change_password': false,
        'password_changed_at': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      await Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => _workspaceFor(widget.profile)),
        (_) => false,
      );
    } on FirebaseAuthException catch (e) {
      setState(() => _error = e.code == 'requires-recent-login'
          ? 'Session expirée : reconnectez-vous puis recommencez.'
          : 'Impossible de changer le mot de passe (${e.code}).');
    } catch (e) {
      setState(() => _error = 'Erreur : $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    context.goNamed(LoginClinicWidget.routeName);
  }

  InputDecoration _field(String label) => InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        suffixIcon: IconButton3D(
          icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
          onPressed: () => setState(() => _obscure = !_obscure),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: const Color(0xFFF7F9FA),
        appBar: AppBar(
          automaticallyImplyLeading: false,
          backgroundColor: const Color(0xFF007560),
          foregroundColor: Colors.white,
          title: Text3D(child: Text('Nouveau mot de passe', style: GoogleFonts.outfit(fontWeight: FontWeight.bold))),
          actions: [
            IconButton3D(tooltip: 'Se déconnecter', icon: const Icon(Icons.logout), onPressed: _logout),
          ],
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.lock_reset_rounded, size: 56, color: Color(0xFF007560)),
                  const SizedBox(height: 16),
                  Text(
                    'Bienvenue ${widget.profile['display_name'] ?? ''}',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Pour sécuriser votre compte, vous devez remplacer le mot de passe par défaut '
                    'avant d\'accéder au service ${widget.profile['service_name'] ?? ''}.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(fontSize: 14, color: Colors.black54),
                  ),
                  const SizedBox(height: 24),
                  Field3D(child: TextField(controller: _newCtrl, obscureText: _obscure, decoration: _field('Nouveau mot de passe'))),
                  const SizedBox(height: 12),
                  Field3D(child: TextField(
                    controller: _confirmCtrl,
                    obscureText: _obscure,
                    decoration: _field('Confirmer le mot de passe'),
                    onSubmitted: (_) => _submit(),
                  )),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: TextStyle(color: Colors.red.shade700)),
                  ],
                  const SizedBox(height: 20),
                  ElevatedButton3D(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF007560),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: _saving ? null : _submit,
                    child: _saving
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Text('Valider et accéder à mon service'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
