import 'package:cloud_firestore/cloud_firestore.dart';
import '/backend/pharmacy_delivery_service.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/backend/prescription_service.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/components/universal_chat_sheet.dart';
import '/pharmacy/pharma_wallet/pharma_wallet_widget.dart';

/// Modal interactif de traitement d'une ordonnance en 3 étapes strictes pour le pharmacien :
/// Étape 1 : Réception & lecture de l'ordonnance (Nom masqué par QR Code, médicaments visibles)
/// Étape 2 : Coche des produits disponibles en pharmacie
/// Étape 3 : Préparation de l'ordonnance & Envoi du livreur
class PharmacyPrescriptionProcessingSheet extends StatefulWidget {
  const PharmacyPrescriptionProcessingSheet({
    super.key,
    required this.prescriptionData,
    required this.prescriptionId,
  });

  final Map<String, dynamic> prescriptionData;
  final String prescriptionId;

  static Future<void> show(
    BuildContext context, {
    required Map<String, dynamic> prescriptionData,
    required String prescriptionId,
  }) async {
    await showModalBottomSheet3D(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => PharmacyPrescriptionProcessingSheet(
        prescriptionData: prescriptionData,
        prescriptionId: prescriptionId,
      ),
    );
  }

  @override
  State<PharmacyPrescriptionProcessingSheet> createState() =>
      _PharmacyPrescriptionProcessingSheetState();
}

