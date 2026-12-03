import 'dart:convert';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import '/backend/pharmacy_directory_service.dart';
import '/backend/notification_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/components/document_download_helper.dart';

// ---------------------------------------------------------------------------
//  ORDER PLACEMENT BOTTOM-SHEET
//  Usage: showOrderPlacementSheet(context, ...)
// ---------------------------------------------------------------------------

Future<void> showOrderPlacementSheet(
  BuildContext context, {
  required String productName,
  required String price,
  required String cover,
  required String category,
  required String medicineId,
  String? pharmacyId,
  String? pharmacyName,
  bool requiresPrescription = false,
}) async {
  await showModalBottomSheet3D(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: _OrderSheet(
          productName: productName,
          price: price,
          cover: cover,
          category: category,
          medicineId: medicineId,
          preselectedPharmacyId: pharmacyId,
          preselectedPharmacyName: pharmacyName,
          requiresPrescription: requiresPrescription,
        ),
      ),
    ),
  );
}

class _OrderSheet extends StatefulWidget {
  const _OrderSheet({
    required this.productName,
    required this.price,
    required this.cover,
    required this.category,
    required this.medicineId,
    this.preselectedPharmacyId,
    this.preselectedPharmacyName,
    this.requiresPrescription = false,
  });

  final String productName;
  final String price;
  final String cover;
  final String category;
  final String medicineId;
  final String? preselectedPharmacyId;
  final String? preselectedPharmacyName;
  final bool requiresPrescription;

  @override
  State<_OrderSheet> createState() => _OrderSheetState();
}

class _OrderSheetState extends State<_OrderSheet> {
  int _qty = 1;
  String _deliveryMode = 'pickup';     // 'pickup' | 'delivery'
  String _paymentMode = 'cashier';     // 'cashier' | 'delivery_cash' | 'momo'
  String? _selectedPharmacyId;
  String? _selectedPharmacyName;
  String? _selectedPharmacyPhone;
  bool _loading = false;
  bool _requiresPrescription = false;
  String? _prescriptionImageDataUri;
  String? _selectedPrescriptionId;
  String? _selectedPrescriptionLabel;
  String? _errorMessage;
  final TextEditingController _momoCtrl = TextEditingController();
  final TextEditingController _addressCtrl = TextEditingController();

  void _showInlineError(String message) {
    if (!mounted) return;
    setState(() {
      _loading = false;
      _errorMessage = message;
    });
  }

  @override
  void initState() {
    super.initState();
    _selectedPharmacyId = widget.preselectedPharmacyId;
    _selectedPharmacyName = widget.preselectedPharmacyName;
    _requiresPrescription = widget.requiresPrescription;
    _checkPrescriptionRequired();
  }

  Future<void> _checkPrescriptionRequired() async {
    bool req = widget.requiresPrescription;
    final targetName = widget.productName.trim().toLowerCase();
    try {
      if (_selectedPharmacyId != null) {
        final pharmaProds = await FirebaseFirestore.instance
            .collection('pharmacies')
            .doc(_selectedPharmacyId)
            .collection('products')
            .get();
        for (final doc in pharmaProds.docs) {
          final d = doc.data();
          final docName = (d['name'] ?? '').toString().trim().toLowerCase();
          if (doc.id == widget.medicineId || docName == targetName) {
            if (d['requires_prescription'] == true || d['ordonnanceRequise'] == true) {
              req = true;
            }
            break;
          }
        }
      }
      if (!req) {
        final medDocs = await FirebaseFirestore.instance.collection('medicines').get();
        for (final doc in medDocs.docs) {
          final d = doc.data();
          final docName = (d['name'] ?? '').toString().trim().toLowerCase();
          if (doc.id == widget.medicineId || docName == targetName) {
            if (d['requires_prescription'] == true || d['ordonnanceRequise'] == true) {
              req = true;
            }
            break;
          }
        }
      }
    } catch (_) {}
    if (mounted && req != _requiresPrescription) {
      setState(() => _requiresPrescription = req);
    }
  }

