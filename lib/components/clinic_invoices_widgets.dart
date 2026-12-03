import 'package:cloud_firestore/cloud_firestore.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '/auth/firebase_auth/auth_util.dart';
import '/backend/clinic_billing_service.dart';
import '/components/document_download_helper.dart';

const _teal = Color(0xFF007560);
final _fcfa = NumberFormat.decimalPattern('fr');

String formatFcfa(num v) => '${_fcfa.format(v)} F CFA';

String _actorName() => currentUserDisplayName.isNotEmpty ? currentUserDisplayName : 'Soignant';

/// Un service de soins émet une facture pour un patient ; elle part à la Caisse.
Future<void> showIssueInvoiceDialog(
  BuildContext context, {
  required String clinicId,
  required String clinicName,
  required String serviceId,
  required String serviceName,
  required String episodeId,
  required String patientUid,
  required String patientName,
}) async {
  final lines = <({TextEditingController label, TextEditingController amount})>[
    (label: TextEditingController(), amount: TextEditingController()),
  ];
  String? error;

  int total() => lines.fold(0, (acc, l) => acc + (int.tryParse(l.amount.text.trim()) ?? 0));

  final ok = await showDialog3D<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDlg) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text3D(child: Text('Facture — $patientName', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16))),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Service : $serviceName', style: GoogleFonts.outfit(fontSize: 12.5, color: Colors.grey.shade700)),
                const SizedBox(height: 10),
                ...lines.asMap().entries.map((e) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: Field3D(child: TextField(
                              controller: e.value.label,
                              decoration: const InputDecoration(labelText: 'Acte / prestation', isDense: true),
                            )),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 2,
                            child: Field3D(child: TextField(
                              controller: e.value.amount,
                              keyboardType: TextInputType.number,
                              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                              decoration: const InputDecoration(labelText: 'Montant', suffixText: 'F', isDense: true),
                              onChanged: (_) => setDlg(() {}),
                            )),
                          ),
                          if (lines.length > 1)
                            IconButton3D(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () => setDlg(() => lines.removeAt(e.key)),
                            ),
                        ],
                      ),
                    )),
                TextButton3D.icon(
                  onPressed: () => setDlg(() => lines.add((label: TextEditingController(), amount: TextEditingController()))),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Ajouter une ligne'),
                ),
                const Divider(),
                Text('Total : ${formatFcfa(total())}',
                    style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 15, color: _teal)),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(error!, style: TextStyle(color: Colors.red.shade700, fontSize: 12.5)),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton3D(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          ElevatedButton3D(
            style: ElevatedButton.styleFrom(backgroundColor: _teal, foregroundColor: Colors.white),
            onPressed: () {
              final valid = lines.every((l) => l.label.text.trim().isNotEmpty && (int.tryParse(l.amount.text) ?? 0) > 0);
              if (!valid) {
                setDlg(() => error = 'Chaque ligne doit avoir un libellé et un montant.');
                return;
              }
              Navigator.pop(ctx, true);
            },
            child: const Text('Envoyer à la caisse'),
          ),
        ],
      ),
    ),
  );
  if (ok != true || !context.mounted) return;

  try {
    await ClinicBillingService.issueInvoice(
      clinicId: clinicId,
      clinicName: clinicName,
      serviceId: serviceId,
      serviceName: serviceName,
      episodeId: episodeId,
      patientUid: patientUid,
      patientName: patientName,
      items: lines
          .map((l) => {'label': l.label.text.trim(), 'amount': int.parse(l.amount.text.trim())})
          .toList(),
      actorUid: currentUserUid,
      actorName: _actorName(),
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Facture de ${formatFcfa(total())} envoyée à la caisse.'),
        backgroundColor: _teal,
      ));
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Erreur : $e'),
        backgroundColor: Colors.red.shade700,
      ));
    }
  }
}

/// Reçu d'une facture payée (caisse et patient), avec le nom de la personne qui a encaissé.
Future<void> showClinicReceipt(BuildContext context, Map<String, dynamic> d) {
  final items = ((d['items'] as List?) ?? [])
      .whereType<Map>()
      .map((i) => '${i['label']} (${i['amount']} F)')
      .join(', ');
  final paid = (d['paid_at'] as Timestamp?)?.toDate();
  return DocumentDownloadHelper.downloadOrderReceipt(
    context,
    orderId: (d['ticket_id'] ?? 'RECU').toString(),
    productName: items.isEmpty ? 'Facture ${d['from_service_name'] ?? ''}' : items,
    pharmacyName: (d['clinic_name'] ?? 'Établissement').toString(),
    totalPrice: d['total'] ?? 0,
    quantity: 1,
    deliveryMode: 'Sur place',
    paymentMode: (d['payment_method'] ?? 'Espèces').toString(),
    clientName: (d['patient_name'] ?? 'Patient').toString(),
    dateStr: paid == null ? null : DateFormat('dd/MM/yyyy HH:mm').format(paid),
    cashierName: (d['paid_by_name'] ?? 'Caisse').toString(),
  );
}

/// Vue de la Caisse : factures à encaisser et encaissements du jour.
class CashierInvoicesSection extends StatelessWidget {
  const CashierInvoicesSection({super.key, required this.clinicId});

  final String clinicId;

  Stream<QuerySnapshot<Map<String, dynamic>>> _byStatus(String status) => FirebaseFirestore.instance
      .collection('clinic_invoices')
      .where('clinic_id', isEqualTo: clinicId)
      .where('status', isEqualTo: status)
      .snapshots();

