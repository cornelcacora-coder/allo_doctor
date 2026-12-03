import '/backend/pharmacy_balance.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '/auth/firebase_auth/auth_util.dart';
import '/auth/role_guard.dart';
import '/components/header_waves_background.dart';
import '/flutter_flow/anim3d.dart';
import '/flutter_flow/buttons3d.dart';

const _ink = Color(0xFF0D2B1F);
const _muted = Color(0xFF56605B);
const _teal = Color(0xFF0F8A7E);
const _bg = Color(0xFFF2FAFA);

/// Espace administrateur : réservé aux comptes dont le profil porte le rôle `admin`
/// (rôle que personne ne peut s'attribuer soi-même ; les règles Firestore le vérifient).
class AdminHomePage extends StatefulWidget {
  const AdminHomePage({super.key});

  static String routeName = 'AdminHome';
  static String routePath = '/adminHome';

  @override
  State<AdminHomePage> createState() => _AdminHomePageState();
}

class _AdminHomePageState extends State<AdminHomePage> {
  bool? _allowed;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final role = await currentUserRole();
    if (!mounted) return;
    setState(() => _allowed = role == 'admin');
    if (role != 'admin') await redirectToOwnHome(context);
  }

  @override
  Widget build(BuildContext context) {
    if (_allowed != true) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(color: _teal)));
    }
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          flexibleSpace: const HeaderWavesBackground(),
          foregroundColor: Colors.white,
          title: Text3D(child: Text('Administration', style: GoogleFonts.outfit(fontWeight: FontWeight.w700))),
          actions: [
            IconButton3D(
              tooltip: 'Se déconnecter',
              icon: const Icon(Icons.logout_rounded),
              onPressed: () async {
                await FirebaseAuth.instance.signOut();
                if (context.mounted) await redirectToOwnHome(context);
              },
            ),
          ],
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Color(0xFF10E891),
            tabs: [
              Tab(icon: Icon(Icons.verified_user_outlined), text: 'Vérifications'),
              Tab(icon: Icon(Icons.account_balance_wallet_outlined), text: 'Retraits'),
              Tab(icon: Icon(Icons.manage_accounts_outlined), text: 'Comptes'),
              Tab(icon: Icon(Icons.history_rounded), text: 'Journal'),
            ],
          ),
        ),
        body: const TabBarView(children: [_VerificationsTab(), _WithdrawalsTab(), _AccountsTab(), _LogTab()]),
      ),
    );
  }
}

/// Toute action d'administrateur est écrite dans le journal, dans le même lot que l'action.
/// Retourne l'identifiant de l'entrée : les règles exigent qu'il accompagne l'action.
String _log(WriteBatch batch, {required String action, required String targetId, required String details, String? id}) {
  final ref = FirebaseFirestore.instance.collection('admin_logs').doc(id);
  batch.set(ref, {
    'actor_uid': currentUserUid,
    'actor_name': currentUserDisplayName.isNotEmpty ? currentUserDisplayName : currentUserEmail,
    'action': action,
    'target_id': targetId,
    'details': details,
    'created_at': FieldValue.serverTimestamp(),
  });
  return ref.id;
}

Widget _empty(String text, IconData icon) => Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 48, color: _muted.withValues(alpha: 0.5)),
        const SizedBox(height: 10),
        Text(text, style: GoogleFonts.outfit(color: _muted)),
      ]),
    );

Widget _card({required Widget child}) => Card3D(
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE3EFEA)),
        ),
        child: child,
      ),
    );

String _date(dynamic ts) {
  if (ts is! Timestamp) return '';
  final d = ts.toDate();
  return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} '
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

Future<String?> _askReason(BuildContext context, String title) async {
  final ctrl = TextEditingController();
  final res = await showDialog3D<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text3D(child: Text(title, style: GoogleFonts.outfit(fontWeight: FontWeight.bold))),
      content: Field3D(child: TextField(
        controller: ctrl,
        maxLines: 2,
        decoration: const InputDecoration(labelText: 'Motif (obligatoire)', border: OutlineInputBorder()),
      )),
      actions: [
        TextButton3D(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
        ElevatedButton3D(
          onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
          child: const Text('Confirmer'),
        ),
      ],
    ),
  );
  Future.delayed(const Duration(seconds: 1), ctrl.dispose); // après la fermeture
  return (res == null || res.isEmpty) ? null : res;
}