  Future<void> _pickPrescriptionImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final XFile? picked = await picker.pickImage(
        source: source,
        preferredCameraDevice: CameraDevice.rear,
        imageQuality: 70,
        maxWidth: 1400,
        maxHeight: 1400,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final dataUri = 'data:image/jpeg;base64,${base64Encode(bytes)}';
      if (mounted) {
        setState(() {
          _prescriptionImageDataUri = dataUri;
          _selectedPrescriptionId = null;
          _selectedPrescriptionLabel =
              source == ImageSource.camera ? 'Ordonnance scannée' : 'Photo d\'ordonnance ajoutée';
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Impossible de charger l\'image : $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _pickExistingPrescription() async {
    final uid = currentUserUid;
    if (uid.isEmpty) return;
    try {
      final snap = await FirebaseFirestore.instance
          .collection('prescriptions')
          .where('patient_uid', isEqualTo: uid)
          .get();
      if (!mounted) return;
      if (snap.docs.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Aucune ordonnance enregistrée dans votre dossier. Importez une photo.'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
      await showDialog3D(
        context: context,
        builder: (dCtx) => AlertDialog(
          title: Text3D(child: Text('Mes ordonnances', style: GoogleFonts.outfit(fontWeight: FontWeight.bold))),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView3D.separated(
              shrinkWrap: true,
              itemCount: snap.docs.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final doc = snap.docs[i];
                final d = doc.data();
                final docName = (d['doctor_name'] as String?) ?? 'Médecin';
                final dateStr = (d['date'] as String?) ?? '';
                return ListTile(
                  leading: const Icon(Icons.receipt_long_rounded, color: Color(0xFF0F8A7E)),
                  title: Text('Ordonnance #${doc.id.substring(0, doc.id.length > 5 ? 5 : doc.id.length).toUpperCase()}',
                      style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
                  subtitle: Text('Dr. $docName${dateStr.isNotEmpty ? " • $dateStr" : ""}',
                      style: GoogleFonts.outfit(fontSize: 12)),
                  onTap: () {
                    setState(() {
                      _selectedPrescriptionId = doc.id;
                      _prescriptionImageDataUri = null;
                      _selectedPrescriptionLabel = 'Ordonnance Dr. $docName';
                    });
                    Navigator.pop(dCtx);
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton3D(onPressed: () => Navigator.pop(dCtx), child: const Text('Fermer')),
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur : $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  void dispose() {
    _momoCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  int get _totalPrice {
    final p = int.tryParse(widget.price.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    return p * _qty;
  }

  Future<void> _placeOrder(BuildContext ctx) async {
    setState(() => _errorMessage = null);
    if (_selectedPharmacyId == null) {
      _showInlineError('Veuillez choisir une pharmacie.');
      return;
    }
    if (_deliveryMode == 'delivery' && _addressCtrl.text.trim().isEmpty) {
      _showInlineError("Veuillez entrer votre adresse de livraison.");
      return;
    }
    if (_paymentMode == 'momo' && _momoCtrl.text.trim().length < 9) {
      _showInlineError("Veuillez entrer un numéro MoMo valide (ex: 06XXXXXXXX).");
      return;
    }
    if (_requiresPrescription &&
        _prescriptionImageDataUri == null &&
        _selectedPrescriptionId == null) {
      _showInlineError("Ordonnance obligatoire : veuillez ajouter une ordonnance pour commander ce produit.");
      return;
    }

    setState(() => _loading = true);

    try {
      final uid = currentUserUid;
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final patientName = (userDoc.data()?['display_name'] as String?) ?? 'Patient';
      final patientPhone = (userDoc.data()?['phone'] as String?) ?? '';

      // ─── 1. VÉRIFICATION DU STOCK EN TEMPS RÉEL DANS FIRESTORE ───
      int currentStock = 10; // Valeur par défaut si non renseigné
      DocumentReference? matchedPharmaProductRef;
      DocumentReference? matchedGeneralMedicineRef;

      // Recherche dans le catalogue spécifique de la pharmacie
      if (_selectedPharmacyId != null) {
        try {
          final pharmaProds = await FirebaseFirestore.instance
              .collection('pharmacies')
              .doc(_selectedPharmacyId)
              .collection('products')
              .get();
          for (final doc in pharmaProds.docs) {
            final docName = (doc.data()['name'] ?? '').toString().trim().toLowerCase();
            final targetName = widget.productName.trim().toLowerCase();
            if (doc.id == widget.medicineId || docName == targetName) {
              matchedPharmaProductRef = doc.reference;
              final s = doc.data()['stock'];
              if (s is num) currentStock = s.toInt();
              final isAvail = doc.data()['is_in_stock'];
              final availStatus = doc.data()['availability']?.toString();
              if (isAvail == false || availStatus == 'En Rupture') {
                currentStock = 0;
              }
              if (doc.data()['requires_prescription'] == true || doc.data()['ordonnanceRequise'] == true) {
                if (!_requiresPrescription) {
                  setState(() {
                    _requiresPrescription = true;
                  });
                  _showInlineError("Ordonnance obligatoire : veuillez ajouter une ordonnance pour commander ce produit.");
                  return;
                }
              }
              break;
            }
          }
        } catch (_) {}
      }

      // Recherche dans le catalogue global des médicaments
      try {
        final medDocs = await FirebaseFirestore.instance.collection('medicines').get();
        for (final doc in medDocs.docs) {
          final docName = (doc.data()['name'] ?? '').toString().trim().toLowerCase();
          final targetName = widget.productName.trim().toLowerCase();
          if (doc.id == widget.medicineId || docName == targetName) {
            matchedGeneralMedicineRef = doc.reference;
            if (matchedPharmaProductRef == null) {
              final s = doc.data()['stock'];
              if (s is num) currentStock = s.toInt();
              final isAvail = doc.data()['is_in_stock'];
              final availStatus = doc.data()['availability']?.toString();
              if (isAvail == false || availStatus == 'En Rupture') {
                currentStock = 0;
              }
            }
            break;
          }
        }
      } catch (_) {}

      // SI LE PRODUIT EST EN RUPTURE (STOCK <= 0)
      if (currentStock <= 0) {
        _showInlineError('Produit non disponible (en rupture de stock).');
        return;
      }

      // SI LA QUANTITÉ DEMANDÉE DÉPASSE LE STOCK RESTANT
      if (_qty > currentStock) {
        _showInlineError('Stock insuffisant. Il ne reste que $currentStock unité(s) disponible(s).');
        return;
      }

      // ─── 2. DÉCRÉMENTATION DU STOCK (QUANTITÉ - _qty) JUSQU'À 0 ───
      final newStock = (currentStock - _qty).clamp(0, 999999);
      final isInStock = newStock > 0;
      final availability = isInStock ? 'En Stock' : 'En Rupture';

      if (matchedPharmaProductRef != null) {
        await matchedPharmaProductRef.update({
          'stock': newStock,
          'is_in_stock': isInStock,
          'availability': availability,
          'updated_at': FieldValue.serverTimestamp(),
        });
      }
      if (matchedGeneralMedicineRef != null) {
        await matchedGeneralMedicineRef.update({
          'stock': newStock,
          'is_in_stock': isInStock,
          'availability': availability,
          'updated_at': FieldValue.serverTimestamp(),
        });
      }

      // ─── 3. ENREGISTREMENT DE LA COMMANDE ET DE LA TRANSACTION ───
      final orderPayload = {
        'patient_uid': uid,
        'patient_name': patientName,
        'patient_phone': patientPhone,
        'pharmacy_id': _selectedPharmacyId,
        'pharmacy_name': _selectedPharmacyName ?? '',
        'pharmacy_phone': _selectedPharmacyPhone ?? '',
        'medicine_id': widget.medicineId,
        'medicine_name': widget.productName,
        'medicine_cover': widget.cover,
        'medicine_category': widget.category,
        'unit_price': widget.price,
        'quantity': _qty,
        'total_price': _totalPrice,
        'delivery_mode': _deliveryMode,
        'payment_mode': _paymentMode,
        'momo_number': _paymentMode == 'momo' ? _momoCtrl.text.trim() : '',
        'delivery_address': _deliveryMode == 'delivery' ? _addressCtrl.text.trim() : '',
        'status': 'pending',
        'remaining_stock': newStock,
        'requires_prescription': _requiresPrescription,
        if (_prescriptionImageDataUri != null) 'prescription_image': _prescriptionImageDataUri,
        if (_selectedPrescriptionId != null) 'prescription_id': _selectedPrescriptionId,
        'created_at': FieldValue.serverTimestamp(),
      };

      final orderRef = await FirebaseFirestore.instance.collection('orders').add(orderPayload);

      // La transaction de caisse est créée au moment de l'encaissement réel
      // (retrait en officine ou livraison confirmée), avec le mode de paiement choisi ici.
      await orderRef.update({'payment_method': _readablePaymentModeName(_paymentMode)});

      // Si le patient a joint une ordonnance (photo ou ordonnance existante),
      // la rendre visible dans l'onglet "Nouvelles ordonnances" de la pharmacie.
      if (_prescriptionImageDataUri != null || _selectedPrescriptionId != null) {
        try {
          if (_selectedPrescriptionId != null && _selectedPrescriptionId!.isNotEmpty) {
            await FirebaseFirestore.instance
                .collection('prescriptions')
                .doc(_selectedPrescriptionId)
                .set({
              'pharmacy_uid': _selectedPharmacyId,
              'pharmacy_id': _selectedPharmacyId,
              'pharmacy_name': _selectedPharmacyName ?? '',
              'status': 'sent_to_pharmacy',
              'order_id': orderRef.id,
              'payment_method': _readablePaymentModeName(_paymentMode),
              'delivery_type': _deliveryMode,
              'delivery_mode': _deliveryMode,
              'total_amount': _totalPrice,
              'updated_at': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
          } else if (_prescriptionImageDataUri != null) {
            await FirebaseFirestore.instance.collection('prescriptions').add({
              'patient_uid': uid,
              'patient_id': uid,
              'patient_name': patientName,
              'patient_phone': patientPhone,
              'pharmacy_uid': _selectedPharmacyId,
              'pharmacy_id': _selectedPharmacyId,
              'pharmacy_name': _selectedPharmacyName ?? '',
              'doctor_name': 'Ordonnance importée (commande produit)',
              'status': 'sent_to_pharmacy',
              'source': 'product_order',
              'order_id': orderRef.id,
              'prescription_image': _prescriptionImageDataUri,
              'image_data_uri': _prescriptionImageDataUri,
              'medications': [
                {
                  'name': widget.productName,
                  'quantity': '$_qty',
                  'price': _totalPrice,
                }
              ],
              'total_amount': _totalPrice,
              'payment_method': _readablePaymentModeName(_paymentMode),
              'delivery_mode': _deliveryMode,
              'delivery_address': _deliveryMode == 'delivery' ? _addressCtrl.text.trim() : '',
              'created_at': FieldValue.serverTimestamp(),
            });
          }
        } catch (_) {}
      }

      // Envoyer une notification à la pharmacie et au patient
      try {
        if (_selectedPharmacyId != null && _selectedPharmacyId!.isNotEmpty) {
          await NotificationService.sendNotification(
            recipientUid: _selectedPharmacyId!,
            title: 'Nouvelle commande reçue',
            message: '$patientName a commandé $_qty x ${widget.productName} ($_totalPrice FCFA).',
            type: 'pharmacy_order',
            referenceId: orderRef.id,
            additionalData: {
              'order_id': orderRef.id,
              'pharmacy_id': _selectedPharmacyId,
              'patient_uid': uid,
            },
          );
        }
        if (uid.isNotEmpty) {
          await NotificationService.sendNotification(
            recipientUid: uid,
            title: 'Commande envoyée',
            message: 'Votre commande de $_qty x ${widget.productName} (${_selectedPharmacyName ?? 'Pharmacie'}) a été enregistrée.',
            type: 'pharmacy_order',
            referenceId: orderRef.id,
            additionalData: {
              'order_id': orderRef.id,
              'pharmacy_id': _selectedPharmacyId,
              'patient_uid': uid,
            },
          );
        }
      } catch (_) {}

      setState(() => _loading = false);
      if (!mounted) return;
      Navigator.pop(ctx);

      await _showReceipt(ctx, orderRef.id, patientName);
    } catch (e) {
      _showInlineError('Erreur : $e');
    }
  }

  String _readablePaymentModeName(String mode) {
    switch (mode) {
      case 'cashier':
        return 'Chez le caissier';
      case 'delivery_cash':
        return 'Au livreur';
      case 'momo':
        return 'Mobile Money (MoMo)';
      default:
        return 'Chez le caissier';
    }
  }

  Future<void> _showReceipt(BuildContext ctx, String orderId, String clientName) async {
    await showDialog3D(
      context: ctx,
      barrierDismissible: false,
      builder: (_) => OrderReceiptDialog(
        orderId: orderId,
        productName: widget.productName,
        pharmacyName: _selectedPharmacyName ?? '',
        totalPrice: _totalPrice,
        quantity: _qty,
        deliveryMode: _deliveryMode,
        paymentMode: _paymentMode,
        momoNumber: _paymentMode == 'momo' ? _momoCtrl.text.trim() : null,
        deliveryAddress: _deliveryMode == 'delivery' ? _addressCtrl.text.trim() : null,
        clientName: clientName,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, sc) => Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: theme.primaryBackground,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 20)],
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: theme.alternate,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Commander ${widget.productName}',
                      style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold, color: theme.primaryText),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton3D(
                    icon: Icon(Icons.close, color: theme.secondaryText),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                controller: sc,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  // Price badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [theme.primary, const Color(0xFF00A884)]),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text('Prix unitaire', style: GoogleFonts.outfit(color: Colors.white70, fontSize: 13)),
                        ),
                        Text('${widget.price} FCFA',
                            style: GoogleFonts.outfit(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Pharmacy selection
                  _sectionLabel(context, Icons.local_pharmacy, 'Choisir la pharmacie'),
                  const SizedBox(height: 8),
                  if (_selectedPharmacyId != null) _selectedPharmaChip(context) else _PharmacyPicker(
                    onSelected: (id, name, phone) {
                      setState(() {
                        _selectedPharmacyId = id;
                        _selectedPharmacyName = name;
                        _selectedPharmacyPhone = phone;
                      });
                      _checkPrescriptionRequired();
                    },
                  ),
                  const SizedBox(height: 20),

                  // Ordonnance obligatoire si activée sur le produit
                  if (_requiresPrescription) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F8A7E).withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFF0F8A7E).withValues(alpha: 0.35)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.verified_user_rounded, color: Color(0xFF0F8A7E), size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Ordonnance obligatoire',
                                  style: GoogleFonts.outfit(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: const Color(0xFF0F8A7E),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Ce médicament nécessite une ordonnance médicale pour être commandé.',
                            style: GoogleFonts.outfit(fontSize: 12, color: theme.secondaryText),
                          ),
                          const SizedBox(height: 10),
                          if (_prescriptionImageDataUri != null || _selectedPrescriptionId != null)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(
                                color: const Color(0xFF00A884).withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: const Color(0xFF00A884)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.check_circle_rounded, color: Color(0xFF00A884), size: 18),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _selectedPrescriptionLabel ?? 'Ordonnance jointe',
                                      style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF007560)),
                                    ),
                                  ),
                                  IconButton3D(
                                    icon: const Icon(Icons.close, size: 18, color: Colors.red),
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    onPressed: () => setState(() {
                                      _prescriptionImageDataUri = null;
                                      _selectedPrescriptionId = null;
                                      _selectedPrescriptionLabel = null;
                                    }),
                                  ),
                                ],
                              ),
                            )
                          else
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton3D.icon(
                                    icon: const Icon(Icons.document_scanner_outlined, size: 16),
                                    label: Text('Scanner', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w600)),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: const Color(0xFF0F8A7E),
                                      side: const BorderSide(color: Color(0xFF0F8A7E)),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    ),
                                    onPressed: () => _pickPrescriptionImage(ImageSource.camera),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton3D.icon(
                                    icon: const Icon(Icons.add_photo_alternate_outlined, size: 16),
                                    label: Text('Galerie', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w600)),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: const Color(0xFF0F8A7E),
                                      side: const BorderSide(color: Color(0xFF0F8A7E)),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    ),
                                    onPressed: () => _pickPrescriptionImage(ImageSource.gallery),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton3D.icon(
                                    icon: const Icon(Icons.receipt_long_rounded, size: 16),
                                    label: Text('Mes ordonnances', style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w600)),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: const Color(0xFF0F8A7E),
                                      side: const BorderSide(color: Color(0xFF0F8A7E)),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    ),
                                    onPressed: _pickExistingPrescription,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Quantity
                  _sectionLabel(context, Icons.production_quantity_limits, 'Quantite'),
                  const SizedBox(height: 8),
                  _QuantitySelector(qty: _qty, onChanged: (v) => setState(() => _qty = v)),
                  const SizedBox(height: 20),

                  // Delivery mode
                  _sectionLabel(context, Icons.local_shipping_outlined, 'Mode de recuperation'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _ModeCard(
                          icon: Icons.storefront,
                          label: 'Retrait en officine',
                          selected: _deliveryMode == 'pickup',
                          onTap: () => setState(() {
                            _deliveryMode = 'pickup';
                            if (_paymentMode == 'delivery_cash') _paymentMode = 'cashier';
                          }),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _ModeCard(
                          icon: Icons.delivery_dining,
                          label: 'Livraison a domicile',
                          selected: _deliveryMode == 'delivery',
                          onTap: () => setState(() {
                            _deliveryMode = 'delivery';
                            if (_paymentMode == 'cashier') _paymentMode = 'delivery_cash';
                          }),
                        ),
                      ),
                    ],
                  ),
                  if (_deliveryMode == 'delivery') ...[
                    const SizedBox(height: 12),
                    Field3D(child: TextField(
                      controller: _addressCtrl,
                      style: TextStyle(color: theme.primaryText),
                      decoration: InputDecoration(
                        hintText: 'Adresse de livraison...',
                        hintStyle: TextStyle(color: theme.secondaryText),
                        prefixIcon: Icon(Icons.location_on_outlined, color: theme.primary),
                        filled: true,
                        fillColor: theme.secondaryBackground,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    )),
                  ],
                  const SizedBox(height: 20),

                  // Payment mode
                  _sectionLabel(context, Icons.payment, 'Mode de paiement'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _ModeCard(
                          icon: Icons.point_of_sale_rounded,
                          label: 'Chez le caissier',
                          selected: _paymentMode == 'cashier',
                          onTap: () => setState(() => _paymentMode = 'cashier'),
                          activeColor: const Color(0xFF007560),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _ModeCard(
                          icon: Icons.delivery_dining_rounded,
                          label: 'Au livreur',
                          selected: _paymentMode == 'delivery_cash',
                          onTap: () => setState(() => _paymentMode = 'delivery_cash'),
                          activeColor: const Color(0xFF007560),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _ModeCard(
                          icon: Icons.phone_android_rounded,
                          label: 'Mobile Money',
                          selected: _paymentMode == 'momo',
                          onTap: () => setState(() => _paymentMode = 'momo'),
                          activeColor: const Color(0xFFFFAB00),
                        ),
                      ),
                    ],
                  ),
                  if (_paymentMode == 'momo') ...[
                    const SizedBox(height: 12),
                    Field3D(child: TextField(
                      controller: _momoCtrl,
                      keyboardType: TextInputType.phone,
                      style: TextStyle(color: theme.primaryText),
                      decoration: InputDecoration(
                        hintText: 'Numero MoMo (ex: 06XXXXXXXX)',
                        hintStyle: TextStyle(color: theme.secondaryText),
                        prefixIcon: const Icon(Icons.phone_android, color: Color(0xFFFFAB00)),
                        filled: true,
                        fillColor: const Color(0x15FFAB00),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0x44FFAB00)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0x44FFAB00)),
                        ),
                      ),
                    )),
                    const SizedBox(height: 8),
                    Text(
                      'Le montant sera debite apres confirmation du pharmacien.',
                      style: GoogleFonts.outfit(fontSize: 11, color: theme.secondaryText, fontStyle: FontStyle.italic),
                    ),
                  ],
                  const SizedBox(height: 28),

                  // Total summary
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: theme.secondaryBackground,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: theme.alternate),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text('Sous-total ($_qty article${_qty > 1 ? 's' : ''})',
                                  style: GoogleFonts.outfit(color: theme.secondaryText, fontSize: 13),
                                  overflow: TextOverflow.ellipsis),
                            ),
                            const SizedBox(width: 8),
                            Text('$_totalPrice FCFA',
                                style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: theme.primaryText)),
                          ],
                        ),
                        Divider(height: 20, color: theme.alternate),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('TOTAL', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: theme.primaryText, fontSize: 15)),
                            Text('$_totalPrice FCFA',
                                style: GoogleFonts.outfit(fontWeight: FontWeight.w800, color: theme.primary, fontSize: 18)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(
                              _paymentMode == 'momo'
                                  ? Icons.phone_android_rounded
                                  : (_paymentMode == 'delivery_cash'
                                      ? Icons.delivery_dining_rounded
                                      : Icons.point_of_sale_rounded),
                              size: 15,
                              color: _paymentMode == 'momo'
                                  ? const Color(0xFFFFAB00)
                                  : (_paymentMode == 'delivery_cash'
                                      ? const Color(0xFF007560)
                                      : const Color(0xFF007560)),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                _paymentMode == 'momo'
                                    ? 'Paiement via Mobile Money (MoMo)'
                                    : (_paymentMode == 'delivery_cash'
                                        ? 'Paiement en espèces au livreur'
                                        : 'Paiement en espèces chez le caissier'),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.outfit(
                                  fontSize: 12,
                                  color: _paymentMode == 'momo'
                                      ? const Color(0xFFFFAB00)
                                      : (_paymentMode == 'delivery_cash'
                                          ? const Color(0xFF007560)
                                          : const Color(0xFF007560)),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  if (_errorMessage != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFEBEE),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.red.shade300),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.error_outline_rounded, color: Colors.red.shade700, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: GoogleFonts.outfit(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.red.shade800,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: () => setState(() => _errorMessage = null),
                            child: Icon(Icons.close, size: 18, color: Colors.red.shade700),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // CTA
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton3D.icon(
                      icon: _loading
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.send_rounded, size: 18),
                      label: Text(
                        _loading ? 'Envoi en cours...' : 'Envoyer la commande',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 4,
                      ),
                      onPressed: _loading ? null : () => _placeOrder(context),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(BuildContext context, IconData icon, String label) {
    final theme = FlutterFlowTheme.of(context);
    return Row(
      children: [
        Icon(icon, size: 16, color: theme.primary),
        const SizedBox(width: 6),
        Text(label, style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 14, color: theme.primaryText)),
      ],
    );
  }

  Widget _selectedPharmaChip(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: theme.primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.primary.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle_rounded, color: theme.primary, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _selectedPharmacyName ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(fontWeight: FontWeight.w600, color: theme.primaryText),
            ),
          ),
          TextButton3D(
            onPressed: () => setState(() { _selectedPharmacyId = null; _selectedPharmacyName = null; }),
            child: Text('Changer', style: GoogleFonts.outfit(color: theme.primary, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Mode Card
// ─────────────────────────────────────────────────────────────────────────────
class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.activeColor,
  });
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? activeColor;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final color = activeColor ?? theme.primary;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? color.withOpacity(0.1) : theme.secondaryBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? color : theme.alternate, width: 1.5),
        ),
        child: Column(
          children: [
            Icon(icon, color: selected ? color : theme.secondaryText, size: 24),
            const SizedBox(height: 4),
            Text(label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(
                    fontSize: 11, fontWeight: FontWeight.w600,
                    color: selected ? color : theme.secondaryText)),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Pharmacy Picker
// ─────────────────────────────────────────────────────────────────────────────
class _PharmacyPicker extends StatefulWidget {
  const _PharmacyPicker({required this.onSelected});
  final void Function(String id, String name, String phone) onSelected;

  @override
  State<_PharmacyPicker> createState() => _PharmacyPickerState();
}

class _PharmacyPickerState extends State<_PharmacyPicker> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Column(
      children: [
        Field3D(child: TextField(
          style: TextStyle(color: theme.primaryText),
          onChanged: (v) => setState(() => _search = v.toLowerCase()),
          decoration: InputDecoration(
            hintText: 'Rechercher une pharmacie...',
            hintStyle: TextStyle(color: theme.secondaryText),
            prefixIcon: Icon(Icons.search, color: theme.secondaryText),
            filled: true,
            fillColor: theme.secondaryBackground,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
          ),
        )),
        const SizedBox(height: 8),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: PharmacyDirectoryService.getMergedPharmacies(),
          builder: (ctx, snap) {
            if (snap.connectionState == ConnectionState.waiting && !snap.hasData) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final pharmaList = snap.data ?? [];
            final docs = pharmaList.where((data) {
              final name = (data['name'] as String? ?? '').toLowerCase();
              final addr = (data['address'] as String? ?? '').toLowerCase();
              return _search.isEmpty || name.contains(_search) || addr.contains(_search);
            }).toList();

            return Column(
              children: docs.map((data) {
                final id = data['id'] as String? ?? 'pharma_centrale';
                final name = data['name'] as String? ?? 'Pharmacie';
                final address = data['address'] as String? ?? '';
                final phone = (data['phone'] as String?) ?? (data['phone_number'] as String?) ?? '+242 06 719 9098';
                final isGuard = (data['is_guard'] as bool?) ?? (data['is_garde'] as bool?) ?? false;
                return _PharmaOption(
                  name: name, address: address, isGuard: isGuard,
                  onTap: () => widget.onSelected(id, name, phone),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}

class _PharmaOption extends StatelessWidget {
  const _PharmaOption({required this.name, required this.address, required this.isGuard, required this.onTap});
  final String name;
  final String address;
  final bool isGuard;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.secondaryBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.alternate),
        ),
        child: Row(
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(color: theme.primary.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
              child: Icon(Icons.local_pharmacy_rounded, color: theme.primary, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.outfit(fontWeight: FontWeight.w600, color: theme.primaryText, fontSize: 14)),
                  if (address.isNotEmpty)
                    Text(address, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.outfit(color: theme.secondaryText, fontSize: 12)),
                ],
              ),
            ),
            if (isGuard) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: Colors.green.withOpacity(0.15), borderRadius: BorderRadius.circular(20)),
                child: Text('Garde', style: GoogleFonts.outfit(color: const Color(0xFF00A884), fontSize: 11, fontWeight: FontWeight.w600)),
              ),
            ],
            const SizedBox(width: 8),
            Icon(Icons.chevron_right, color: theme.secondaryText, size: 20),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Quantity Selector
// ─────────────────────────────────────────────────────────────────────────────
class _QuantitySelector extends StatelessWidget {
  const _QuantitySelector({required this.qty, required this.onChanged});
  final int qty;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: theme.secondaryBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.alternate),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text('Quantite', style: GoogleFonts.outfit(color: theme.primaryText)),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton3D(
                icon: Icon(Icons.remove_circle_outline_rounded,
                    color: qty <= 1 ? theme.secondaryText : theme.primary, size: 28),
                onPressed: qty <= 1 ? null : () => onChanged(qty - 1),
                padding: EdgeInsets.zero, constraints: const BoxConstraints(),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text('$qty', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18, color: theme.primaryText)),
              ),
              IconButton3D(
                icon: Icon(Icons.add_circle_rounded, color: theme.primary, size: 28),
                onPressed: () => onChanged(qty + 1),
                padding: EdgeInsets.zero, constraints: const BoxConstraints(),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  ORDER RECEIPT DIALOG
// ─────────────────────────────────────────────────────────────────────────────
class OrderReceiptDialog extends StatelessWidget {
  const OrderReceiptDialog({
    super.key,
    required this.orderId,
    required this.productName,
    required this.pharmacyName,
    required this.totalPrice,
    required this.quantity,
    required this.deliveryMode,
    required this.paymentMode,
    this.momoNumber,
    this.deliveryAddress,
    this.clientName,
  });

  final String orderId;
  final String productName;
  final String pharmacyName;
  final int totalPrice;
  final int quantity;
  final String deliveryMode;
  final String paymentMode;
  final String? momoNumber;
  final String? deliveryAddress;
  final String? clientName;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final shortId = orderId.length > 8 ? orderId.substring(0, 8).toUpperCase() : orderId.toUpperCase();
    final now = DateTime.now();
    final dateStr =
        '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}  ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    String readablePaymentLabel;
    IconData paymentIcon;
    Color paymentColor;
    if (paymentMode == 'momo') {
      readablePaymentLabel = 'Mobile Money (MoMo)';
      paymentIcon = Icons.phone_android_rounded;
      paymentColor = const Color(0xFFFFAB00);
    } else if (paymentMode == 'delivery_cash') {
      readablePaymentLabel = 'Au livreur (Paiement à la livraison)';
      paymentIcon = Icons.delivery_dining_rounded;
      paymentColor = const Color(0xFF007560);
    } else {
      readablePaymentLabel = 'Chez le caissier (Comptoir / Espèces)';
      paymentIcon = Icons.point_of_sale_rounded;
      paymentColor = const Color(0xFF007560);
    }

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 380),
        decoration: BoxDecoration(color: theme.primaryBackground, borderRadius: BorderRadius.circular(24)),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Success header
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF007560), Color(0xFF00A884)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 60, height: 60,
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
                      child: const Icon(Icons.check_rounded, color: Colors.white, size: 36),
                    ),
                    const SizedBox(height: 10),
                    Text('Commande validée !',
                        style: GoogleFonts.outfit(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                    Text('Stock décrémenté et transmis à la pharmacie',
                        style: GoogleFonts.outfit(color: Colors.white70, fontSize: 12), textAlign: TextAlign.center),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Column(
                        children: [
                          Text('REÇU DE COMMANDE OFFICIEL',
                              style: GoogleFonts.outfit(fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: 1.5, color: theme.secondaryText)),
                          Text('#$shortId',
                              style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 20, color: theme.primaryText)),
                          Text(dateStr, style: GoogleFonts.outfit(fontSize: 11, color: theme.secondaryText)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Divider(color: theme.alternate),
                    _Row('Médicament', productName),
                    _Row('Pharmacie', pharmacyName),
                    _Row('Quantité', '$quantity unité${quantity > 1 ? 's' : ''}'),
                    _Row('Récupération', deliveryMode == 'delivery' ? 'Livraison à domicile' : 'Retrait en officine'),
                    if (deliveryAddress != null && deliveryAddress!.isNotEmpty)
                      _Row('Adresse', deliveryAddress!),
                    Divider(color: theme.alternate),

                    // Payment mode highlighted block
                    Container(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: paymentColor.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: paymentColor.withOpacity(0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            paymentIcon,
                            color: paymentColor,
                            size: 24,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('MODE DE PAIEMENT',
                                    style: GoogleFonts.outfit(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1, color: theme.secondaryText)),
                                Text(
                                  readablePaymentLabel,
                                  style: GoogleFonts.outfit(
                                      fontWeight: FontWeight.bold,
                                      color: paymentColor),
                                ),
                                if (momoNumber != null && momoNumber!.isNotEmpty)
                                  Text('Numéro : $momoNumber',
                                      style: GoogleFonts.outfit(fontSize: 12, color: theme.secondaryText)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Divider(color: theme.alternate),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('TOTAL RÉGLÉ',
                            style: GoogleFonts.outfit(fontWeight: FontWeight.w800, fontSize: 14, color: theme.primaryText)),
                        Text('$totalPrice FCFA',
                            style: GoogleFonts.outfit(fontWeight: FontWeight.w900, fontSize: 20, color: theme.primary)),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // ── BOUTON IMPRIMER / TÉLÉCHARGER LE REÇU ──
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton3D.icon(
                        icon: const Icon(Icons.print_rounded, size: 20),
                        label: Text(
                          'Imprimer / Télécharger le Reçu',
                          style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        onPressed: () {
                          DocumentDownloadHelper.downloadOrderReceipt(
                            context,
                            orderId: orderId,
                            productName: productName,
                            pharmacyName: pharmacyName,
                            totalPrice: totalPrice,
                            quantity: quantity,
                            deliveryMode: deliveryMode,
                            paymentMode: paymentMode,
                            momoNumber: momoNumber,
                            deliveryAddress: deliveryAddress,
                            clientName: clientName,
                            dateStr: dateStr,
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF007560),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          elevation: 2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // BOUTON FERMER
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: OutlinedButton3D(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: theme.primaryText,
                          side: BorderSide(color: theme.alternate),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: Text('Fermer', style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 110, child: Text(label, style: GoogleFonts.outfit(color: theme.secondaryText, fontSize: 13))),
          Expanded(child: Text(value, style: GoogleFonts.outfit(fontWeight: FontWeight.w600, color: theme.primaryText, fontSize: 13))),
        ],
      ),
    );
  }
}