class _PharmacyPrescriptionProcessingSheetState
    extends State<PharmacyPrescriptionProcessingSheet> {
  int _currentStep = 1;
  bool _isSaving = false;

  final Map<int, bool> _availableItems = {};
  final Map<String, Map<String, dynamic>> _pharmacyStockByName = {};
  late TextEditingController _deliveryNameCtrl;
  late TextEditingController _deliveryPhoneCtrl;
  late TextEditingController _totalPriceCtrl;
  String? _selectedLivreurId;
  String? _selectedLivreurVehicle;
  String _selectedPaymentMethod = 'Espèces à la livraison';

  @override
  void initState() {
    super.initState();
    final data = widget.prescriptionData;

    final existingStatus = data['status'] as String? ?? 'sent_to_pharmacy';
    if (existingStatus == 'in_preparation') {
      _currentStep = 2;
    } else if (existingStatus == 'out_for_delivery' || existingStatus == 'ready' || existingStatus == 'delivered') {
      _currentStep = 3;
    }

    _selectedLivreurId = data['livreur_id'] as String?;
    _deliveryNameCtrl = TextEditingController(
      text: (data['delivery_person_name'] as String?) ?? '',
    );
    _deliveryPhoneCtrl = TextEditingController(
      text: (data['delivery_person_phone'] as String?) ?? '',
    );
    final existingTotal = data['total_price'];
    _totalPriceCtrl = TextEditingController(
      text: existingTotal != null && existingTotal.toString() != '0' ? existingTotal.toString() : '',
    );
    final existingPay = (data['payment_method'] as String?) ?? '';
    if (existingPay.isNotEmpty) {
      _selectedPaymentMethod = existingPay;
    } else if ((data['delivery_type'] as String?) != 'delivery') {
      _selectedPaymentMethod = 'Paiement en pharmacie';
    }

    // Initialisation des produits cochés
    final rawMeds = data['medications'];
    if (rawMeds is List) {
      final savedAvail = (data['available_medications'] as List?)?.cast<String>();
      for (int i = 0; i < rawMeds.length; i++) {
        final med = rawMeds[i];
        final name = med is Map ? (med['name'] ?? '') : med.toString();
        if (savedAvail != null && savedAvail.isNotEmpty) {
          _availableItems[i] = savedAvail.contains(name);
        } else {
          _availableItems[i] = true; // par défaut coché
        }
      }
    }
    _loadPharmacyStock();
  }

  Future<void> _loadPharmacyStock() async {
    if (currentUserUid.isEmpty) return;
    try {
      final subSnap = await FirebaseFirestore.instance
          .collection('pharmacies')
          .doc(currentUserUid)
          .collection('products')
          .get();
      final medSnap = await FirebaseFirestore.instance
          .collection('medicines')
          .where('pharmacy_uid', isEqualTo: currentUserUid)
          .get();
      final Map<String, Map<String, dynamic>> stockMap = {};
      for (final d in [...subSnap.docs, ...medSnap.docs]) {
        final item = d.data();
        final name = (item['name'] ?? '').toString().toLowerCase().trim();
        if (name.isNotEmpty) {
          stockMap[name] = item;
        }
      }
      if (mounted) {
        setState(() {
          _pharmacyStockByName.addAll(stockMap);
          _recalculateAutoTotal();
        });
      }
    } catch (_) {}
  }

  double _computeAutoTotal() {
    final meds = _extractMedications();
    double sum = 0.0;
    for (int i = 0; i < meds.length; i++) {
      if (_availableItems[i] != true) continue;
      final m = meds[i];
      final name = (m['name'] ?? '').toString().toLowerCase().trim();
      final stock = _pharmacyStockByName[name];
      final rawPrice = stock?['price'] ?? m['price'] ?? m['unit_price'];
      final unitPrice = rawPrice is num
          ? rawPrice.toDouble()
          : double.tryParse(rawPrice?.toString() ?? '') ?? 0.0;
      final rawQty = m['quantity'] ?? 1;
      final qty = rawQty is num
          ? rawQty.toDouble()
          : double.tryParse(rawQty.toString()) ?? 1.0;
      sum += unitPrice * (qty > 0 ? qty : 1.0);
    }
    if (sum == 0.0) {
      final existingTotal = widget.prescriptionData['total_price'];
      final fallback = existingTotal is num
          ? existingTotal.toDouble()
          : double.tryParse(existingTotal?.toString() ?? '') ?? 0.0;
      return fallback;
    }
    return sum;
  }

  void _recalculateAutoTotal() {
    final total = _computeAutoTotal();
    _totalPriceCtrl.text = total > 0
        ? (total == total.roundToDouble() ? total.toInt().toString() : total.toStringAsFixed(0))
        : '0';
  }

  @override
  void dispose() {
    _deliveryNameCtrl.dispose();
    _deliveryPhoneCtrl.dispose();
    _totalPriceCtrl.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _extractMedications() {
    final rawMeds = widget.prescriptionData['medications'];
    final List<Map<String, dynamic>> list = [];
    if (rawMeds is List) {
      for (final m in rawMeds) {
        if (m is Map) {
          list.add(Map<String, dynamic>.from(m));
        } else if (m is String) {
          list.add({'name': m, 'dosage': '', 'duration': ''});
        }
      }
    }
    return list;
  }

  List<String> _getSelectedMedicationNames() {
    final meds = _extractMedications();
    final List<String> names = [];
    for (int i = 0; i < meds.length; i++) {
      if (_availableItems[i] == true) {
        names.add(meds[i]['name'] ?? 'Médicament ${i + 1}');
      }
    }
    return names;
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.prescriptionData;
    final patientName = data['patient_name'] ?? 'Patient';
    final patientId = data['patient_id'] ?? 'ALLO-PAT-00000';
    final doctorName = data['verified'] == false
        ? '⚠️ Ordonnance NON VÉRIFIÉE (photo envoyée par le patient) : contrôlez l\'original'
        : (data['doctor_name'] ?? 'Médecin');
    final qrData = data['qr_code_data'] ?? 'ALLO-DOC-${widget.prescriptionId}';
    final rawDelivery = (data['delivery_type'] as String?) ?? (data['delivery_mode'] as String?) ?? 'pickup';
    final payLower = (_selectedPaymentMethod.isNotEmpty ? _selectedPaymentMethod : (data['payment_mode']?.toString() ?? '')).toLowerCase();
    final isCashierPayment = payLower.contains('pharmacie') || payLower.contains('caiss') || payLower == 'cashier';
    final deliveryType = (rawDelivery == 'delivery' && !isCashierPayment) ? 'delivery' : 'pickup';
    final deliveryAddress = data['delivery_address'] as String? ?? '';
    final patientUid = data['patient_uid'] as String? ?? '';
    final status = data['status'] as String? ?? 'sent_to_pharmacy';
    final medications = _extractMedications();

    return Container(
      height: MediaQuery.of(context).size.height * 0.92,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Poignée supérieure
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 44,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(10),
            ),
          ),

          // Barre d'en-tête
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Traitement Ordonnance',
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    Text(
                      'Processus officine en 3 étapes',
                      style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade600),
                    ),
                  ],
                ),
                IconButton3D(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          // Stepper des 3 étapes
          _buildStepperHeader(deliveryType),

          const Divider(height: 1),

          // Contenu selon l'étape actuelle
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (_currentStep == 1)
                  _buildStep1ReadPrescription(
                    patientName: patientName,
                    patientId: patientId,
                    patientPhone: (data['patient_phone'] as String?)?.isNotEmpty == true
                        ? (data['patient_phone'] as String)
                        : ((data['delivery_phone'] as String?)?.isNotEmpty == true
                            ? (data['delivery_phone'] as String)
                            : '+242 06 719 9098'),
                    doctorName: doctorName,
                    qrData: qrData,
                    medications: medications,
                  )
                else if (_currentStep == 2)
                  _buildStep2CheckStock(
                    medications: medications,
                    patientPhone: (data['patient_phone'] as String?)?.isNotEmpty == true
                        ? (data['patient_phone'] as String)
                        : ((data['delivery_phone'] as String?)?.isNotEmpty == true
                            ? (data['delivery_phone'] as String)
                            : '+242 06 719 9098'),
                  )
                else
                  _buildStep3PrepareAndDeliver(
                    deliveryType: deliveryType,
                    deliveryAddress: deliveryAddress,
                    patientUid: patientUid,
                    patientPhone: (data['patient_phone'] as String?)?.isNotEmpty == true
                        ? (data['patient_phone'] as String)
                        : ((data['delivery_phone'] as String?)?.isNotEmpty == true
                            ? (data['delivery_phone'] as String)
                            : '+242 06 719 9098'),
                    status: status,
                  ),
              ],
            ),
          ),

          // Barre d'actions inférieure
          _buildBottomActionBar(patientUid: patientUid, deliveryType: deliveryType),
        ],
      ),
    );
  }

  /// Header avec indicateur des 3 étapes
  Widget _buildStepperHeader(String deliveryType) {
    final isDelivery = deliveryType == 'delivery';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: const Color(0xFFF8FAFC),
      child: Row(
        children: [
          _stepIndicator(1, '1. Lecture & QR', _currentStep >= 1, _currentStep == 1),
          _stepDivider(_currentStep >= 2),
          _stepIndicator(2, '2. Coche Stock', _currentStep >= 2, _currentStep == 2),
          _stepDivider(_currentStep >= 3),
          _stepIndicator(3, isDelivery ? '3. Envoi Livreur' : '3. Retrait Caisse', _currentStep >= 3, _currentStep == 3),
        ],
      ),
    );
  }

  Widget _stepIndicator(int step, String label, bool isDoneOrCurrent, bool isCurrent) {
    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() {
            _currentStep = step;
          });
        },
        child: Column(
          children: [
            CircleAvatar(
              radius: 14,
              backgroundColor: isCurrent
                  ? const Color(0xFF007560)
                  : (isDoneOrCurrent ? const Color(0xFF00A884) : Colors.grey.shade300),
              child: Text(
                '$step',
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 11,
                fontWeight: isCurrent ? FontWeight.bold : FontWeight.w500,
                color: isCurrent ? const Color(0xFF007560) : Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepDivider(bool active) {
    return Container(
      width: 24,
      height: 2,
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 16),
      color: active ? const Color(0xFF00A884) : Colors.grey.shade300,
    );
  }

  /// Étape 1 : Lecture de l'ordonnance avec Nom masqué par QR Code et Médicaments visibles
  Widget _buildStep1ReadPrescription({
    required String patientName,
    required String patientId,
    required String patientPhone,
    required String doctorName,
    required String qrData,
    required List<Map<String, dynamic>> medications,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Badge Étape 1
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0xFF007560).withOpacity(0.1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            'ÉTAPE 1 SUR 3 : LECTURE DE L\'ORDONNANCE & CODE QR',
            style: GoogleFonts.outfit(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF007560),
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Carte Sécurisée : NOM DU PATIENT MASQUÉ PAR LE CODE QR
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF0F172A),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.shield_rounded, color: Color(0xFF00A884), size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'ANONYMISATION MÉDICALE',
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF00A884),
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white10,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      patientId,
                      style: GoogleFonts.outfit(
                        fontSize: 11,
                        color: Colors.white70,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Code QR centré qui masque et protège le nom
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: QrImageView(
                  data: qrData,
                  version: QrVersions.auto,
                  size: 140.0,
                  eyeStyle: const QrEyeStyle(
                    eyeShape: QrEyeShape.square,
                    color: Color(0xFF0F172A),
                  ),
                  dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Nom toujours masqué par QR Code
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Patient : ',
                    style: GoogleFonts.outfit(color: Colors.white70, fontSize: 13),
                  ),
                  Text(
                    '████████ (Masqué par QR)',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Text(
                'L\'identité du patient est certifiée et protégée par ce Code QR.',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(color: Colors.white54, fontSize: 11),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // ── BARRE DE COMMUNICATION DIRECTE PHARMACIEN ↔ PATIENT ──
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFBFDBFE)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Contact Patient :', style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.bold, color: const Color(0xFF1E3A8A))),
                    Text(
                      patientPhone.isNotEmpty ? patientPhone : 'Numéro fourni à la commande',
                      style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w600, color: const Color(0xFF1D4ED8)),
                    ),
                  ],
                ),
              ),
              ElevatedButton3D.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF007560),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  elevation: 0,
                ),
                icon: const Icon(Icons.phone_rounded, size: 16),
                label: Text('Appeler', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold)),
                onPressed: () async {
                  if (patientPhone.isNotEmpty) {
                    await launchURL('tel:$patientPhone');
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Aucun numéro patient renseigné')));
                  }
                },
              ),
              const SizedBox(width: 6),
              ElevatedButton3D.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF007560),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  elevation: 0,
                ),
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
                label: Text('Message', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold)),
                onPressed: () {
                  if (patientId.isNotEmpty) {
                    openChat(
                      context,
                      otherUserId: patientId,
                      otherUserName: patientName,
                      otherUserRole: 'patient',
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Patient non identifié')));
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Médicaments prescrits VISIBLES sur l'ordonnance
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'MÉDICAMENTS PRESCRITS (VISIBLES)',
              style: GoogleFonts.outfit(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF334155),
              ),
            ),
            Text(
              doctorName.startsWith('⚠️') ? doctorName : 'Dr. $doctorName',
              style: GoogleFonts.outfit(fontSize: 12, color: Colors.blueGrey),
            ),
          ],
        ),
        const SizedBox(height: 10),

        if (medications.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                'Aucun médicament renseigné.',
                style: GoogleFonts.outfit(color: Colors.grey.shade600),
              ),
            ),
          )
        else
          ...medications.asMap().entries.map((entry) {
            final idx = entry.key + 1;
            final m = entry.value;
            final name = m['name'] ?? 'Médicament';
            final dosage = m['dosage'] ?? '';
            final duration = m['duration'] ?? '';

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: const Color(0xFF007560).withOpacity(0.12),
                    child: Text(
                      '$idx',
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF007560),
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                        if (dosage.isNotEmpty)
                          Text('Posologie : $dosage', style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade700)),
                        if (duration.isNotEmpty)
                          Text('Durée : $duration', style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade600)),
                      ],
                    ),
                  ),
                  const Icon(Icons.check_circle_outline, color: Color(0xFF00A884), size: 20),
                ],
              ),
            );
          }),
      ],
    );
  }

  /// Étape 2 : Coche des produits disponibles dans la pharmacie
  Widget _buildStep2CheckStock({
    required List<Map<String, dynamic>> medications,
    required String patientPhone,
  }) {
    final availableCount = _availableItems.values.where((v) => v).length;
    final totalCount = medications.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Badge Étape 2
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0xFFD97706).withOpacity(0.1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            'ÉTAPE 2 SUR 3 : COCHE DES PRODUITS DISPONIBLES EN PHARMACIE',
            style: GoogleFonts.outfit(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: const Color(0xFFD97706),
            ),
          ),
        ),
        const SizedBox(height: 12),

        Text(
          'Vérification des stocks officine',
          style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        Text(
          'Cochez chaque médicament disponible dans vos rayons. Les produits non disponibles seront signalés au patient.',
          style: GoogleFonts.outfit(fontSize: 13, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 14),

        // Résumé de disponibilité
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: availableCount == totalCount ? const Color(0xFFE8F5E9) : const Color(0xFFFFF7ED),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: availableCount == totalCount ? const Color(0xFF81C784) : const Color(0xFFFDBA74),
            ),
          ),
          child: Row(
            children: [
              Icon(
                availableCount == totalCount ? Icons.verified : Icons.info_outline,
                color: availableCount == totalCount ? const Color(0xFF007560) : Colors.orange.shade800,
                size: 24,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  availableCount == totalCount
                      ? 'Tous les médicaments ($availableCount/$totalCount) sont disponibles en stock.'
                      : '$availableCount sur $totalCount médicament(s) disponible(s). Contactez le patient pour un équivalent.',
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: availableCount == totalCount ? const Color(0xFF007560) : Colors.orange.shade900,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // ── BOUTONS CONTACT DIRECT PATIENT EN CAS DE RUPTURE / CONSEIL ──
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFBFDBFE)),
          ),
          child: Row(
            children: [
              const Icon(Icons.support_agent_rounded, color: Color(0xFF007560), size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Besoin d\'un accord substitution ?', style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.bold, color: const Color(0xFF1E3A8A))),
                    Text('Patient : $patientPhone', style: GoogleFonts.outfit(fontSize: 12, color: const Color(0xFF1D4ED8), fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              ElevatedButton3D.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF007560),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  elevation: 0,
                ),
                icon: const Icon(Icons.phone, size: 14),
                label: Text('Appeler', style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.bold)),
                onPressed: () {
                  final cleanPhone = patientPhone.replaceAll(RegExp(r'[^0-9+]'), '');
                  if (cleanPhone.isNotEmpty) {
                    launchURL('tel:$cleanPhone');
                  }
                },
              ),
              const SizedBox(width: 6),
              ElevatedButton3D.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF007560),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  elevation: 0,
                ),
                icon: const Icon(Icons.chat_bubble_outline, size: 14),
                label: Text('Message', style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.bold)),
                onPressed: () {
                  final patId = (widget.prescriptionData['patient_id'] as String?) ?? (widget.prescriptionData['user_id'] as String?) ?? '';
                  final patName = (widget.prescriptionData['patient_name'] as String?) ?? 'Patient';
                  if (patId.isNotEmpty) {
                    openChat(
                      context,
                      otherUserId: patId,
                      otherUserName: patName,
                      otherUserRole: 'patient',
                    );
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Liste des cases à cocher avec vérification du stock réel en pharmacie
        ...medications.asMap().entries.map((entry) {
          final idx = entry.key;
          final m = entry.value;
          final name = (m['name'] ?? 'Médicament').toString();
          final dosage = (m['dosage'] ?? '').toString();
          final duration = (m['duration'] ?? '').toString();
          final isChecked = _availableItems[idx] ?? true;

          // Recherche correspondance dans le catalogue pharmacie
          final matchedStock = _pharmacyStockByName[name.toLowerCase().trim()];
          final stockQty = matchedStock != null
              ? (matchedStock['stock'] is num
                  ? (matchedStock['stock'] as num).toInt()
                  : int.tryParse((matchedStock['stock'] ?? '').toString()) ?? 0)
              : null;
          final unitPrice = matchedStock != null ? matchedStock['price'] : null;

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: isChecked ? const Color(0xFFF0FDF4) : const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isChecked ? const Color(0xFF86EFAC) : const Color(0xFFFECACA),
                width: 1.5,
              ),
            ),
            child: CheckboxListTile(
              value: isChecked,
              activeColor: const Color(0xFF00A884),
              title: Text(
                name,
                style: GoogleFonts.outfit(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: isChecked ? const Color(0xFF0F172A) : Colors.grey.shade600,
                  decoration: isChecked ? TextDecoration.none : TextDecoration.lineThrough,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (dosage.isNotEmpty || duration.isNotEmpty)
                    Text(
                      [
                        if (dosage.isNotEmpty) 'Posologie : $dosage',
                        if (duration.isNotEmpty) 'Durée : $duration',
                      ].join(' • '),
                      style: GoogleFonts.outfit(fontSize: 11.5, color: Colors.grey.shade700),
                    ),
                  const SizedBox(height: 2),
                  Text(
                    isChecked
                        ? (stockQty != null
                            ? 'DISPONIBLE (Stock : $stockQty${unitPrice != null ? " • $unitPrice FCFA" : ""})'
                            : 'DISPONIBLE EN PHARMACIE')
                        : 'INDISPONIBLE / RUPTURE',
                    style: GoogleFonts.outfit(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: isChecked ? const Color(0xFF15803D) : const Color(0xFFB91C1C),
                    ),
                  ),
                ],
              ),
              secondary: Icon(
                isChecked ? Icons.check_box_rounded : Icons.disabled_by_default_rounded,
                color: isChecked ? const Color(0xFF00A884) : Colors.red,
              ),
              onChanged: (val) {
                setState(() {
                  _availableItems[idx] = val ?? false;
                  _recalculateAutoTotal();
                });
              },
            ),
          );
        }),

        const SizedBox(height: 14),
        // ── MONTANT TOTAL ──
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.payments_rounded, color: Color(0xFF007560), size: 18),
                  const SizedBox(width: 6),
                  Text(
                    'Montant & Mode de paiement',
                    style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Mode de paiement choisi par le patient (coché automatiquement, lecture seule)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  'Espèces à la livraison',
                  'Mobile Money (MTN / Airtel)',
                  'Paiement en pharmacie',
                ].map((mode) {
                  final active = _selectedPaymentMethod == mode ||
                      (_selectedPaymentMethod.toLowerCase().contains('caissier') && mode == 'Paiement en pharmacie') ||
                      (_selectedPaymentMethod.toLowerCase().contains('livreur') && mode == 'Espèces à la livraison') ||
                      (_selectedPaymentMethod.toLowerCase().contains('momo') && mode.contains('Mobile Money'));
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: active ? const Color(0xFF007560) : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: active ? const Color(0xFF007560) : Colors.grey.shade300,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          active ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                          size: 14,
                          color: active ? Colors.white : Colors.grey.shade400,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          mode,
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            fontWeight: active ? FontWeight.bold : FontWeight.w500,
                            color: active ? Colors.white : Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 6),
              Text(
                'Choisi par le patient (non modifiable)',
                style: GoogleFonts.outfit(fontSize: 11, color: Colors.grey.shade600, fontStyle: FontStyle.italic),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF9),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFF86EFAC)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.calculate_rounded, color: Color(0xFF007560), size: 18),
                        const SizedBox(width: 8),
                        Text(
                          'Montant total (auto)',
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF334155),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '${_totalPriceCtrl.text.trim().isNotEmpty ? _totalPriceCtrl.text.trim() : "0"} FCFA',
                      style: GoogleFonts.outfit(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF007560),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Étape 3 : Préparation de l'ordonnance & Envoi du livreur
  Widget _buildStep3PrepareAndDeliver({
    required String deliveryType,
    required String deliveryAddress,
    required String patientUid,
    required String patientPhone,
    required String status,
  }) {
    final selectedMedNames = _getSelectedMedicationNames();
    final isDelivery = deliveryType == 'delivery';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Badge Étape 3
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0xFF00A884).withOpacity(0.12),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            isDelivery
                ? 'ÉTAPE 3 SUR 3 : PRÉPARATION ET EXPÉDITION DU LIVREUR'
                : 'ÉTAPE 3 SUR 3 : PRÊT POUR RETRAIT EN PHARMACIE (CAISSE)',
            style: GoogleFonts.outfit(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF00A884),
            ),
          ),
        ),
        const SizedBox(height: 14),

        Text(
          'Préparation de la commande & Expédition',
          style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),

        // Carte récapitulative
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    isDelivery ? Icons.delivery_dining : Icons.storefront,
                    color: isDelivery ? Colors.orange.shade800 : const Color(0xFF007560),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isDelivery ? 'Mode : Livraison à Domicile' : 'Mode : Retrait en Pharmacie',
                    style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ],
              ),
              if (isDelivery && deliveryAddress.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'Adresse de destination : $deliveryAddress',
                  style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade700),
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  Text('Destinataire : $patientPhone', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w600)),
                  const Spacer(),
                  InkWell(
                    onTap: () {
                      final cleanPhone = patientPhone.replaceAll(RegExp(r'[^0-9+]'), '');
                      if (cleanPhone.isNotEmpty) {
                        launchURL('tel:$cleanPhone');
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF007560),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.phone, size: 12, color: Colors.white),
                          const SizedBox(width: 4),
                          Text('Appeler', style: GoogleFonts.outfit(fontSize: 11, color: Colors.white, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    onTap: () {
                      if (patientUid.isNotEmpty) {
                        openChat(
                          context,
                          otherUserId: patientUid,
                          otherUserName: 'Patient',
                          otherUserRole: 'patient',
                        );
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF007560),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.chat_bubble_outline, size: 12, color: Colors.white),
                          const SizedBox(width: 4),
                          Text('Message', style: GoogleFonts.outfit(fontSize: 11, color: Colors.white, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.payments_rounded, size: 15, color: Color(0xFF007560)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Paiement : $_selectedPaymentMethod${_totalPriceCtrl.text.trim().isNotEmpty ? " • ${_totalPriceCtrl.text.trim()} FCFA" : ""}',
                      style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF007560)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // ── SUIVI 3 ÉTAPES LIVRAISON : PRÉPARATION -> EN COURS -> REÇU ──
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    _miniDeliveryStage('1. Préparation', status == 'in_preparation' || status == 'out_for_delivery' || status == 'ready' || status == 'delivered'),
                    const Icon(Icons.chevron_right_rounded, size: 16, color: Colors.grey),
                    _miniDeliveryStage('2. En cours', status == 'out_for_delivery' || status == 'ready' || status == 'delivered'),
                    const Icon(Icons.chevron_right_rounded, size: 16, color: Colors.grey),
                    _miniDeliveryStage('3. Reçu', status == 'delivered'),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Médicaments préparés (${selectedMedNames.length}) :',
                style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: selectedMedNames.map((n) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F5E9),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '✓ $n',
                      style: GoogleFonts.outfit(fontSize: 11, color: const Color(0xFF007560), fontWeight: FontWeight.w600),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Informations du livreur si mode livraison
        if (isDelivery) ...[
          Text(
            'Choisir un livreur disponible',
            style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('livreurs')
                .where('is_online', isEqualTo: true)
                .snapshots(),
            builder: (ctx, snap) {
              final docs = snap.data?.docs ?? [];
              if (docs.isEmpty) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFED7AA)),
                  ),
                  child: Text(
                    'Aucun livreur en ligne pour le moment. Vous pouvez saisir un livreur manuellement ci-dessous.',
                    style: GoogleFonts.outfit(fontSize: 12, color: const Color(0xFF9A3412)),
                  ),
                );
              }
              return SizedBox(
                height: 76,
                child: ListView3D.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: docs.length,
                  itemBuilder: (_, i) {
                    final d = docs[i].data();
                    final id = docs[i].id;
                    final name = (d['name'] ?? 'Livreur').toString();
                    final phone = (d['phone'] ?? '').toString();
                    final vehicle = (d['vehicle'] ?? 'Moto').toString();
                    final selected = _selectedLivreurId == id;
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedLivreurId = id;
                          _selectedLivreurVehicle = vehicle;
                          _deliveryNameCtrl.text = name;
                          _deliveryPhoneCtrl.text = phone;
                        });
                      },
                      child: Container(
                        width: 175,
                        margin: const EdgeInsets.only(right: 8, bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: selected ? const Color(0xFF007560) : const Color(0xFFF0FDF9),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: selected ? const Color(0xFF007560) : const Color(0xFF86EFAC),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.two_wheeler_rounded, size: 15, color: selected ? Colors.white : const Color(0xFF007560)),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Text(
                                    name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.outfit(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.bold,
                                      color: selected ? Colors.white : const Color(0xFF0F172A),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$vehicle ${phone.isNotEmpty ? "• $phone" : ""}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.outfit(
                                fontSize: 11,
                                color: selected ? Colors.white70 : Colors.grey.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
          const SizedBox(height: 6),
          Field3D(child: TextFormField(
            controller: _deliveryNameCtrl,
            decoration: InputDecoration(
              labelText: 'Nom du livreur',
              hintText: 'Sélectionnez ci-dessus ou saisissez',
              prefixIcon: const Icon(Icons.two_wheeler_rounded),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          )),
          const SizedBox(height: 12),
          Field3D(child: TextFormField(
            controller: _deliveryPhoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText: 'Numéro de téléphone du livreur',
              hintText: 'Ex: +242 06 123 4567',
              prefixIcon: const Icon(Icons.phone_outlined),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          )),
          const SizedBox(height: 14),
        ],

        if (isDelivery && status == 'out_for_delivery') ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7ED),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFFED7AA)),
            ),
            child: Row(
              children: [
                const Icon(Icons.two_wheeler_rounded, color: Color(0xFFD97706), size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Livraison confiée au livreur. C\'est le livreur qui confirmera « J\'ai reçu la livraison » puis « Livraison reçue ».',
                    style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF9A3412)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ] else if (!isDelivery && status == 'ready') ...[
          SizedBox(
            width: double.infinity,
            child: ElevatedButton3D.icon(
              onPressed: _isSaving
                  ? null
                  : () async {
                      setState(() => _isSaving = true);
                      try {
                        await PrescriptionService.updateOrderStatus(
                          prescriptionId: widget.prescriptionId,
                          newStatus: 'delivered',
                          patientUid: patientUid,
                          paymentMethod: _selectedPaymentMethod,
                          totalPrice: double.tryParse(_totalPriceCtrl.text.trim()),
                          messageForPatient: 'Votre commande a bien été retirée en pharmacie. Merci !',
                        );
                        if (mounted) {
                          setState(() => _isSaving = false);
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Retrait confirmé (Reçu ✓)'),
                              backgroundColor: Color(0xFF00A884),
                            ),
                          );
                        }
                      } catch (e) {
                        if (mounted) {
                          setState(() => _isSaving = false);
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur : $e')));
                        }
                      }
                    },
              icon: const Icon(Icons.check_circle_rounded, size: 18),
              label: Text('3. Confirmer le retrait client (Reçu ✓)', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00A884),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],

        // Statut actuel & notification
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFEEF2FF),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              const Icon(Icons.notifications_active_outlined, color: Color(0xFF007560)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Dès que vous validez, l\'ordonnance est préparée et le patient est immédiatement alerté de l\'envoi du livreur.',
                  style: GoogleFonts.outfit(fontSize: 12, color: const Color(0xFF1E3A8A)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Barre d'actions inférieure
  Widget _buildBottomActionBar({
    required String patientUid,
    required String deliveryType,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            offset: const Offset(0, -3),
            blurRadius: 8,
          ),
        ],
      ),
      child: Row(
        children: [
          if (_currentStep > 1)
            OutlinedButton3D(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                setState(() {
                  _currentStep--;
                });
              },
              child: Text('Précédent', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
            ),
          if (_currentStep > 1) const SizedBox(width: 10),
          Expanded(
            child: ElevatedButton3D(
              style: ElevatedButton.styleFrom(
                backgroundColor: _currentStep == 3
                    ? (deliveryType == 'delivery' ? const Color(0xFFD97706) : const Color(0xFF00A884))
                    : const Color(0xFF007560),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                elevation: 0,
              ),
              onPressed: _isSaving
                  ? null
                  : () async {
                      if (_currentStep == 1) {
                        setState(() {
                          _currentStep = 2;
                        });
                      } else if (_currentStep == 2) {
                        // Passe à l'étape 3 (livraison) OU redirige directement vers la caisse (paiement en caisse/retrait)
                        setState(() => _isSaving = true);
                        try {
                          final activeUid = currentUserUid.isNotEmpty ? currentUserUid : (widget.prescriptionData['pharmacy_uid'] as String?);
                          final activeName = currentUserDisplayName.isNotEmpty ? currentUserDisplayName : (widget.prescriptionData['pharmacy_name'] as String?);
                          final activePhone = (widget.prescriptionData['pharmacy_phone'] as String?) ?? '+242 06 719 9098';

                          await PrescriptionService.updateOrderStatus(
                            prescriptionId: widget.prescriptionId,
                            newStatus: 'in_preparation',
                            patientUid: patientUid,
                            availableMedications: _getSelectedMedicationNames(),
                            pharmacyUid: activeUid,
                            pharmacyName: activeName,
                            pharmacyPhone: activePhone,
                            paymentMethod: _selectedPaymentMethod,
                            totalPrice: double.tryParse(_totalPriceCtrl.text.trim()),
                            messageForPatient: deliveryType == 'delivery'
                                ? 'Médicaments validés en stock. Préparation en cours.'
                                : 'Médicaments disponibles en pharmacie. Passage en caisse.',
                          );
                          if (deliveryType != 'delivery') {
                            if (mounted) {
                              final navContext = Navigator.of(context).context;
                              final medText = _getSelectedMedicationNames().join(', ');
                              final priceText = _totalPriceCtrl.text.trim();
                              final clientName = (widget.prescriptionData['patient_name'] as String?) ?? 'Patient';
                              setState(() => _isSaving = false);
                              Navigator.pop(context);
                              await PharmaWalletWidget.showDirectSaleModal(
                                navContext,
                                initialProductName: medText.isNotEmpty ? medText : 'Ordonnance médicale',
                                initialPrice: priceText,
                                initialQuantity: 1,
                                initialClientName: clientName,
                                initialPaymentMethod: _selectedPaymentMethod,
                                prescriptionId: widget.prescriptionId,
                              );
                            }
                            return;
                          }
                          setState(() {
                            _currentStep = 3;
                            _isSaving = false;
                          });
                        } catch (e) {
                          if (mounted) {
                            setState(() => _isSaving = false);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Erreur: $e')),
                            );
                          }
                        }
                      } else {
                        // Étape 3 : Envoi du livreur ou mise à disposition
                        setState(() => _isSaving = true);
                        try {
                          final isDelivery = deliveryType == 'delivery';
                          final nextStatus = isDelivery ? 'out_for_delivery' : 'ready';
                          final riderName = _deliveryNameCtrl.text.trim();
                          final riderPhone = _deliveryPhoneCtrl.text.trim();
                          final activeUid = currentUserUid.isNotEmpty ? currentUserUid : (widget.prescriptionData['pharmacy_uid'] as String?);
                          final activeName = currentUserDisplayName.isNotEmpty ? currentUserDisplayName : (widget.prescriptionData['pharmacy_name'] as String?);
                          final activePhone = (widget.prescriptionData['pharmacy_phone'] as String?) ?? '+242 06 719 9098';

                          final parsedTotal = double.tryParse(_totalPriceCtrl.text.trim());
                          if (isDelivery) {
                            if (parsedTotal == null || parsedTotal <= 0) {
                              throw "Indiquez le montant total avant d'envoyer un livreur.";
                            }
                            if (await PrescriptionService.linkedToActiveOrder(widget.prescriptionData)) {
                              throw 'Cette ordonnance accompagne une commande : gérez la livraison depuis « Commandes ».';
                            }
                          }
                          // Stock réservé avant que la course soit proposée aux livreurs.
                          await PrescriptionService.updateOrderStatus(
                            prescriptionId: widget.prescriptionId,
                            newStatus: nextStatus,
                            patientUid: patientUid,
                            availableMedications: _getSelectedMedicationNames(),
                            deliveryPersonName: riderName,
                            deliveryPersonPhone: riderPhone,
                            pharmacyUid: activeUid,
                            pharmacyName: activeName,
                            pharmacyPhone: activePhone,
                            paymentMethod: _selectedPaymentMethod,
                            totalPrice: parsedTotal,
                            messageForPatient: isDelivery
                                ? 'Votre ordonnance a été préparée et le livreur $riderName ($riderPhone) est en route.'
                                : 'Votre ordonnance a été préparée et est prête pour le retrait en pharmacie.',
                          );
                          if (isDelivery) {
                            final meds = _extractMedications();
                            final medSummary = meds.map((m) => m['name'] ?? 'Médicament').join(', ');
                            final deliveryPayload = <String, dynamic>{
                              'prescription_id': widget.prescriptionId,
                              'patient_name': widget.prescriptionData['patient_name'] ?? 'Patient',
                              'patient_phone': widget.prescriptionData['patient_phone'] ?? widget.prescriptionData['delivery_phone'] ?? '',
                              'patient_uid': patientUid,
                              'medicine_name': medSummary.isNotEmpty ? medSummary : 'Ordonnance médicale',
                              'quantity': _getSelectedMedicationNames().isNotEmpty ? _getSelectedMedicationNames().length : 1,
                              'total_price': parsedTotal ?? 0,
                              'payment_method': _selectedPaymentMethod,
                              'pharmacy_id': activeUid ?? '',
                              'pharmacy_name': activeName ?? 'Pharmacie Partenaire',
                              'delivery_address': widget.prescriptionData['delivery_address'] ?? '',
                              'status': 'pending_pickup',
                              'delivery_status': 'pending_pickup',
                              'livreur_id': _selectedLivreurId,
                              'livreur_name': riderName.isNotEmpty ? riderName : 'Livreur disponible',
                              'livreur_phone': riderPhone,
                              'livreur_vehicle': _selectedLivreurVehicle ?? 'Moto',
                              'created_at': FieldValue.serverTimestamp(),
                              'assigned_at': FieldValue.serverTimestamp(),
                            };
                            String delivId = (widget.prescriptionData['delivery_id'] as String?) ?? '';
                            if (delivId.isNotEmpty) {
                              await FirebaseFirestore.instance.collection('deliveries').doc(delivId).set(deliveryPayload, SetOptions(merge: true));
                            } else {
                              final ref = await FirebaseFirestore.instance.collection('deliveries').add(deliveryPayload);
                              delivId = ref.id;
                            }
                              await createDeliveryCode(deliveryId: delivId, patientUid: (deliveryPayload['patient_uid'] ?? '').toString(), pharmacyId: currentUserUid);
                            await FirebaseFirestore.instance.collection('prescriptions').doc(widget.prescriptionId).update({
                              'delivery_id': delivId,
                              if (_selectedLivreurId != null) 'livreur_id': _selectedLivreurId,
                            });
                          }


                          if (mounted) {
                            setState(() => _isSaving = false);
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  isDelivery
                                      ? 'Ordonnance préparée et livreur envoyé avec succès 🚚 !'
                                      : 'Ordonnance préparée et prête au retrait 🏪 !',
                                ),
                                backgroundColor: const Color(0xFF00A884),
                              ),
                            );
                          }
                        } catch (e) {
                          if (mounted) {
                            setState(() => _isSaving = false);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Erreur: $e')),
                            );
                          }
                        }
                      }
                    },
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : Text(
                      _currentStep == 1
                          ? 'Passer à la vérification du stock (Étape 2) ➔'
                          : (_currentStep == 2
                              ? (deliveryType == 'delivery'
                                  ? 'Valider le stock & Préparer l\'ordonnance ➔'
                                  : 'Valider le stock & Passer à la caisse ➔')
                              : (deliveryType == 'delivery'
                                  ? 'Confirmer & Envoyer le Livreur 🚚'
                                  : 'Encaisser en Caisse 🏪')),
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniDeliveryStage(String label, bool active) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF007560).withOpacity(0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.outfit(
            fontSize: 10.5,
            fontWeight: active ? FontWeight.bold : FontWeight.w500,
            color: active ? const Color(0xFF007560) : Colors.grey.shade500,
          ),
        ),
      ),
    );
  }
}