// ─── Vérification des médecins et établissements ───
class _VerificationsTab extends StatelessWidget {
  const _VerificationsTab();

  Future<void> _decide(BuildContext context, String uid, Map<String, dynamic> d, bool accept) async {
    String reason = '';
    if (!accept) {
      final r = await _askReason(context, 'Refuser ce compte');
      if (r == null) return;
      reason = r;
    }
    final db = FirebaseFirestore.instance;
    final batch = db.batch();
    final logId = db.collection('admin_logs').doc().id;
    final status = accept ? 'validé' : 'rejeté';
    batch.update(db.collection('users').doc(uid), {
      'admin_log_id': logId,
      'verification_status': accept ? 'verified' : 'rejected',
      'status': status,
      'is_validated': accept,
      'isValidated': accept,
      'verified_by': currentUserUid,
      'verified_at': FieldValue.serverTimestamp(),
      if (!accept) 'rejection_reason': reason,
    });
    final role = (d['role'] ?? d['userCategory'] ?? '').toString();
    if (role == 'pharmacie') {
      // La pharmacie n'apparaît aux patients qu'une fois vérifiée.
      batch.set(db.collection('pharmacies').doc(uid),
          {'verification_status': accept ? 'verified' : 'rejected'}, SetOptions(merge: true));
    } else if (role != 'livreur') {
      batch.set(db.collection('practitioners').doc(uid), {'status': status}, SetOptions(merge: true));
    }
    _log(batch,
        action: accept ? 'compte_valide' : 'compte_refuse',
        targetId: uid,
        id: logId,
        details: '${d['role'] ?? ''} « ${d['name'] ?? d['display_name'] ?? d['email'] ?? uid} »'
            ' — n° ${d['docNumber'] ?? '-'}${reason.isNotEmpty ? ' — motif : $reason' : ''}');
    batch.set(db.collection('notifications').doc(), {
      'sender_uid': currentUserUid, // contrôlé par les règles
      'recipient_uid': uid,
      'user_uid': uid,
      'title': accept ? '✅ Compte vérifié' : '❌ Compte non validé',
      'message': accept
          ? 'Votre compte Allô Docteur est vérifié : tous les accès professionnels sont ouverts.'
          : 'Votre compte n\'a pas été validé. Motif : $reason',
      'type': 'system',
      'is_read': false,
      'created_at': Timestamp.now(),
    });
    try {
      await batch.commit();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(accept ? 'Compte validé ✓' : 'Compte refusé'),
          backgroundColor: accept ? _teal : Colors.red,
        ));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur : $e'), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('verification_status', isEqualTo: 'pending')
          .snapshots(),
      builder: (context, snap) {
        if (snap.hasError) return _empty('Erreur : ${snap.error}', Icons.error_outline);
        if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: _teal));
        final docs = snap.data!.docs;
        if (docs.isEmpty) return _empty('Aucun compte en attente de vérification', Icons.verified_outlined);
        return ListView3D.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, i) {
            final d = docs[i].data();
            final role = (d['role'] ?? d['userCategory'] ?? '').toString();
            final name = (d['name'] ?? d['display_name'] ?? d['displayName'] ?? d['email'] ?? '').toString();
            return _card(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(role == 'clinique' ? Icons.local_hospital_rounded : role == 'pharmacie' ? Icons.local_pharmacy_rounded : role == 'livreur' ? Icons.delivery_dining_rounded : Icons.medical_services_rounded, color: _teal),
                  const SizedBox(width: 8),
                  Expanded(child: Text(name, style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700, color: _ink))),
                  Text(role == 'clinique' ? 'Établissement' : role == 'pharmacie' ? 'Pharmacie' : role == 'livreur' ? 'Livreur' : 'Médecin',
                      style: GoogleFonts.outfit(fontSize: 12, color: _muted)),
                ]),
                const SizedBox(height: 8),
                Text('N° d\'Ordre / agrément : ${d['docNumber'] ?? '—'}', style: GoogleFonts.outfit(fontSize: 13, color: _ink)),
                if ((d['specialty'] ?? '').toString().isNotEmpty)
                  Text('Spécialité : ${d['specialty']}', style: GoogleFonts.outfit(fontSize: 13, color: _ink)),
                Text('Contact : ${d['email'] ?? ''} ${d['phone'] ?? ''}', style: GoogleFonts.outfit(fontSize: 12, color: _muted)),
                if ((d['workplace'] ?? d['city'] ?? '').toString().isNotEmpty)
                  Text('Lieu : ${d['workplace'] ?? ''} ${d['city'] ?? ''}', style: GoogleFonts.outfit(fontSize: 12, color: _muted)),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(
                    child: OutlinedButton3D(
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                      onPressed: () => _decide(context, docs[i].id, d, false),
                      child: const Text('Refuser'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton3D(
                      style: ElevatedButton.styleFrom(backgroundColor: _teal, foregroundColor: Colors.white),
                      onPressed: () => _decide(context, docs[i].id, d, true),
                      child: const Text('Valider'),
                    ),
                  ),
                ]),
              ]),
            );
          },
        );
      },
    );
  }
}