  static List<QueryDocumentSnapshot<Map<String, dynamic>>> _sorted(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> docs, String field) {
    return docs.toList()
      ..sort((a, b) {
        final ta = (a.data()[field] as Timestamp?)?.millisecondsSinceEpoch ?? 0;
        final tb = (b.data()[field] as Timestamp?)?.millisecondsSinceEpoch ?? 0;
        return tb.compareTo(ta);
      });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _byStatus('pending'),
          builder: (context, snap) {
            final docs = _sorted(snap.data?.docs ?? [], 'created_at');
            return _card(
              title: 'Factures à encaisser (${docs.length})',
              icon: Icons.point_of_sale_rounded,
              color: Colors.orange.shade800,
              children: [
                if (!snap.hasData)
                  const Center(child: CircularProgressIndicator())
                else if (docs.isEmpty)
                  Text('Aucune facture en attente.', style: GoogleFonts.outfit(fontSize: 12.5, color: Colors.grey.shade700))
                else
                  ...docs.map((d) => _invoiceTile(context, d, pending: true)),
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _byStatus('paid'),
          builder: (context, snap) {
            final today = DateUtils.dateOnly(DateTime.now());
            final docs = _sorted(snap.data?.docs ?? [], 'paid_at').where((d) {
              final t = (d.data()['paid_at'] as Timestamp?)?.toDate();
              return t != null && DateUtils.dateOnly(t) == today;
            }).toList();
            final sum = docs.fold<num>(0, (acc, d) => acc + ((d.data()['total'] as num?) ?? 0));
            return _card(
              title: 'Encaissé aujourd\'hui : ${formatFcfa(sum)}',
              icon: Icons.task_alt_rounded,
              color: _teal,
              children: [
                if (docs.isEmpty)
                  Text('Aucun encaissement aujourd\'hui.',
                      style: GoogleFonts.outfit(fontSize: 12.5, color: Colors.grey.shade700))
                else
                  ...docs.map((d) => _invoiceTile(context, d, pending: false)),
              ],
            );
          },
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  Widget _card({required String title, required IconData icon, required Color color, required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 6),
            Expanded(
              child: Text(title, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13.5, color: color)),
            ),
          ]),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }

  Widget _invoiceTile(BuildContext context, QueryDocumentSnapshot<Map<String, dynamic>> doc, {required bool pending}) {
    final d = doc.data();
    final items = ((d['items'] as List?) ?? []).whereType<Map>().toList();
    final total = (d['total'] as num?) ?? 0;
    final created = (d['created_at'] as Timestamp?)?.toDate();
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F9FA),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text((d['patient_name'] ?? 'Patient').toString(),
                    style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 14)),
              ),
              Text(formatFcfa(total), style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 14, color: _teal)),
            ],
          ),
          Text(
            'Émise par ${d['from_service_name'] ?? '—'} (${d['created_by_name'] ?? ''})'
            '${created != null ? ' · ${DateFormat('dd/MM HH:mm').format(created)}' : ''}',
            style: GoogleFonts.outfit(fontSize: 11.5, color: Colors.grey.shade700),
          ),
          const SizedBox(height: 4),
          ...items.map((i) => Text('• ${i['label']} — ${formatFcfa((i['amount'] as num?) ?? 0)}',
              style: GoogleFonts.outfit(fontSize: 12))),
          if (pending) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton3D.icon(
                onPressed: () => _collect(context, doc),
                icon: const Icon(Icons.payments_rounded, size: 16),
                label: const Text('Encaisser'),
                style: ElevatedButton.styleFrom(backgroundColor: _teal, foregroundColor: Colors.white),
              ),
            ),
          ] else ...[
            Text('Payée · ${d['payment_method'] ?? ''} · reçu ${d['ticket_id'] ?? ''}',
                style: GoogleFonts.outfit(fontSize: 11.5, color: _teal, fontWeight: FontWeight.w600)),
            Text('Encaissé par ${d['paid_by_name'] ?? '—'}',
                style: GoogleFonts.outfit(fontSize: 11.5, color: Colors.grey.shade700)),
            TextButton.icon(
              onPressed: () => showClinicReceipt(context, d),
              icon: const Icon(Icons.receipt_long_rounded, size: 16, color: _teal),
              label: const Text('Reçu', style: TextStyle(color: _teal)),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _collect(BuildContext context, QueryDocumentSnapshot<Map<String, dynamic>> doc) async {
    final total = (doc.data()['total'] as num?) ?? 0;
    final method = await showDialog3D<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text('Encaisser ${formatFcfa(total)}', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16)),
        children: ClinicBillingService.paymentMethods
            .map((m) => SimpleDialogOption(
                  onPressed: () => Navigator.pop(ctx, m),
                  child: Text(m, style: GoogleFonts.outfit(fontSize: 14)),
                ))
            .toList(),
      ),
    );
    if (method == null || !context.mounted) return;
    try {
      final name = await ClinicBillingService.cashierName(clinicId, currentUserUid, currentUserDisplayName);
      await ClinicBillingService.payInvoice(
        invoiceId: doc.id,
        invoice: doc.data(),
        method: method,
        actorUid: currentUserUid,
        actorName: name,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Paiement de ${formatFcfa(total)} enregistré ($method). '
              '${(doc.data()['patient_uid'] ?? '').toString().isEmpty ? 'Patient sans compte : imprimez son reçu.' : 'Reçu envoyé au patient.'}'),
          backgroundColor: _teal,
        ));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Erreur : $e'),
          backgroundColor: Colors.red.shade700,
        ));
      }
    }
  }
}
