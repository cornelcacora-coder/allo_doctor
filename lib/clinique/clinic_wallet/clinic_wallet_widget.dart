import '/components/document_download_helper.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import '/components/header_waves_background.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/auth/role_guard.dart';
import '/components/nav_bar_clinic_widget.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'clinic_wallet_model.dart';
export 'clinic_wallet_model.dart';

class ClinicWalletWidget extends StatefulWidget {
  const ClinicWalletWidget({super.key});

  static String routeName = 'ClinicWallet';
  static String routePath = '/clinicWallet';

  @override
  State<ClinicWalletWidget> createState() => _ClinicWalletWidgetState();
}

class _ClinicWalletWidgetState extends State<ClinicWalletWidget> {
  late ClinicWalletModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => ClinicWalletModel());

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      safeSetState(() {});
      await guardRole(context, 'clinique');
    });
  }

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  double _toDouble(dynamic val) {
    if (val == null) return 0.0;
    if (val is num) return val.toDouble();
    return double.tryParse(val.toString()) ?? 0.0;
  }

  /// Boîte de dialogue pour effectuer une demande de retrait
  
  /// Boîte de dialogue pour encaisser une prestation à la clinique (Caisse)
  void _showCashCollectionDialog(BuildContext context) {
    final patientController = TextEditingController();
    final prestationController = TextEditingController(text: 'Consultation générale');
    final amountController = TextEditingController(text: '5000');
    final cashierController = TextEditingController(text: currentUserDisplayName);
    String paymentMethod = 'Chez le caissier (Espèces)';
    bool isSubmitting = false;

    final prestations = [
      'Consultation générale',
      'Consultation spécialisée',
      'Examen Laboratoire / Analyse',
      'Soins Infirmiers & Urgence',
      'Hospitalisation & Chambre',
      'Échographie / Radiologie',
    ];

    showModalBottomSheet3D(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          decoration: BoxDecoration(
            color: FlutterFlowTheme.of(context).secondaryBackground,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F8A7E).withOpacity(0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.point_of_sale_rounded, color: Color(0xFF0F8A7E)),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Encaisser une Prestation',
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: FlutterFlowTheme.of(context).primaryText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Patient
                Field3D(child: TextField(
                  controller: patientController,
                  decoration: InputDecoration(
                    labelText: 'Nom du patient *',
                    hintText: 'Ex: Jean Dupont',
                    prefixIcon: const Icon(Icons.person_outline),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                )),
                const SizedBox(height: 12),

                // Prestation
                DropdownButtonFormField<String>(
                  value: prestationController.text,
                  decoration: InputDecoration(
                    labelText: 'Type de prestation',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    prefixIcon: const Icon(Icons.medical_services_outlined),
                  ),
                  items: prestations
                      .map((p) => DropdownMenuItem(value: p, child: Text(p, style: GoogleFonts.outfit(fontSize: 13))))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setModalState(() {
                        prestationController.text = val;
                        if (val.contains('spécialisée')) amountController.text = '10000';
                        else if (val.contains('générale')) amountController.text = '5000';
                        else if (val.contains('Laboratoire')) amountController.text = '8000';
                        else if (val.contains('Hospitalisation')) amountController.text = '15000';
                        else if (val.contains('Échographie')) amountController.text = '12000';
                      });
                    }
                  },
                ),
                const SizedBox(height: 12),

                // Montant
                Field3D(child: TextField(
                  controller: amountController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Montant à encaisser (F CFA) *',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    prefixIcon: const Icon(Icons.payments_outlined),
                  ),
                )),
                const SizedBox(height: 14),

                // Personne qui encaisse (imprimée sur le reçu)
                Field3D(child: TextField(
                  controller: cashierController,
                  decoration: InputDecoration(
                    labelText: 'Votre nom (qui encaisse) *',
                    prefixIcon: const Icon(Icons.badge_outlined),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                )),
                const SizedBox(height: 14),

                // Modes de paiement
                Text(
                  'Mode de règlement :',
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: FlutterFlowTheme.of(ctx).primaryText,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    {'label': 'Chez le caissier (Espèces)', 'icon': Icons.point_of_sale_rounded},
                    {'label': 'Au livreur / Domicile', 'icon': Icons.delivery_dining_rounded},
                    {'label': 'Mobile Money (MoMo)', 'icon': Icons.phone_android_rounded},
                  ].map((mode) {
                    final isSel = paymentMethod == mode['label'];
                    return ChoiceChip(
                      avatar: Icon(mode['icon'] as IconData, size: 16, color: isSel ? Colors.white : const Color(0xFF0F8A7E)),
                      label: Text(
                        mode['label'] as String,
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          fontWeight: isSel ? FontWeight.bold : FontWeight.w500,
                          color: isSel ? Colors.white : FlutterFlowTheme.of(ctx).primaryText,
                        ),
                      ),
                      selected: isSel,
                      selectedColor: const Color(0xFF0F8A7E),
                      backgroundColor: FlutterFlowTheme.of(ctx).primaryBackground,
                      onSelected: (val) {
                        if (val) setModalState(() => paymentMethod = mode['label'] as String);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),

                // Bouton Valider
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton3D.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F8A7E),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: isSubmitting
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Icon(Icons.check_circle_outline, color: Colors.white),
                    label: Text(
                      isSubmitting ? 'Enregistrement...' : 'Encaisser & Imprimer Reçu',
                      style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    onPressed: isSubmitting
                        ? null
                        : () async {
                            final patientName = patientController.text.trim();
                            final prest = prestationController.text.trim();
                            final amount = double.tryParse(amountController.text.trim()) ?? 0.0;

                            final cashier = cashierController.text.trim();
                            if (patientName.isEmpty || amount <= 0 || cashier.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Renseignez le patient, un montant valide et votre nom.')),
                              );
                              return;
                            }

                            setModalState(() => isSubmitting = true);

                            try {
                              final uid = currentUserUid;
                              final clinicDoc = await FirebaseFirestore.instance.collection('clinique').doc(uid).get();
                              final clinicName = clinicDoc.data()?['name']?.toString() ?? 'Clinique Allô Docteur';
                              final ticketId = 'CLIN-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';

                              await FirebaseFirestore.instance.collection('clinic_transactions').add({
                                'clinic_uid': uid,
                                'clinic_name': clinicName,
                                'ticket_id': ticketId,
                                'patient_name': patientName,
                                'prestation': prest,
                                'amount': amount,
                                'payment_method': paymentMethod,
                                'status': 'completed',
                                'type': 'prestation',
                                'cashier_uid': uid,
                                'cashier_name': cashier,
                                'created_at': FieldValue.serverTimestamp(),
                              });

                              if (context.mounted) {
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Encaissement de ${amount.toStringAsFixed(0)} F CFA enregistré !'),
                                    backgroundColor: const Color(0xFF0F8A7E),
                                    action: SnackBarAction(
                                      label: 'REÇU',
                                      textColor: Colors.white,
                                      onPressed: () {
                                        DocumentDownloadHelper.downloadOrderReceipt(
                                          context,
                                          orderId: ticketId,
                                          productName: prest,
                                          quantity: 1,
                                          totalPrice: amount.toStringAsFixed(0),
                                          deliveryMode: 'Sur place',
                                          paymentMode: paymentMethod,
                                          dateStr: DateTime.now().toString().substring(0, 16),
                                          pharmacyName: clinicName,
                                          clientName: patientName,
                                          cashierName: cashier,
                                        );
                                      },
                                    ),
                                  ),
                                );
                              }
                            } catch (e) {
                              setModalState(() => isSubmitting = false);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
                                );
                              }
                            }
                          },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showWithdrawDialog(BuildContext context, double currentBalance) {
    final amountController = TextEditingController();
    final phoneController = TextEditingController();
    String operator = 'Airtel Money';

    showModalBottomSheet3D(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          decoration: BoxDecoration(
            color: FlutterFlowTheme.of(context).secondaryBackground,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Effectuer un retrait',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: FlutterFlowTheme.of(context).primaryText,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Solde disponible : ${currentBalance.toStringAsFixed(0)} F CFA',
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  color: FlutterFlowTheme.of(context).secondaryText,
                ),
              ),
              const SizedBox(height: 16),
              Field3D(child: TextField(
                controller: amountController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Montant à retirer (F CFA)',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  prefixIcon: const Icon(Icons.money),
                ),
              )),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: operator,
                decoration: InputDecoration(
                  labelText: 'Opérateur',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
                items: const [
                  DropdownMenuItem(value: 'Airtel Money', child: Text('Airtel Money')),
                  DropdownMenuItem(value: 'MTN Mobile Money', child: Text('MTN Mobile Money')),
                  DropdownMenuItem(value: 'Virement Bancaire', child: Text('Virement Bancaire')),
                ],
                onChanged: (val) {
                  if (val != null) setModalState(() => operator = val);
                },
              ),
              const SizedBox(height: 12),
              Field3D(child: TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'Numéro de téléphone / Compte',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  prefixIcon: const Icon(Icons.phone),
                ),
              )),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton3D(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF007560),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () async {
                    final amount = double.tryParse(amountController.text.trim()) ?? 0.0;
                    final phone = phoneController.text.trim();
                    if (amount <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Veuillez entrer un montant valide.')),
                      );
                      return;
                    }
                    if (amount > currentBalance) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Montant supérieur au solde disponible.')),
                      );
                      return;
                    }
                    if (phone.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Veuillez renseigner votre numéro.')),
                      );
                      return;
                    }

                    // Une seule demande en attente : un verrou est posé dans la même opération,
                    // et levé par l'administrateur quand il traite la demande.
                    final db = FirebaseFirestore.instance;
                    final lockRef = db.collection('withdrawal_locks').doc(currentUserUid);
                    if ((await lockRef.get()).exists) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                            content: Text('Une demande de retrait est déjà en cours de traitement.')));
                      }
                      return;
                    }
                    final wRef = db.collection('withdrawals').doc();
                    final wBatch = db.batch();
                    wBatch.set(wRef, {
                      'clinic_uid': currentUserUid,
                      'amount': amount,
                      'operator': operator,
                      'phone': phone,
                      'status': 'pending',
                      'created_at': FieldValue.serverTimestamp(),
                    });
                    wBatch.set(lockRef, {'withdrawal_id': wRef.id, 'created_at': FieldValue.serverTimestamp()});
                    await wBatch.commit();

                    if (ctx.mounted) Navigator.pop(ctx);

                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Demande de retrait enregistrée avec succès.')),
                      );
                    }
                  },
                  child: Text(
                    'Confirmer le retrait',
                    style: GoogleFonts.outfit(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = currentUserUid;

    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(150.0),
          child: AppBar(
            backgroundColor: Colors.transparent,
          flexibleSpace: const HeaderWavesBackground(),
            automaticallyImplyLeading: false,
            title: Column(
              mainAxisSize: MainAxisSize.max,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.max,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Ma Caisse',
                      style: FlutterFlowTheme.of(context).bodyMedium.override(
                            font: GoogleFonts.outfit(
                              fontWeight: FontWeight.w600,
                              fontStyle: FlutterFlowTheme.of(context)
                                  .bodyMedium
                                  .fontStyle,
                            ),
                            color: FlutterFlowTheme.of(context).onPrimary,
                            fontSize: 18.0,
                            letterSpacing: 0.0,
                            lineHeight: 1.5,
                          ),
                    ),
                    Icon(
                      Icons.account_balance_wallet_outlined,
                      color: FlutterFlowTheme.of(context).secondaryBackground,
                      size: 24.0,
                    ),
                  ],
                ),
                Text(
                  'Solde Total',
                  style: FlutterFlowTheme.of(context).bodySmall.override(
                        font: GoogleFonts.outfit(
                          fontWeight:
                              FlutterFlowTheme.of(context).bodySmall.fontWeight,
                          fontStyle:
                              FlutterFlowTheme.of(context).bodySmall.fontStyle,
                        ),
                        color: FlutterFlowTheme.of(context).onprimary80,
                        letterSpacing: 0.0,
                        lineHeight: 1.5,
                      ),
                ),
                // ─── Solde Total dynamique ───
                StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('appointments')
                      .where('clinic_uid', isEqualTo: uid)
                      .snapshots(),
                  builder: (context, aptSnap) {
                    double totalRecettes = 0.0;
                    if (aptSnap.hasData) {
                      for (final doc in aptSnap.data!.docs) {
                        final data = doc.data();
                        final status = (data['status'] as String? ?? '').toLowerCase();
                        if (status == 'completed' || status == 'terminé' || status == 'done') {
                          totalRecettes += _toDouble(data['amount_paid'] ?? 0);
                        }
                      }
                    }

                    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: FirebaseFirestore.instance
                          .collection('withdrawals')
                          .where('clinic_uid', isEqualTo: uid)
                          .snapshots(),
                      builder: (context, withSnap) {
                        double totalRetraits = 0.0;
                        if (withSnap.hasData) {
                          for (final doc in withSnap.data!.docs) {
                            final data = doc.data();
                            final status = (data['status'] as String? ?? '').toLowerCase();
                            if (status == 'approved' || status == 'completed' || status == 'pending' || status == 'paid') {
                              totalRetraits += _toDouble(data['amount']);
                            }
                          }
                        }

                        final solde = (totalRecettes - totalRetraits) > 0 ? (totalRecettes - totalRetraits) : 0.0;

                        return Text(
                          '${solde.toStringAsFixed(0)}F',
                          style: FlutterFlowTheme.of(context).bodyMedium.override(
                                font: GoogleFonts.outfit(
                                  fontWeight: FontWeight.bold,
                                  fontStyle: FlutterFlowTheme.of(context)
                                      .bodyMedium
                                      .fontStyle,
                                ),
                                color: Colors.white,
                                fontSize: 32.0,
                                letterSpacing: 0.0,
                                lineHeight: 1.4,
                              ),
                        );
                      },
                    );
                  },
                ),
              ].divide(const SizedBox(height: 10.0)),
            ),
            actions: const [],
            centerTitle: false,
            toolbarHeight: double.infinity,
            elevation: 4.0,
          ),
        ),
        body: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ─── Bouton Effectuer un retrait ───
                  StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance
                        .collection('appointments')
                        .where('clinic_uid', isEqualTo: uid)
                        .snapshots(),
                    builder: (context, snap) {
                      double currentBalance = 0;
                      if (snap.hasData) {
                        for (final d in snap.data!.docs) {
                          final status = (d.data()['status'] as String? ?? '').toLowerCase();
                          if (status == 'completed' || status == 'terminé' || status == 'done') {
                            currentBalance += _toDouble(d.data()['amount_paid'] ?? 0);
                          }
                        }
                      }

                      return Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () => _showCashCollectionDialog(context),
                              child: Container(
                                height: 46.0,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [Color(0xFF007560), Color(0xFF00A884)],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: BorderRadius.circular(10.0),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF007560).withOpacity(0.25),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.point_of_sale_rounded, color: Colors.white, size: 18.0),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Encaisser Prestation',
                                      style: GoogleFonts.outfit(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: InkWell(
                              onTap: () => _showWithdrawDialog(context, currentBalance),
                              child: Container(
                                height: 46.0,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      const Color(0xFF584814),
                                      FlutterFlowTheme.of(context).warning,
                                    ],
                                    stops: const [0.0, 1.0],
                                    begin: AlignmentDirectional.topEnd,
                                    end: AlignmentDirectional.bottomStart,
                                  ),
                                  borderRadius: BorderRadius.circular(10.0),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.arrow_downward_outlined, color: Colors.white, size: 17.0),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Effectuer Retrait',
                                      style: GoogleFonts.outfit(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 24.0),

                  // ─── TABLEAU DE BORD : Mon Personnel ───
                  Text(
                    'TABLEAU DE BORD',
                    style: FlutterFlowTheme.of(context).labelLarge.override(
                          font: GoogleFonts.outfit(
                            fontWeight: FontWeight.bold,
                          ),
                          color: FlutterFlowTheme.of(context).secondaryText,
                          letterSpacing: 0.0,
                        ),
                  ),
                  const SizedBox(height: 12.0),

                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: FlutterFlowTheme.of(context).secondaryBackground,
                      borderRadius: BorderRadius.circular(12.0),
                      border: Border.all(
                        color: FlutterFlowTheme.of(context).alternate,
                      ),
                    ),
                    padding: const EdgeInsets.all(14.0),
                    child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: uid.isNotEmpty
                          ? FirebaseFirestore.instance
                              .collection('clinics')
                              .doc(uid)
                              .collection('staff')
                              .snapshots()
                          : null,
                      builder: (context, staffSnap) {
                        int medecinCount = 0;
                        int laboCount = 0;
                        int adminCount = 0;

                        if (staffSnap.hasData) {
                          for (final doc in staffSnap.data!.docs) {
                            final spec = (doc.data()['specialty'] as String? ?? '').toLowerCase();
                            if (spec.contains('medecin') || spec.contains('généraliste') || spec.contains('docteur')) {
                              medecinCount++;
                            } else if (spec.contains('labo') || spec.contains('biologiste')) {
                              laboCount++;
                            } else {
                              adminCount++;
                            }
                          }
                        }

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Mon Personnel',
                              style: FlutterFlowTheme.of(context).headlineSmall.override(
                                    font: GoogleFonts.outfit(
                                      fontWeight: FontWeight.w600,
                                    ),
                                    color: FlutterFlowTheme.of(context).primaryText,
                                    fontSize: 14.0,
                                  ),
                            ),
                            const SizedBox(height: 12),
                            _buildCountRow(
                              context,
                              icon: Icons.medical_services_outlined,
                              label: 'MÉDECINS',
                              count: '$medecinCount',
                            ),
                            const SizedBox(height: 10),
                            _buildCountRow(
                              context,
                              icon: Icons.biotech,
                              label: 'LABORANTINS',
                              count: '$laboCount',
                            ),
                            const SizedBox(height: 10),
                            _buildCountRow(
                              context,
                              icon: Icons.security_outlined,
                              label: 'ADMINISTRATEURS',
                              count: '$adminCount',
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16.0),

                  // ─── Opérations : Consultations, Examens, Ordonnances ───
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: FlutterFlowTheme.of(context).secondaryBackground,
                      borderRadius: BorderRadius.circular(12.0),
                      border: Border.all(
                        color: FlutterFlowTheme.of(context).alternate,
                      ),
                    ),
                    padding: const EdgeInsets.all(14.0),
                    child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: FirebaseFirestore.instance
                          .collection('appointments')
                          .where('clinic_uid', isEqualTo: uid)
                          .snapshots(),
                      builder: (context, aptSnap) {
                        final aptDocs = aptSnap.data?.docs ?? [];
                        final consultCount = aptDocs.length;
                        final prescriptCount = aptDocs.where((d) => d.data()['prescription'] != null).length;

                        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                          stream: FirebaseFirestore.instance
                              .collection('lab_orders')
                              .where('clinic_uid', isEqualTo: uid)
                              .snapshots(),
                          builder: (context, labSnap) {
                            // Seuls les examens payés ou terminés.
                            final labCount = (labSnap.data?.docs ?? [])
                                .where((d) => d.data()['paid'] == true || (d.data()['status'] ?? '') == 'done')
                                .length;

                            return Column(
                              children: [
                                _buildCountRow(
                                  context,
                                  icon: Icons.calendar_today,
                                  label: 'CONSULTATIONS',
                                  count: '$consultCount',
                                ),
                                const SizedBox(height: 10),
                                _buildCountRow(
                                  context,
                                  icon: Icons.science_outlined,
                                  label: 'EXAMENS & ANALYSES',
                                  count: '$labCount',
                                ),
                                const SizedBox(height: 10),
                                _buildCountRow(
                                  context,
                                  icon: Icons.assignment_outlined,
                                  label: 'ORDONNANCES ÉMISES',
                                  count: '$prescriptCount',
                                ),
                              ],
                            );
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24.0),

                  // ─── Cashflow : Recette et Retrait ───
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: FlutterFlowTheme.of(context).secondaryBackground,
                      borderRadius: BorderRadius.circular(12.0),
                      border: Border.all(
                        color: FlutterFlowTheme.of(context).alternate,
                      ),
                    ),
                    padding: const EdgeInsets.all(14.0),
                    child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: FirebaseFirestore.instance
                          .collection('appointments')
                          .where('clinic_uid', isEqualTo: uid)
                          .snapshots(),
                      builder: (context, aptSnap) {
                        double recette = 0.0;
                        if (aptSnap.hasData) {
                          for (final d in aptSnap.data!.docs) {
                            final status = (d.data()['status'] as String? ?? '').toLowerCase();
                            if (status == 'completed' || status == 'terminé' || status == 'done') {
                              recette += _toDouble(d.data()['amount_paid'] ?? 0);
                            }
                          }
                        }

                        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                          stream: FirebaseFirestore.instance
                              .collection('withdrawals')
                              .where('clinic_uid', isEqualTo: uid)
                              .snapshots(),
                          builder: (context, withSnap) {
                            double retrait = 0.0;
                            if (withSnap.hasData) {
                              for (final d in withSnap.data!.docs) {
                                if ((d.data()['status'] ?? '') == 'rejected') continue;
                                retrait += _toDouble(d.data()['amount']);
                              }
                            }

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Cashflow',
                                  style: FlutterFlowTheme.of(context).headlineSmall.override(
                                        font: GoogleFonts.outfit(
                                          fontWeight: FontWeight.w600,
                                        ),
                                        color: FlutterFlowTheme.of(context).primaryText,
                                        fontSize: 14.0,
                                      ),
                                ),
                                const SizedBox(height: 12),
                                _buildCashflowRow(
                                  context,
                                  icon: Icons.sync_alt,
                                  label: 'RECETTE',
                                  amount: '${recette.toStringAsFixed(0)}F',
                                ),
                                const SizedBox(height: 10),
                                _buildCashflowRow(
                                  context,
                                  icon: Icons.check_circle_outline,
                                  label: 'RETRAIT',
                                  amount: '${retrait.toStringAsFixed(0)}F',
                                ),
                              ],
                            );
                          },
                        );
                      },
                    ),
                  ),

                  
                  const SizedBox(height: 24.0),

                  // ─── Dernières Transactions & Reçus ───
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: FlutterFlowTheme.of(context).secondaryBackground,
                      borderRadius: BorderRadius.circular(12.0),
                      border: Border.all(
                        color: FlutterFlowTheme.of(context).alternate,
                      ),
                    ),
                    padding: const EdgeInsets.all(14.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Transactions & Reçus de Caisse',
                              style: FlutterFlowTheme.of(context).headlineSmall.override(
                                    font: GoogleFonts.outfit(
                                      fontWeight: FontWeight.w600,
                                    ),
                                    color: FlutterFlowTheme.of(context).primaryText,
                                    fontSize: 14.0,
                                  ),
                            ),
                            Icon(Icons.receipt_long_rounded, color: const Color(0xFF0F8A7E), size: 20),
                          ],
                        ),
                        const SizedBox(height: 12),
                        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                          stream: FirebaseFirestore.instance
                              .collection('clinic_transactions')
                              .where('clinic_uid', isEqualTo: uid)
                              .snapshots(),
                          builder: (context, transSnap) {
                            if (!transSnap.hasData) {
                              return const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(12),
                                  child: CircularProgressIndicator(color: Color(0xFF0F8A7E)),
                                ),
                              );
                            }

                            final docs = transSnap.data!.docs.toList();
                            docs.sort((a, b) {
                              final ta = (a.data()['created_at'] as Timestamp?)?.toDate() ?? DateTime.fromMillisecondsSinceEpoch(0);
                              final tb = (b.data()['created_at'] as Timestamp?)?.toDate() ?? DateTime.fromMillisecondsSinceEpoch(0);
                              return tb.compareTo(ta);
                            });

                            if (docs.isEmpty) {
                              return Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    children: [
                                      Icon(Icons.receipt_outlined, color: Colors.grey.shade400, size: 36),
                                      const SizedBox(height: 6),
                                      Text(
                                        'Aucun encaissement pour le moment',
                                        style: GoogleFonts.outfit(color: Colors.grey, fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }

                            return ListView3D.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: docs.length > 10 ? 10 : docs.length,
                              separatorBuilder: (_, __) => const Divider(height: 12),
                              itemBuilder: (context, idx) {
                                final d = docs[idx].data();
                                final patient = d['patient_name']?.toString() ?? 'Patient';
                                final prest = d['prestation']?.toString() ?? 'Prestation';
                                final amt = (d['amount'] as num?)?.toDouble() ?? 0.0;
                                final mode = d['payment_method']?.toString() ?? 'Espèces';
                                final ticketId = d['ticket_id']?.toString() ?? 'TICKET';
                                final clinic = d['clinic_name']?.toString() ?? 'Clinique Allô Docteur';
                                final ts = (d['created_at'] as Timestamp?)?.toDate();
                                final dateStr = ts != null
                                    ? '${ts.day.toString().padLeft(2, '0')}/${ts.month.toString().padLeft(2, '0')}/${ts.year} ${ts.hour.toString().padLeft(2, '0')}:${ts.minute.toString().padLeft(2, '0')}'
                                    : 'Aujourd\'hui';

                                return Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            prest,
                                            style: GoogleFonts.outfit(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                              color: FlutterFlowTheme.of(context).primaryText,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'Patient : $patient • $dateStr'
                                            '${(d['cashier_name'] ?? '').toString().isEmpty ? '' : '\nEncaissé par ${d['cashier_name']}'}',
                                            style: GoogleFonts.outfit(
                                              fontSize: 11,
                                              color: FlutterFlowTheme.of(context).secondaryText,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF0F8A7E).withOpacity(0.1),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              mode,
                                              style: GoogleFonts.outfit(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w600,
                                                color: const Color(0xFF0F8A7E),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          '+${amt.toStringAsFixed(0)} F',
                                          style: GoogleFonts.outfit(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: const Color(0xFF0F8A7E),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        IconButton3D(
                                          icon: const Icon(Icons.print_outlined, size: 20, color: Color(0xFF0F8A7E)),
                                          tooltip: 'Imprimer le reçu',
                                          onPressed: () {
                                            DocumentDownloadHelper.downloadOrderReceipt(
                                              context,
                                              orderId: ticketId,
                                              productName: prest,
                                              quantity: 1,
                                              totalPrice: amt.toStringAsFixed(0),
                                              deliveryMode: 'Sur place',
                                              paymentMode: mode,
                                              dateStr: dateStr,
                                              pharmacyName: clinic,
                                              clientName: patient,
                                              cashierName: d['cashier_name']?.toString(),
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                  ],
                                );
                              },
                            );
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 100.0), // Marge pour la barre de navigation
                ],
              ),
            ),

            // ─── NavBar Flottante ───
            Align(
              alignment: AlignmentDirectional.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.all(10.0),
                child: wrapWithModel(
                  model: _model.navBarClinicModel,
                  updateCallback: () => safeSetState(() {}),
                  child: const NavBarClinicWidget(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCountRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String count,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: FlutterFlowTheme.of(context).primaryBackground,
        borderRadius: BorderRadius.circular(8.0),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, color: FlutterFlowTheme.of(context).tertiary, size: 20.0),
              const SizedBox(width: 8.0),
              Text(
                label,
                style: GoogleFonts.outfit(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w500,
                  color: FlutterFlowTheme.of(context).tertiary,
                ),
              ),
            ],
          ),
          Container(
            decoration: BoxDecoration(
              color: FlutterFlowTheme.of(context).accent2,
              borderRadius: BorderRadius.circular(6.0),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.0),
            child: Text(
              count,
              style: GoogleFonts.outfit(
                fontSize: 12.0,
                fontWeight: FontWeight.w600,
                color: FlutterFlowTheme.of(context).success,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCashflowRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String amount,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: FlutterFlowTheme.of(context).primaryBackground,
        borderRadius: BorderRadius.circular(8.0),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, color: const Color(0xFF0F8A7E), size: 20.0),
              const SizedBox(width: 8.0),
              Text(
                label,
                style: GoogleFonts.outfit(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF0F8A7E),
                ),
              ),
            ],
          ),
          Container(
            decoration: BoxDecoration(
              color: FlutterFlowTheme.of(context).accent2,
              borderRadius: BorderRadius.circular(6.0),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.0),
            child: Text(
              amount,
              style: GoogleFonts.outfit(
                fontSize: 12.0,
                fontWeight: FontWeight.w600,
                color: FlutterFlowTheme.of(context).success,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
