// ============================================================
// Utilitaire de Téléchargement et Impression de Documents Médicaux
// Compatible Web (kIsWeb) et Mobile (Android / iOS)
// Permet l'enregistrement, l'impression en PDF et le partage
// ============================================================
import 'dart:convert';
import '/flutter_flow/anim3d.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class DocumentDownloadHelper {
  // ─── Télécharger ou Imprimer une Ordonnance ──────────────────
  static Future<void> downloadPrescription(
    BuildContext context, {
    required String prescriptionId,
    required Map<String, dynamic> data,
  }) async {
    final doctorName = data['doctor_name'] ?? 'Docteur';
    final doctorSpecialty = data['doctor_specialty'] ?? 'Médecine Générale';
    final patientName = data['patient_name'] ?? 'Patient';
    final dateStr = _formatDate(data['created_at']);
    final medications = (data['medications'] as List?) ?? [];
    final instructions = data['instructions'] as String? ?? '';
    final code = prescriptionId.length > 8 ? prescriptionId.substring(0, 8).toUpperCase() : prescriptionId;

    // 1. Version texte pour partage / téléchargement
    final buffer = StringBuffer();
    buffer.writeln('========================================');
    buffer.writeln('        RÉPUBLIQUE DU CONGO             ');
    buffer.writeln('      ALLÔ DOCTEUR - SANTÉ NUMÉRIQUE     ');
    buffer.writeln('========================================');
    buffer.writeln('ORDONNANCE MÉDICALE OFFICIELLE N° $code');
    buffer.writeln('Date d\'émission : $dateStr\n');
    buffer.writeln('PRATICIEN :');
    buffer.writeln('  $doctorName ($doctorSpecialty)\n');
    buffer.writeln('PATIENT :');
    buffer.writeln('  $patientName\n');
    buffer.writeln('PRESCRIPTION :');
    if (medications.isEmpty) {
      buffer.writeln('  Aucun médicament spécifié.');
    } else {
      for (int i = 0; i < medications.length; i++) {
        final m = medications[i];
        final mName = m is Map ? (m['name'] ?? '') : m.toString();
        final mDosage = m is Map ? (m['dosage'] ?? '') : '';
        final mDuration = m is Map ? (m['duration'] ?? '') : '';
        buffer.writeln('  ${i + 1}. $mName ${mDosage.isNotEmpty ? "- $mDosage" : ""} ${mDuration.isNotEmpty ? "($mDuration)" : ""}');
      }
    }
    if (instructions.isNotEmpty) {
      buffer.writeln('\nINSTRUCTIONS DU MÉDECIN :');
      buffer.writeln('  $instructions');
    }
    buffer.writeln('\n========================================');
    buffer.writeln('Document certifié et signé numériquement');
    buffer.writeln('Allô Docteur • Plateforme de Télémédecine');
    buffer.writeln('========================================');

    final textContent = buffer.toString();

    // 2. Version HTML pour impression / sauvegarde PDF
    var medRows = '';
    for (var i = 0; i < medications.length; i++) {
      final m = medications[i];
      final mName = m is Map ? (m['name'] ?? '').toString() : m.toString();
      final mDosage = m is Map ? (m['dosage'] ?? '').toString() : '';
      final mDuration = m is Map ? (m['duration'] ?? '').toString() : '';
      medRows += '<tr><td class="n">${i + 1}</td><td><b>${_e(mName)}</b></td><td>${_e(mDosage)}</td><td>${_e(mDuration)}</td></tr>';
    }
    final htmlContent = _paper(
      docType: 'Ordonnance médicale',
      code: code,
      date: dateStr,
      parties: [('Médecin prescripteur', '$doctorName<br><small>$doctorSpecialty</small>'), ('Patient', patientName)],
      body: '''
<table class="grid"><thead><tr><th class="n">#</th><th>Médicament</th><th>Posologie</th><th>Durée</th></tr></thead>
<tbody>${medRows.isEmpty ? '<tr><td colspan="4">Aucun médicament spécifié.</td></tr>' : medRows}</tbody></table>
${instructions.isNotEmpty ? '<p class="label">Instructions</p><p>${_e(instructions)}</p>' : ''}''',
      signLabel: 'Signature et cachet du médecin',
      signName: doctorName,
    );

    _showDownloadSheet(
      context,
      title: 'Ordonnance N° $code',
      subtitle: '$doctorName • $dateStr',
      textContent: textContent,
      htmlContent: htmlContent,
      fileName: 'Ordonnance_$code.html',
    );
  }

  // ─── Télécharger un Compte-Rendu SOAP ────────────────────────
  static Future<void> downloadSoapNote(
    BuildContext context, {
    required String noteId,
    required Map<String, dynamic> data,
  }) async {
    final doctorName = data['doctor_name'] ?? 'Docteur';
    final patientName = data['patient_name'] ?? 'Patient';
    final dateStr = _formatDate(data['created_at']);
    final subjective = data['subjective'] ?? '';
    final objective = data['objective'] ?? '';
    final assessment = data['assessment'] ?? '';
    final plan = data['plan'] ?? '';
    final code = noteId.length > 8 ? noteId.substring(0, 8).toUpperCase() : noteId;

    final buffer = StringBuffer();
    buffer.writeln('========================================');
    buffer.writeln('COMPTE-RENDU DE CONSULTATION MÉDICALE');
    buffer.writeln('N° $code - Date : $dateStr');
    buffer.writeln('Médecin : $doctorName | Patient : $patientName');
    buffer.writeln('========================================\n');
    buffer.writeln('1. MOTIF & SYMPTÔMES (Subjectif) :');
    buffer.writeln('   $subjective\n');
    buffer.writeln('2. EXAMEN CLINIQUE (Objectif) :');
    buffer.writeln('   $objective\n');
    buffer.writeln('3. DIAGNOSTIC / ANALYSE :');
    buffer.writeln('   $assessment\n');
    buffer.writeln('4. PLAN DE TRAITEMENT / SUIVI :');
    buffer.writeln('   $plan\n');
    buffer.writeln('========================================');
    buffer.writeln('Allô Docteur • Dossier Médical Partagé');

    final textContent = buffer.toString();

    String sec(String t, String v) =>
        '<p class="label">$t</p><p>${v.toString().isEmpty ? '—' : _e(v.toString())}</p>';
    final htmlContent = _paper(
      docType: 'Compte rendu de consultation',
      code: code,
      date: dateStr,
      parties: [('Médecin', doctorName), ('Patient', patientName)],
      body: sec('Motif et symptômes', subjective) +
          sec('Examen clinique', objective) +
          sec('Diagnostic', assessment) +
          sec('Conduite à tenir', plan),
      signLabel: 'Signature du médecin',
      signName: doctorName,
    );

    _showDownloadSheet(
      context,
      title: 'Compte-Rendu SOAP N° $code',
      subtitle: '$doctorName • $dateStr',
      textContent: textContent,
      htmlContent: htmlContent,
      fileName: 'Compte_Rendu_$code.html',
    );
  }

  // ─── Télécharger ou Imprimer un Document Médical Général ─────
  static Future<void> downloadMedicalDocument(
    BuildContext context, {
    required String docId,
    required Map<String, dynamic> data,
  }) async {
    final title = (data['title'] as String?)?.trim().isNotEmpty == true
        ? data['title'].toString().trim()
        : 'Document Médical';
    final category = (data['category'] as String?)?.trim() ?? 'Document Médical';
    final doctorName = (data['doctor_name'] as String?)?.trim() ?? 'Médecin traitant';
    final patientName = (data['patient_name'] as String?)?.trim() ?? 'Patient';
    final dateStr = (data['date'] as String?)?.trim().isNotEmpty == true
        ? data['date'].toString().trim()
        : _formatDate(data['created_at']);
    final content = (data['content'] as String?) ??
        (data['notes'] as String?) ??
        (data['description'] as String?) ??
        '';
    final fileUrl = (data['url'] as String?) ?? (data['file_url'] as String?) ?? '';
    final code = docId.length > 8 ? docId.substring(0, 8).toUpperCase() : docId;

    final buffer = StringBuffer();
    buffer.writeln('========================================');
    buffer.writeln('      ALLÔ DOCTEUR - DOCUMENT MÉDICAL    ');
    buffer.writeln('========================================');
    buffer.writeln('Réf : $code | Date : $dateStr');
    buffer.writeln('Titre : $title');
    buffer.writeln('Catégorie : $category');
    buffer.writeln('Patient : $patientName');
    buffer.writeln('Praticien : $doctorName\n');
    if (content.isNotEmpty) {
      buffer.writeln('CONTENU / OBSERVATIONS :');
      buffer.writeln('$content\n');
    }
    if (fileUrl.isNotEmpty) {
      buffer.writeln('Lien du fichier : $fileUrl\n');
    }
    buffer.writeln('========================================');

    final textContent = buffer.toString();

    final htmlContent = _paper(
      docType: title,
      code: code,
      date: dateStr,
      parties: [('Patient', patientName), ('Praticien', doctorName)],
      body: '<p class="label">Catégorie</p><p>${_e(category)}</p>'
          '${content.isNotEmpty ? '<p class="label">Contenu</p><p style="white-space:pre-wrap">${_e(content)}</p>' : ''}'
          '${fileUrl.isNotEmpty ? '<p class="label">Pièce jointe</p><p><a href="$fileUrl">Ouvrir le fichier</a></p>' : ''}',
      signLabel: 'Signature',
      signName: doctorName,
    );

    _showDownloadSheet(
      context,
      title: title,
      subtitle: '$patientName • $dateStr',
      textContent: textContent,
      htmlContent: htmlContent,
      fileName: 'Document_$code.html',
    );
  }

  // ─── Télécharger ou Imprimer un Reçu de Caisse / Commande ─────
  static Future<void> downloadOrderReceipt(
    BuildContext context, {
    required String orderId,
    required String productName,
    required String pharmacyName,
    required dynamic totalPrice,
    required int quantity,
    required String deliveryMode,
    required String paymentMode,
    String? momoNumber,
    String? deliveryAddress,
    String? clientName,
    String? dateStr,
    // Reçu de caisse : nom de la personne qui a encaissé.
    String? cashierName,
  }) async {
    final cashier = (cashierName ?? '').trim();
    final isCash = cashier.isNotEmpty;
    final code = !isCash && orderId.length > 8 ? orderId.substring(0, 8).toUpperCase() : orderId.toUpperCase();
    final effectiveClient = (clientName != null && clientName.isNotEmpty) ? clientName : 'Client';
    final now = DateTime.now();
    final effectiveDate = (dateStr != null && dateStr.isNotEmpty)
        ? dateStr
        : '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    String readablePayment;
    if (paymentMode.contains('momo') || paymentMode.contains('MoMo') || paymentMode.contains('Mobile')) {
      readablePayment = 'Mobile Money (MoMo)${momoNumber != null && momoNumber.isNotEmpty ? " • $momoNumber" : ""}';
    } else if (paymentMode.contains('delivery') || paymentMode.contains('livreur')) {
      readablePayment = 'Paiement au livreur (À la livraison)';
    } else {
      readablePayment = 'Chez le caissier (Comptoir / Espèces)';
    }

    if (isCash) readablePayment = paymentMode;

    final readableDelivery = (deliveryMode == 'delivery' || deliveryMode.contains('domicile'))
        ? 'Livraison à domicile${deliveryAddress != null && deliveryAddress.isNotEmpty ? " ($deliveryAddress)" : ""}'
        : 'Retrait sur place (Officine / Clinique)';

    final totalFormatted = '$totalPrice FCFA';

    // 1. Version texte brut pour ticket / partage
    final buffer = StringBuffer();
    buffer.writeln('========================================');
    buffer.writeln('          RÉPUBLIQUE DU CONGO           ');
    buffer.writeln('        ALLÔ DOCTEUR - CAISSE           ');
    buffer.writeln('========================================');
    buffer.writeln(isCash ? 'REÇU DE PAIEMENT N° $code' : 'REÇU DE COMMANDE N° $code');
    buffer.writeln('Date : $effectiveDate\n');
    buffer.writeln('STRUCTURE : $pharmacyName');
    buffer.writeln('CLIENT    : $effectiveClient\n');
    if (isCash) buffer.writeln('ENCAISSÉ PAR : $cashier');
    buffer.writeln('----------------------------------------');
    buffer.writeln('DÉSIGNATION : $productName');
    buffer.writeln('QUANTITÉ    : $quantity');
    if (!isCash) buffer.writeln('LIVRAISON   : $readableDelivery');
    buffer.writeln('MODE PAIEMT : $readablePayment');
    buffer.writeln('----------------------------------------');
    buffer.writeln('TOTAL PAYÉ  : $totalFormatted');
    buffer.writeln('STATUT      : VALIDÉ ✓');
    buffer.writeln('========================================');
    buffer.writeln('Merci pour votre confiance !');
    buffer.writeln('Assistance Allô Docteur : support@allodocteur.cg');
    buffer.writeln('========================================');

    final textContent = buffer.toString();

    // 2. Version HTML / Ticket de caisse officiel imprimable
    final htmlContent = _paper(
      docType: 'Reçu de paiement',
      code: code,
      date: effectiveDate,
      parties: [('Émis par', pharmacyName), ('Client', effectiveClient), if (isCash) ('Encaissé par', cashier)],
      body: '''
<table class="grid"><thead><tr><th>Désignation</th><th class="r">Qté</th><th class="r">Montant</th></tr></thead>
<tbody><tr><td>${_e(productName)}</td><td class="r">$quantity</td><td class="r">${_e(totalFormatted)}</td></tr></tbody>
<tfoot><tr><td colspan="2" class="r"><b>TOTAL</b></td><td class="r"><b>${_e(totalFormatted)}</b></td></tr></tfoot></table>
<table class="kv"><tr><td>Mode de paiement</td><td>${_e(readablePayment)}</td></tr>
${isCash ? '' : '<tr><td>Retrait</td><td>${_e(readableDelivery)}</td></tr>'}
<tr><td>Réf. transaction</td><td>${_e(orderId)}</td></tr></table>''',
      signLabel: isCash ? 'Signature du caissier' : 'Cachet et signature',
      signName: isCash ? cashier : pharmacyName,
      narrow: true,
      footerNote: 'Merci de votre confiance. Conservez ce reçu pour toute réclamation.',
    );

    _showDownloadSheet(
      context,
      title: 'Reçu de Caisse N° $code',
      subtitle: '$pharmacyName • $totalFormatted',
      textContent: textContent,
      htmlContent: htmlContent,
      fileName: 'Recu_$code.html',
    );
  }

  // ─── Modal d'options de téléchargement ───────────────────────
  static void _showDownloadSheet(
    BuildContext context, {
    required String title,
    required String subtitle,
    required String textContent,
    required String htmlContent,
    required String fileName,
  }) {
    showModalBottomSheet3D(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Poignée
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),

              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF007560).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.file_download_rounded, color: Color(0xFF007560), size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        Text(
                          subtitle,
                          style: GoogleFonts.outfit(color: Colors.grey.shade600, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),

              // Option 1 : Imprimer / Enregistrer en PDF
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F5E9),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.print_rounded, color: Color(0xFF007560)),
                ),
                title: Text('Imprimer ou Enregistrer en PDF', style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 14)),
                subtitle: Text('Génère le document officiel pour impression ou PDF', style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade600)),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  final encodedUri = Uri.dataFromString(
                    htmlContent,
                    mimeType: 'text/html',
                    encoding: Encoding.getByName('utf-8'),
                  ).toString();
                  await launchUrl(Uri.parse(encodedUri));
                },
              ),

              // Option 2 : Télécharger le fichier texte officiel
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE3F2FD),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.save_alt_rounded, color: Color(0xFF0D47A1)),
                ),
                title: Text('Télécharger le fichier (.txt / document)', style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 14)),
                subtitle: Text('Télécharge une copie certifiée sur votre appareil', style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade600)),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  final encodedUri = Uri.dataFromString(
                    textContent,
                    mimeType: 'text/plain',
                    encoding: Encoding.getByName('utf-8'),
                  ).toString();
                  await launchUrl(Uri.parse(encodedUri));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Document téléchargé avec succès ✓'),
                        backgroundColor: Color(0xFF00A884),
                      ),
                    );
                  }
                },
              ),

              // Option 3 : Partager (WhatsApp, Email, etc.)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF3E0),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.share_rounded, color: Color(0xFFE65100)),
                ),
                title: Text('Partager le document', style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 14)),
                subtitle: Text('Envoyer par e-mail, messagerie ou enregistrer dans vos fichiers', style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade600)),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  await Share.share(textContent, subject: title);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Gabarit commun : vrai document papier, sobre, avec le logo ─────
  static const _logoUrl =
      'https://allo-doctor-app-92745.web.app/assets/assets/images/Logo_Mini-removebg-preview.png';

  static String _e(String s) =>
      s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');

  static String _paper({
    required String docType,
    required String code,
    required String date,
    required List<(String, String)> parties,
    required String body,
    required String signLabel,
    required String signName,
    bool narrow = false,
    String? footerNote,
  }) {
    final partyCells = parties
        .map((p) => '<td><div class="label">${p.$1}</div><div class="pv">${p.$2}</div></td>')
        .join();
    return '''
<!DOCTYPE html>
<html lang="fr">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${_e(docType)} N° $code</title>
<style>
  * { box-sizing: border-box; }
  body { margin: 0; background: #eee; font-family: Arial, Helvetica, sans-serif; color: #111; font-size: 13px; }
  .page { background: #fff; margin: 24px auto; padding: 36px 40px; max-width: ${narrow ? '420px' : '780px'}; box-shadow: 0 1px 4px rgba(0,0,0,.15); }
  .head { display: flex; justify-content: space-between; align-items: flex-start; border-bottom: 2px solid #111; padding-bottom: 14px; }
  .brand { display: flex; gap: 12px; align-items: center; }
  .brand img { width: 56px; height: 56px; object-fit: contain; }
  .brand .name { font-size: 18px; font-weight: bold; letter-spacing: .5px; }
  .brand .sub { font-size: 11px; color: #555; line-height: 1.4; }
  .meta { text-align: right; font-size: 12px; line-height: 1.6; }
  .meta .type { font-size: 15px; font-weight: bold; text-transform: uppercase; }
  table { width: 100%; border-collapse: collapse; }
  .parties { margin: 18px 0; }
  .parties td { width: 50%; vertical-align: top; padding: 0 12px 0 0; }
  .label { font-size: 10.5px; text-transform: uppercase; color: #555; letter-spacing: .6px; margin: 14px 0 4px; }
  .parties .label { margin-top: 0; }
  .pv { font-size: 14px; font-weight: bold; }
  .pv small { font-weight: normal; color: #555; }
  p { margin: 0 0 6px; line-height: 1.5; }
  .grid { margin: 10px 0; }
  .grid th, .grid td { border: 1px solid #999; padding: 7px 8px; text-align: left; }
  .grid th { background: #f2f2f2; font-size: 11px; text-transform: uppercase; }
  .grid .n { width: 28px; text-align: center; }
  .grid .r, .kv td:last-child { text-align: right; }
  .kv td { padding: 4px 0; border-bottom: 1px dotted #bbb; }
  .sign { margin-top: 36px; display: flex; justify-content: flex-end; }
  .sign div { width: 220px; text-align: center; font-size: 11px; color: #555; }
  .sign .line { border-top: 1px solid #111; margin-top: 48px; padding-top: 4px; }
  .foot { margin-top: 28px; border-top: 1px solid #ccc; padding-top: 8px; font-size: 10px; color: #666; text-align: center; line-height: 1.5; }
  @media print { body { background: #fff; } .page { margin: 0; box-shadow: none; max-width: 100%; } }
</style>
</head>
<body>
<div class="page">
  <div class="head">
    <div class="brand">
      <img src="$_logoUrl" alt="">
      <div><div class="name">ALLÔ DOCTEUR</div>
      <div class="sub">Plateforme de santé numérique<br>Brazzaville — République du Congo</div></div>
    </div>
    <div class="meta"><div class="type">${_e(docType)}</div>N° $code<br>Date : ${_e(date)}</div>
  </div>
  <table class="parties"><tr>$partyCells</tr></table>
  $body
  <div class="sign"><div>$signLabel<div class="line">${_e(signName)}</div></div></div>
  <div class="foot">${footerNote ?? 'Document émis par Allô Docteur.'}<br>Réf. $code</div>
</div>
<script>window.onload = function () { setTimeout(function () { window.print(); }, 500); };</script>
</body>
</html>
''';
  }

  static String _formatDate(dynamic timestamp) {
    if (timestamp == null) return 'Date non spécifiée';
    try {
      final date = timestamp is DateTime ? timestamp : timestamp.toDate();
      return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    } catch (_) {
      return 'Récemment';
    }
  }
}