// ─── Demandes de retrait ───
class _WithdrawalsTab extends StatelessWidget {
  const _WithdrawalsTab();

  Future<void> _decide(BuildContext context, DocumentSnapshot<Map<String, dynamic>> doc, bool pay) async {
    final d = doc.data() ?? {};
    String reason = '';
    if (!pay) {
      final r = await _askReason(context, 'Refuser ce retrait');
      if (r == null) return;
      reason = r;
    }
    final db0 = FirebaseFirestore.instance;
    if (pay) {
      // Jamais de versement au-delà du solde réel de l'établissement.
      final clinicUid = (d['clinic_uid'] ?? '').toString();
      final amount = (d['amount'] as num?)?.toDouble() ?? 0;
      final pharmacyId = (d['pharmacy_id'] ?? '').toString();
      final short = clinicUid.isNotEmpty
          ? await clinicBalance(clinicUid) < amount
          : (pharmacyId.isEmpty || await pharmacyBalance(pharmacyId) < amount);
      if (short) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Solde insuffisant : ce retrait ne peut pas être versé.'), backgroundColor: Colors.red));
        }
        return;
      }
    }
    final logId = db0.collection('admin_logs').doc().id;
    final db = FirebaseFirestore.instance;
    final batch = db.batch();
    batch.update(doc.reference, {
      'status': pay ? 'paid' : 'rejected',
      'admin_log_id': logId,
      'processed_by': currentUserUid,
      'processed_at': FieldValue.serverTimestamp(),
      if (!pay) 'rejection_reason': reason,
    });
    // Lève le verrou : l'établissement peut faire une nouvelle demande.
    final ownerUid = (d['clinic_uid'] ?? d['pharmacy_id'] ?? '').toString();
    if (ownerUid.isNotEmpty) batch.delete(db.collection('withdrawal_locks').doc(ownerUid));
    _log(batch,
        action: pay ? 'retrait_paye' : 'retrait_refuse',
        targetId: doc.id,
        id: logId,
        details: '${d['amount'] ?? 0} FCFA vers ${d['operator'] ?? ''} ${d['phone'] ?? ''}'
            '${reason.isNotEmpty ? ' — motif : $reason' : ''}');
    final owner = (d['clinic_uid'] ?? d['pharmacy_id'] ?? '').toString();
    if (owner.isNotEmpty) {
      batch.set(db.collection('notifications').doc(), {
      'sender_uid': currentUserUid, // contrôlé par les règles
        'recipient_uid': owner,
        'user_uid': owner,
        'title': pay ? '💸 Retrait effectué' : '❌ Retrait refusé',
        'message': pay
            ? 'Votre retrait de ${d['amount'] ?? 0} FCFA a été versé.'
            : 'Votre retrait de ${d['amount'] ?? 0} FCFA a été refusé. Motif : $reason',
        'type': 'system',
        'is_read': false,
        'created_at': Timestamp.now(),
      });
    }
    try {
      await batch.commit();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur : $e'), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('withdrawals').where('status', isEqualTo: 'pending').snapshots(),
      builder: (context, snap) {
        if (snap.hasError) return _empty('Erreur : ${snap.error}', Icons.error_outline);
        if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: _teal));
        final docs = snap.data!.docs;
        if (docs.isEmpty) return _empty('Aucune demande de retrait en attente', Icons.account_balance_wallet_outlined);
        return ListView3D.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, i) {
            final d = docs[i].data();
            return _card(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${d['amount'] ?? 0} FCFA',
                    style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w800, color: _ink)),
                Text('${d['operator'] ?? ''} — ${d['phone'] ?? ''}', style: GoogleFonts.outfit(fontSize: 13, color: _ink)),
                Text('Demandé le ${_date(d['created_at'])}', style: GoogleFonts.outfit(fontSize: 12, color: _muted)),
                _BalanceLine(clinicUid: (d['clinic_uid'] ?? '').toString(), pharmacyId: (d['pharmacy_id'] ?? '').toString(), requested: (d['amount'] as num?)?.toDouble() ?? 0),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(
                    child: OutlinedButton3D(
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                      onPressed: () => _decide(context, docs[i], false),
                      child: const Text('Refuser'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton3D(
                      style: ElevatedButton.styleFrom(backgroundColor: _teal, foregroundColor: Colors.white),
                      onPressed: () => _decide(context, docs[i], true),
                      child: const Text('Marquer versé'),
                    ),
                  ),
                ]),
              ]),
            );
          },
        );
      },
    );
  }
}

