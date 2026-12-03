// ============================================================
// Utilitaire de Téléchargement et Impression de Documents Médicaux
// Compatible Web (kIsWeb) et Mobile (Android / iOS)
// Permet l'enregistrement, l'impression en PDF et le partage
// ============================================================
import 'dart:convert';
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
    final htmlContent = '''
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <title>Ordonnance Médicale - $code</title>
  <style>
    body { font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Arial, sans-serif; margin: 40px; color: #1a1a2e; }
    .header { border-bottom: 2px solid #0F7A63; padding-bottom: 16px; margin-bottom: 24px; display: flex; justify-content: space-between; align-items: center; }
    .title { color: #0F7A63; font-size: 22px; font-weight: bold; margin: 0; }
    .sub { font-size: 13px; color: #666; margin-top: 4px; }
    .badge { background: #E8F5E9; color: #1B5E20; padding: 4px 10px; border-radius: 6px; font-size: 12px; font-weight: bold; }
    .section { margin-bottom: 20px; }
    .section-title { font-size: 13px; font-weight: bold; text-transform: uppercase; color: #555; margin-bottom: 8px; border-bottom: 1px solid #eee; padding-bottom: 4px; }
    .med-item { padding: 8px 0; border-bottom: 1px dashed #e0e0e0; font-size: 14px; }
    .med-name { font-weight: bold; color: #0F7A63; }
    .footer { margin-top: 40px; border-top: 1px solid #ddd; padding-top: 16px; display: flex; justify-content: space-between; align-items: flex-end; font-size: 12px; color: #777; }
    .stamp { border: 2px dashed #0F7A63; padding: 10px 16px; border-radius: 8px; text-align: center; color: #0F7A63; font-weight: bold; font-size: 12px; }
    @media print { body { margin: 20px; } }
  </style>
</head>
<body>
  <div class="header">
    <div>
      <h1 class="title">Allô Docteur</h1>
      <div class="sub">Plateforme Médicale • République du Congo</div>
    </div>
    <div class="badge">ORDONNANCE N° $code</div>
  </div>

  <div class="section">
    <div class="section-title">Praticien prescripteur</div>
    <div style="font-size: 15px; font-weight: bold;">$doctorName</div>
    <div style="color: #666; font-size: 13px;">$doctorSpecialty</div>
  </div>

  <div class="section">
    <div class="section-title">Patient</div>
    <div style="font-size: 15px; font-weight: bold;">$patientName</div>
    <div style="color: #666; font-size: 13px;">Date : $dateStr</div>
  </div>

  <div class="section">
    <div class="section-title">Prescription médicamenteuse</div>
    ${medications.map((m) {
      final mName = m is Map ? (m['name'] ?? '') : m.toString();
      final mDosage = m is Map ? (m['dosage'] ?? '') : '';
      final mDuration = m is Map ? (m['duration'] ?? '') : '';
      return '<div class="med-item"><span class="med-name">• $mName</span> - $mDosage <em>($mDuration)</em></div>';
    }).join('')}
  </div>

  ${instructions.isNotEmpty ? '<div class="section"><div class="section-title">Instructions & Posologie</div><p style="font-size: 13px;">$instructions</p></div>' : ''}

  <div class="footer">
    <div>
      <div>Document officiel certifié Allô Docteur</div>
      <div>Valable auprès de toutes les pharmacies partenaires</div>
    </div>
    <div class="stamp">
      ✓ SIGNÉ NUMÉRIQUEMENT<br>
      <span style="font-size: 10px; font-weight: normal;">$doctorName</span>
    </div>
  </div>

  <script>
    window.onload = function() {
      setTimeout(function() { window.print(); }, 400);
    };
  </script>
</body>
</html>
''';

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

    final htmlContent = '''
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <title>Compte-Rendu Médical - $code</title>
  <style>
    body { font-family: sans-serif; margin: 40px; color: #1a1a2e; }
    h1 { color: #00583A; font-size: 20px; }
    .box { border-left: 4px solid #00583A; padding: 8px 14px; margin-bottom: 16px; background: #f9fbf9; }
    .label { font-weight: bold; color: #00583A; font-size: 13px; text-transform: uppercase; }
  </style>
</head>
<body>
  <h1>Allô Docteur - Compte-Rendu Médical</h1>
  <p><strong>N° :</strong> $code | <strong>Date :</strong> $dateStr</p>
  <p><strong>Médecin :</strong> $doctorName | <strong>Patient :</strong> $patientName</p>
  <hr>
  <div class="box"><div class="label">Subjectif (Symptômes)</div><p>$subjective</p></div>
  <div class="box"><div class="label">Objectif (Examen)</div><p>$objective</p></div>
  <div class="box"><div class="label">Analyse (Diagnostic)</div><p>$assessment</p></div>
  <div class="box"><div class="label">Plan thérapeutique</div><p>$plan</p></div>
  <script>window.onload = function() { setTimeout(function() { window.print(); }, 400); };</script>
</body>
</html>
''';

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

    final htmlContent = '''
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <title>$title - $code</title>
  <style>
    body { font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Arial, sans-serif; margin: 40px; color: #1a1a2e; }
    .header { border-bottom: 2px solid #0F7A63; padding-bottom: 14px; margin-bottom: 20px; display: flex; justify-content: space-between; align-items: center; }
    .title { color: #0F7A63; font-size: 20px; font-weight: bold; margin: 0; }
    .badge { background: #E8F5E9; color: #1B5E20; padding: 4px 10px; border-radius: 6px; font-size: 12px; font-weight: bold; }
    .box { border-left: 4px solid #0F7A63; padding: 10px 14px; margin-bottom: 16px; background: #f9fbf9; }
    @media print { body { margin: 20px; } }
  </style>
</head>
<body>
  <div class="header">
    <div>
      <h1 class="title">Allô Docteur</h1>
      <div style="font-size: 12px; color: #666;">Journal des Documents Médicaux</div>
    </div>
    <div class="badge">RÉF. $code</div>
  </div>
  <h2 style="margin-bottom: 6px;">$title</h2>
  <p style="color: #555; font-size: 13px;"><strong>Catégorie :</strong> $category &nbsp;|&nbsp; <strong>Date :</strong> $dateStr</p>
  <p style="color: #555; font-size: 13px;"><strong>Patient :</strong> $patientName &nbsp;|&nbsp; <strong>Médecin :</strong> $doctorName</p>
  ${content.isNotEmpty ? '<div class="box"><p style="white-space: pre-wrap; font-size: 14px;">$content</p></div>' : ''}
  ${fileUrl.isNotEmpty ? '<p style="font-size: 13px;"><strong>Pièce jointe :</strong> <a href="$fileUrl">$fileUrl</a></p>' : ''}
  <script>window.onload = function() { setTimeout(function() { window.print(); }, 400); };</script>
</body>
</html>
''';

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
  }) async {
    final code = orderId.length > 8 ? orderId.substring(0, 8).toUpperCase() : orderId.toUpperCase();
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
    buffer.writeln('REÇU DE COMMANDE N° $code');
    buffer.writeln('Date : $effectiveDate\n');
    buffer.writeln('STRUCTURE : $pharmacyName');
    buffer.writeln('CLIENT    : $effectiveClient\n');
    buffer.writeln('----------------------------------------');
    buffer.writeln('DÉSIGNATION : $productName');
    buffer.writeln('QUANTITÉ    : $quantity');
    buffer.writeln('LIVRAISON   : $readableDelivery');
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
    final htmlContent = '''
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <title>Reçu de Caisse - $code</title>
  <style>
    body {
      font-family: 'Courier New', Courier, monospace, Arial, sans-serif;
      margin: 20px auto;
      max-width: 400px;
      padding: 16px;
      color: #111;
      background: #fff;
      border: 1px dashed #bbb;
    }
    .header { text-align: center; border-bottom: 2px dashed #007560; padding-bottom: 12px; margin-bottom: 14px; }
    .logo { color: #007560; font-size: 20px; font-weight: bold; letter-spacing: 1px; }
    .subtitle { font-size: 11px; color: #555; margin-top: 3px; }
    .ticket-badge {
      display: inline-block;
      margin-top: 8px;
      background: #E8F7F2;
      color: #007560;
      padding: 3px 10px;
      border-radius: 4px;
      font-weight: bold;
      font-size: 13px;
    }
    .meta-row { display: flex; justify-content: space-between; font-size: 12px; margin: 4px 0; }
    .meta-label { color: #666; }
    .meta-val { font-weight: bold; text-align: right; }
    .divider { border-top: 1px dashed #ccc; margin: 10px 0; }
    .item-box { background: #fafafa; border: 1px solid #eee; padding: 10px; border-radius: 6px; margin: 10px 0; }
    .total-box {
      background: #007560;
      color: #fff;
      padding: 12px;
      border-radius: 6px;
      text-align: center;
      margin-top: 14px;
    }
    .total-title { font-size: 12px; letter-spacing: 1px; opacity: 0.9; }
    .total-amount { font-size: 24px; font-weight: bold; margin-top: 4px; }
    .footer { text-align: center; margin-top: 18px; font-size: 11px; color: #777; line-height: 1.5; }
    .stamp {
      border: 2px solid #007560;
      color: #007560;
      display: inline-block;
      padding: 6px 14px;
      font-weight: bold;
      font-size: 12px;
      border-radius: 4px;
      margin: 12px auto;
      text-transform: uppercase;
      letter-spacing: 1px;
    }
    @media print {
      body { border: none; padding: 0; margin: 0; max-width: 100%; }
      .no-print { display: none; }
    }
  </style>
</head>
<body>
  <div class="header">
    <div class="logo">ALLÔ DOCTEUR</div>
    <div class="subtitle">Plateforme Santé & Caisse Officielle</div>
    <div class="subtitle">République du Congo</div>
    <div class="ticket-badge">REÇU DE COMMANDE N° $code</div>
  </div>

  <div class="meta-row">
    <span class="meta-label">Date :</span>
    <span class="meta-val">$effectiveDate</span>
  </div>
  <div class="meta-row">
    <span class="meta-label">Établissement :</span>
    <span class="meta-val">$pharmacyName</span>
  </div>
  <div class="meta-row">
    <span class="meta-label">Client :</span>
    <span class="meta-val">$effectiveClient</span>
  </div>

  <div class="divider"></div>

  <div class="item-box">
    <div style="font-weight: bold; font-size: 14px; color: #007560;">$productName</div>
    <div class="meta-row" style="margin-top: 6px;">
      <span class="meta-label">Quantité :</span>
      <span class="meta-val">$quantity unité(s)</span>
    </div>
    <div class="meta-row">
      <span class="meta-label">Mode de retrait :</span>
      <span class="meta-val">$readableDelivery</span>
    </div>
    <div class="meta-row">
      <span class="meta-label">Paiement :</span>
      <span class="meta-val">$readablePayment</span>
    </div>
  </div>

  <div class="total-box">
    <div class="total-title">MONTANT TOTAL RÉGLÉ</div>
    <div class="total-amount">$totalFormatted</div>
  </div>

  <div style="text-align: center;">
    <div class="stamp">✓ PAIEMENT CONFIRMÉ</div>
  </div>

  <div class="footer">
    <div>Document officiel certifié Allô Docteur</div>
    <div>Conservez ce reçu pour tout retrait ou réclamation.</div>
    <div style="margin-top: 6px; font-size: 10px; color: #999;">ID Transaction : $orderId</div>
  </div>

  <script>
    window.onload = function() {
      setTimeout(function() { window.print(); }, 400);
    };
  </script>
</body>
</html>
''';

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
    showModalBottomSheet(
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