// ─── Journal des actions d'administration ───
class _LogTab extends StatelessWidget {
  const _LogTab();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('admin_logs')
          .orderBy('created_at', descending: true)
          .limit(200)
          .snapshots(),
      builder: (context, snap) {
        if (snap.hasError) return _empty('Erreur : ${snap.error}', Icons.error_outline);
        if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: _teal));
        final docs = snap.data!.docs;
        if (docs.isEmpty) return _empty('Aucune action enregistrée', Icons.history_rounded);
        return ListView3D.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, i) {
            final d = docs[i].data();
            return _card(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text((d['action'] ?? '').toString().replaceAll('_', ' '),
                    style: GoogleFonts.outfit(fontWeight: FontWeight.w700, color: _ink)),
                Text((d['details'] ?? '').toString(), style: GoogleFonts.outfit(fontSize: 13, color: _ink)),
                Text('${d['actor_name'] ?? ''} — ${_date(d['created_at'])}',
                    style: GoogleFonts.outfit(fontSize: 12, color: _muted)),
              ]),
            );
          },
        );
      },
    );
  }
}

/// Solde de l'établissement : recettes des rendez-vous terminés moins les retraits versés ou en cours.
class _BalanceLine extends StatelessWidget {
  const _BalanceLine({required this.clinicUid, required this.pharmacyId, required this.requested});
  final String clinicUid;
  final String pharmacyId;
  final double requested;

  Future<double> _balance() => clinicUid.isNotEmpty ? clinicBalance(clinicUid) : pharmacyBalance(pharmacyId);

  @override
  Widget build(BuildContext context) {
    if (clinicUid.isEmpty && pharmacyId.isEmpty) return const SizedBox.shrink();
    return FutureBuilder<double>(
      future: _balance(),
      builder: (context, snap) {
        if (snap.hasError) {
          return Text('Solde indisponible : ${snap.error}', style: GoogleFonts.outfit(fontSize: 12, color: Colors.red));
        }
        if (!snap.hasData) return Text('Calcul du solde…', style: GoogleFonts.outfit(fontSize: 12, color: _muted));
        final ok = snap.data! >= requested;
        return Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            '${pharmacyId.isNotEmpty ? 'Pharmacie — ventes Mobile Money déclarées, à vérifier. ' : ''}Solde disponible : ${snap.data!.toStringAsFixed(0)} FCFA${ok ? '' : ' — INSUFFISANT pour ce retrait'}',
            style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w700, color: ok ? _teal : Colors.red),
          ),
        );
      },
    );
  }
}

/// Solde d'un établissement : recettes des rendez-vous terminés moins les retraits déjà versés.
Future<double> clinicBalance(String clinicUid) async {
  final db = FirebaseFirestore.instance;
  double recettes = 0, retraits = 0;
  final appts = await db.collection('appointments').where('clinic_uid', isEqualTo: clinicUid).get();
  for (final a in appts.docs) {
    if ((a.data()['status'] ?? '') == 'completed') recettes += (a.data()['amount_paid'] as num?)?.toDouble() ?? 0;
  }
  final ws = await db.collection('withdrawals').where('clinic_uid', isEqualTo: clinicUid).get();
  for (final w in ws.docs) {
    final s = (w.data()['status'] ?? '').toString();
    if (s == 'paid' || s == 'approved' || s == 'completed') retraits += (w.data()['amount'] as num?)?.toDouble() ?? 0;
  }
  return recettes - retraits;
}

// ─── Comptes : suspendre / réactiver ───
class _AccountsTab extends StatefulWidget {
  const _AccountsTab();
  @override
  State<_AccountsTab> createState() => _AccountsTabState();
}

class _AccountsTabState extends State<_AccountsTab> {
  final _ctrl = TextEditingController();
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _results = [];
  bool _searching = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final q = _ctrl.text.trim().toLowerCase();
    if (q.isEmpty) return;
    setState(() => _searching = true);
    final db = FirebaseFirestore.instance.collection('users');
    final seen = <String>{};
    final out = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
    for (final field in ['email', 'display_name', 'name']) {
      try {
        final s = await db.where(field, isGreaterThanOrEqualTo: q).where(field, isLessThan: '$q\uf8ff').limit(20).get();
        for (final d in s.docs) {
          if (seen.add(d.id)) out.add(d);
        }
      } catch (_) {}
    }
    try {
      final byId = await db.doc(_ctrl.text.trim()).get();
      if (byId.exists && seen.add(byId.id)) {
        final s = await db.where(FieldPath.documentId, isEqualTo: byId.id).get();
        out.addAll(s.docs);
      }
    } catch (_) {}
    if (mounted) setState(() { _results = out; _searching = false; });
  }

  Future<void> _toggle(QueryDocumentSnapshot<Map<String, dynamic>> doc, bool suspend) async {
    String reason = '';
    if (suspend) {
      final r = await _askReason(context, 'Suspendre ce compte');
      if (r == null) return;
      reason = r;
    }
    if (doc.id == currentUserUid) return;
    final db = FirebaseFirestore.instance;
    final batch = db.batch();
    final logId = db.collection('admin_logs').doc().id;
    batch.update(doc.reference, {
      'suspended': suspend,
      'suspension_reason': suspend ? reason : '',
      'suspended_at': suspend ? FieldValue.serverTimestamp() : null,
      'admin_log_id': logId,
    });
    final d = doc.data();
    _log(batch,
        id: logId,
        action: suspend ? 'compte_suspendu' : 'compte_reactive',
        targetId: doc.id,
        details: '${d['role'] ?? ''} « ${d['display_name'] ?? d['name'] ?? d['email'] ?? doc.id} »'
            '${reason.isNotEmpty ? ' — motif : $reason' : ''}');
    try {
      await batch.commit();
      await _search();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur : $e'), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          Expanded(
            child: Field3D(child: TextField(
              controller: _ctrl,
              onSubmitted: (_) => _search(),
              decoration: const InputDecoration(
                labelText: 'Adresse e-mail, nom ou identifiant',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.search),
              ),
            )),
          ),
          const SizedBox(width: 8),
          ElevatedButton3D(onPressed: _searching ? null : _search, child: const Text('Chercher')),
        ]),
      ),
      Expanded(
        child: _results.isEmpty
            ? _empty(_searching ? 'Recherche…' : 'Cherchez un compte à suspendre ou réactiver', Icons.manage_accounts_outlined)
            : ListView3D.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _results.length,
                itemBuilder: (context, i) {
                  final doc = _results[i];
                  final d = doc.data();
                  final suspended = d['suspended'] == true;
                  return _card(
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text((d['display_name'] ?? d['name'] ?? d['email'] ?? doc.id).toString(),
                              style: GoogleFonts.outfit(fontWeight: FontWeight.w700, color: _ink)),
                          Text('${d['role'] ?? ''} — ${d['email'] ?? ''}', style: GoogleFonts.outfit(fontSize: 12, color: _muted)),
                          if (suspended)
                            Text('Suspendu : ${d['suspension_reason'] ?? ''}',
                                style: GoogleFonts.outfit(fontSize: 12, color: Colors.red)),
                        ]),
                      ),
                      if (doc.id != currentUserUid)
                        suspended
                            ? ElevatedButton3D(onPressed: () => _toggle(doc, false), child: const Text('Réactiver'))
                            : OutlinedButton3D(
                                style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                                onPressed: () => _toggle(doc, true),
                                child: const Text('Suspendre'),
                              ),
                    ]),
                  );
                },
              ),
      ),
    ]);
  }
}
