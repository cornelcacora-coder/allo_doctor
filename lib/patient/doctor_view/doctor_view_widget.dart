import '/components/avatar_image_widget.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/anim3d.dart';
import '/components/get_medical_appointment_widget.dart';
import '/components/universal_chat_sheet.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/auth/firebase_auth/auth_util.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import 'doctor_view_model.dart';
export 'doctor_view_model.dart';

class DoctorViewWidget extends StatefulWidget {
  const DoctorViewWidget({
    super.key,
    this.doctorName,
    this.specialty,
    this.city,
    this.phone,
    this.photoUrl,
    this.docNumber,
    this.doctorId,
    this.isAvailable,
    this.unavailabilityReason,
    this.availableAt,
  });

  final String? doctorName;
  final String? specialty;
  final String? city;
  final String? phone;
  final String? photoUrl;
  final String? docNumber;
  final String? doctorId;
  final String? isAvailable;
  final String? unavailabilityReason;
  final String? availableAt;

  static String routeName = 'DoctorView';
  static String routePath = '/doctorView';

  @override
  State<DoctorViewWidget> createState() => _DoctorViewWidgetState();
}

class _DoctorViewWidgetState extends State<DoctorViewWidget> {
  void _showDoctorMoreOptions(BuildContext context, String docId, String docName, String? phone) {
    showModalBottomSheet3D(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.rate_review_rounded, color: Color(0xFF0F8A7E)),
                title: Text('Laisser un avis', style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
                subtitle: const Text('Partagez votre expérience avec ce praticien'),
                onTap: () {
                  Navigator.pop(ctx);
                  _openAddReviewSheet(context, docId, docName);
                },
              ),
              if (phone != null && phone.trim().isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.phone_rounded, color: Color(0xFF00A884)),
                  title: Text('Appeler le cabinet', style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
                  subtitle: Text(phone),
                  onTap: () {
                    Navigator.pop(ctx);
                    _callPhone(phone);
                  },
                ),
              ListTile(
                leading: const Icon(Icons.share_rounded, color: Color(0xFF007560)),
                title: Text('Partager le profil', style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
                subtitle: const Text('Recommander ce praticien à un proche'),
                onTap: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Lien du profil du Dr. $docName copié !'),
                      backgroundColor: const Color(0xFF0F8A7E),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  late DoctorViewModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  static const Color _green = Color(0xFF00A884);
  static const Color _darkGreen = Color(0xFF007560);

  String _selectedOfferTab = 'services'; // 'services' ou 'examens'

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => DoctorViewModel());
    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  String get _effectiveDocId {
    if (widget.doctorId != null && widget.doctorId!.trim().isNotEmpty) {
      return widget.doctorId!.trim();
    }
    if (widget.docNumber != null && widget.docNumber!.trim().isNotEmpty) {
      return widget.docNumber!.trim();
    }
    return '';
  }

  Future<void> _callPhone(String phone) async {
    final p = phone.replaceAll(' ', '');
    if (p.isNotEmpty) {
      final uri = Uri.parse('tel:$p');
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Impossible de composer ce numéro')),
        );
      }
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Numéro de téléphone non renseigné')),
      );
    }
  }

  Future<void> _openBooking(bool doctorIsAvailable, String reason, String returnTime, String docName,
      {Map<String, dynamic>? prestation}) async {
    if (!doctorIsAvailable) {
      final bool? continueBooking = await showDialog3D<bool>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.event_busy_rounded, color: Color(0xFFE53935)),
              const SizedBox(width: 8),
              Text(
                'Médecin indisponible',
                style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Le Dr. $docName est actuellement indisponible.',
                style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              if (reason.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text('Motif : $reason', style: GoogleFonts.outfit(fontSize: 13, color: Colors.grey.shade700)),
              ],
              if (returnTime.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text('Moment de reprise : $returnTime',
                    style: GoogleFonts.outfit(fontSize: 13, color: const Color(0xFF00A884), fontWeight: FontWeight.bold)),
              ],
              const SizedBox(height: 12),
              Text(
                'Souhaitez-vous quand même planifier un rendez-vous pour une date ultérieure à son retour ?',
                style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ),
          actions: [
            TextButton3D(
              onPressed: () => Navigator.pop(dialogCtx, false),
              child: Text('Annuler', style: GoogleFonts.outfit(color: Colors.grey.shade600)),
            ),
            ElevatedButton3D(
              onPressed: () => Navigator.pop(dialogCtx, true),
              style: ElevatedButton.styleFrom(backgroundColor: _darkGreen),
              child: Text('Planifier quand même', style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );

      if (continueBooking != true) return;
    }

    if (!mounted) return;
    await showModalBottomSheet3D(
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      enableDrag: false,
      context: context,
      builder: (context) {
        return GestureDetector(
          onTap: () {
            FocusScope.of(context).unfocus();
            FocusManager.instance.primaryFocus?.unfocus();
          },
          child: Padding(
            padding: MediaQuery.viewInsetsOf(context),
            child: GetMedicalAppointmentWidget(
              isDoctorView: true,
              doctorName: docName,
              doctorId: _effectiveDocId,
              initialPrestation: prestation,
            ),
          ),
        );
      },
    ).then((value) => safeSetState(() {}));
  }

  void _openAddReviewSheet(BuildContext context, String docId, String docName) {
    if (!loggedIn || currentUserUid.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Veuillez vous connecter pour laisser un avis sur le Dr. $docName.'),
          backgroundColor: const Color(0xFFE53935),
          action: SnackBarAction(
            label: 'Se connecter',
            textColor: Colors.white,
            onPressed: () => context.pushNamed('LoginPatient'),
          ),
        ),
      );
      return;
    }

    showModalBottomSheet3D(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _AddReviewBottomSheet(
        doctorId: docId,
        doctorName: docName,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final effectiveDocId = _effectiveDocId;

    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: const Color(0xFFF5F7FA),
        body: Stack(
          children: [
            // ── VAGUES VERTES DU HAUT ─────────────────────────────
            CustomPaint(
              painter: _DoctorWavesPainter(),
              size: Size(MediaQuery.of(context).size.width, 260),
              child: const SizedBox.expand(),
            ),

            SafeArea(
              child: Column(
                children: [
                  // ── BARRE DE NAVIGATION SUPÉRIEURE ────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        InkWell(
                          onTap: () => context.safePop(),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            width: 38.0,
                            height: 38.0,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.22),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.4),
                                width: 1.0,
                              ),
                            ),
                            child: const Icon(
                              Icons.arrow_back_ios_new,
                              color: Colors.white,
                              size: 18.0,
                            ),
                          ),
                        ),
                        Flexible(
                          child: Text(
                            widget.doctorName ?? 'Docteur',
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 16.0,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => _showDoctorMoreOptions(context, effectiveDocId, widget.doctorName ?? 'Docteur', widget.phone),
                          child: Container(
                            width: 38.0,
                            height: 38.0,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.22),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.4),
                                width: 1.0,
                              ),
                            ),
                            child: const Icon(
                              Icons.more_vert_rounded,
                              color: Colors.white,
                              size: 20.0,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ── CONTENU SCROLLABLE DYNAMIQUE ──────────────
                  Expanded(
                    child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                      stream: effectiveDocId.isNotEmpty
                          ? FirebaseFirestore.instance.collection('practitioners').doc(effectiveDocId).snapshots()
                          : null,
                      builder: (context, docSnap) {
                        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                          stream: effectiveDocId.isNotEmpty
                              ? FirebaseFirestore.instance.collection('users').doc(effectiveDocId).snapshots()
                              : null,
                          builder: (context, userSnap) {
                            final pracData = docSnap.data?.data() ?? {};
                            final userData = userSnap.data?.data() ?? {};

                            // Fusion intelligente praticien + utilisateur
                            final Map<String, dynamic> docData = <String, dynamic>{
                              ...pracData,
                            };
                            userData.forEach((key, value) {
                              if (value != null && value.toString().trim().isNotEmpty) {
                                if (docData[key] == null || docData[key].toString().trim().isEmpty) {
                                  docData[key] = value;
                                } else if (key == 'languages' ||
                                    key == 'langues' ||
                                    key == 'city' ||
                                    key == 'ville' ||
                                    key == 'slots' ||
                                    key == 'hours' ||
                                    key == 'feeTeleconsult' ||
                                    key == 'feeHome' ||
                                    key == 'specialty' ||
                                    key == 'speciality' ||
                                    key == 'bio' ||
                                    key == 'about') {
                                  docData[key] = value;
                                }
                              }
                            });

                        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                          stream: effectiveDocId.isNotEmpty
                              ? FirebaseFirestore.instance
                                  .collection('practitioners')
                                  .doc(effectiveDocId)
                                  .collection('reviews')
                                  .orderBy('createdAt', descending: true)
                                  .snapshots()
                              : null,
                          builder: (context, reviewsSnap) {
                            final reviewDocs = reviewsSnap.data?.docs ?? [];

                            // Extraction dynamique des données médecin
                            final docName = (docData?['name'] as String?)?.trim().isNotEmpty == true
                                ? (docData!['name'] as String).trim()
                                : (docData?['displayName'] as String?)?.trim().isNotEmpty == true
                                    ? (docData!['displayName'] as String).trim()
                                    : (widget.doctorName ?? 'Docteur').trim();

                            final specialty = (docData?['speciality'] as String?)?.trim().isNotEmpty == true
                                ? (docData!['speciality'] as String).trim()
                                : (docData?['specialty'] as String?)?.trim().isNotEmpty == true
                                    ? (docData!['specialty'] as String).trim()
                                    : (widget.specialty ?? 'Médecin Généraliste').trim();

                            final city = (docData?['city'] as String?)?.trim().isNotEmpty == true
                                ? (docData!['city'] as String).trim()
                                : (widget.city ?? 'Brazzaville').trim();

                            final photoUrl = (docData?['photo_url'] as String?)?.trim().isNotEmpty == true
                                ? (docData!['photo_url'] as String).trim()
                                : (docData?['photoUrl'] as String?)?.trim().isNotEmpty == true
                                    ? (docData!['photoUrl'] as String).trim()
                                    : (widget.photoUrl ?? '').trim();

                            final phone = (docData?['phone'] as String?)?.trim().isNotEmpty == true
                                ? (docData!['phone'] as String).trim()
                                : (docData?['phoneNumber'] as String?)?.trim().isNotEmpty == true
                                    ? (docData!['phoneNumber'] as String).trim()
                                    : (widget.phone ?? '').trim();

                            final bool doctorIsAvailable = docData != null
                                ? ((docData['is_available'] as bool?) ?? true)
                                : (widget.isAvailable != 'false');

                            final String reason = (docData?['unavailability_reason'] as String?)?.trim() ??
                                (widget.unavailabilityReason ?? '').trim();
                            final String returnTime = (docData?['available_at'] as String?)?.trim() ??
                                (widget.availableAt ?? '').trim();

                            // Calcul Note & Avis
                            final int reviewsCount = reviewDocs.isNotEmpty
                                ? reviewDocs.length
                                : ((docData?['reviews_count'] as num?)?.toInt() ??
                                    (docData?['reviewsCount'] as num?)?.toInt() ??
                                    0);

                            double avgRating = 5.0;
                            if (reviewDocs.isNotEmpty) {
                              double sum = 0.0;
                              for (var r in reviewDocs) {
                                sum += ((r.data()['rating'] as num?)?.toDouble() ?? 5.0);
                              }
                              avgRating = sum / reviewDocs.length;
                            } else if (docData?['rating'] != null) {
                              avgRating = (docData!['rating'] as num).toDouble();
                            }

                            final String ratingStr = reviewsCount > 0
                                ? avgRating.toStringAsFixed(1)
                                : (docData?['rating'] != null
                                    ? (docData!['rating'] as num).toDouble().toStringAsFixed(1)
                                    : '5.0');

                            final slots = (docData?['slots'] as String?)?.trim();
                            final hours = (docData?['hours'] as String?)?.trim();
                            final horaires = (docData?['horaires'] as String?)?.trim();
                            final String horairesStr = (slots?.isNotEmpty == true)
                                ? slots!
                                : (hours?.isNotEmpty == true)
                                    ? hours!
                                    : (horaires?.isNotEmpty == true)
                                        ? horaires!
                                        : '8h - 18h';

                            return SingleChildScrollView(
                              physics: const BouncingScrollPhysics(),
                              child: Column(
                                children: [
                                  const SizedBox(height: 10),

                                  // Avatar + Nom + Badge
                                  _buildProfileSection(docName, specialty, photoUrl),

                                  const SizedBox(height: 16),

                                  // 3 Cartes Stats DYNAMIQUES (Note, Horaires, Avis)
                                  _buildStatsSection(
                                    context: context,
                                    docId: effectiveDocId,
                                    docName: docName,
                                    rating: ratingStr,
                                    horaires: horairesStr,
                                    reviewsCount: reviewsCount.toString(),
                                  ),

                                  const SizedBox(height: 16),

                                  // Boutons d'Action (Message + Appeler + Disponibilité)
                                  _buildActionButtons(
                                    docId: effectiveDocId,
                                    docName: docName,
                                    phone: phone,
                                    isAvailable: doctorIsAvailable,
                                  ),

                                  const SizedBox(height: 16),

                                  // Carte "À propos"
                                  _buildServicesAndExamsSection(
                                    context: context,
                                    docData: docData,
                                    docName: docName,
                                    doctorIsAvailable: doctorIsAvailable,
                                    reason: reason,
                                    returnTime: returnTime,
                                  ),
                                  const SizedBox(height: 14),
                                  _buildAboutSection(docData, specialty, city),

                                  const SizedBox(height: 14),

                                  // Carte "Tarifs"
                                  _buildPricingSection(docData),

                                  const SizedBox(height: 14),

                                  // Carte "Horaires & Langues"
                                  _buildScheduleAndLanguagesSection(docData, city),

                                  const SizedBox(height: 14),

                                  // SECTION AVIS DES PATIENTS (Interactive & Dynamique)
                                  _buildReviewsSection(
                                    context: context,
                                    docId: effectiveDocId,
                                    docName: docName,
                                    reviews: reviewDocs,
                                    avgRating: avgRating,
                                  ),

                                  const SizedBox(height: 100),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
                ],
              ),
            ),

            // ── BOUTON FLOTTANT FIXE EN BAS "RÉSERVER" ──────────
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                top: false,
                bottom: true,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 16,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  stream: effectiveDocId.isNotEmpty
                      ? FirebaseFirestore.instance.collection('practitioners').doc(effectiveDocId).snapshots()
                      : null,
                  builder: (context, docSnap) {
                    final data = docSnap.data?.data();
                    final bool doctorIsAvailable = data != null
                        ? ((data['is_available'] as bool?) ?? true)
                        : (widget.isAvailable != 'false');
                    final String reason = (data?['unavailability_reason'] as String?) ?? widget.unavailabilityReason ?? '';
                    final String returnTime = (data?['available_at'] as String?) ?? widget.availableAt ?? '';
                    final String name = (data?['name'] as String?) ?? widget.doctorName ?? 'Docteur';

                    return SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton3D(
                        onPressed: () => _openBooking(doctorIsAvailable, reason, returnTime, name),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _darkGreen,
                          foregroundColor: Colors.white,
                          elevation: 4,
                          shadowColor: _green.withValues(alpha: 0.35),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.calendar_month_rounded, color: Colors.white, size: 20),
                            const SizedBox(width: 10),
                            Text(
                              'Prendre Rendez-vous',
                              style: GoogleFonts.outfit(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // SECTION PROFIL
  // ══════════════════════════════════════════════════════════════
  Widget _buildProfileSection(String name, String specialty, String photoUrl) {
    return Column(
      children: [
        Stack(
          alignment: Alignment.bottomRight,
          children: [
            Container(
              width: 100.0,
              height: 100.0,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                border: Border.all(color: Colors.white, width: 3.5),
                boxShadow: [
                  BoxShadow(
                    color: _darkGreen.withValues(alpha: 0.25),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ClipOval(
                child: AvatarImageWidget(
                  imageUrl: photoUrl,
                  fit: BoxFit.cover,
                  placeholder: _buildAvatarFallback(name),
                ),
              ),
            ),
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: _green,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2.5),
              ),
              child: const Icon(Icons.check, color: Colors.white, size: 14),
            ),
          ],
        ),

        const SizedBox(height: 10),

        // Nom du médecin
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Text(
            name.isNotEmpty ? name : 'Dr. Médecin',
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: 20.0,
              fontWeight: FontWeight.w900,
              color: const Color(0xFF0D2B1F),
              letterSpacing: -0.3,
            ),
          ),
        ),

        const SizedBox(height: 6),

        // Pill spécialité & certification
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 5.0),
          decoration: BoxDecoration(
            color: const Color(0xFFE6F7F1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _green.withValues(alpha: 0.3), width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.verified_rounded, color: _green, size: 14),
              const SizedBox(width: 5),
              Text(
                specialty.isNotEmpty ? specialty : 'Médecin Certifié',
                style: GoogleFonts.outfit(
                  color: _green,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAvatarFallback(String name) {
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'D';
    return Container(
      color: const Color(0xFFE8F5F0),
      child: Center(
        child: Text(
          initial,
          style: GoogleFonts.outfit(
            color: _green,
            fontSize: 36.0,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // CARTES STATS (Note, Horaires, Avis) - DYNAMIQUES & CLIQUABLES
  // ══════════════════════════════════════════════════════════════
  Widget _buildStatsSection({
    required BuildContext context,
    required String docId,
    required String docName,
    required String rating,
    required String horaires,
    required String reviewsCount,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Row(
        children: [
          _buildStatCard(
            icon: Icons.star_rounded,
            count: rating,
            label: 'Note',
            color: const Color(0xFFFFA000),
            onTap: () => _openAddReviewSheet(context, docId, docName),
          ),
          const SizedBox(width: 10),
          _buildStatCard(
            icon: Icons.access_time_rounded,
            count: horaires,
            label: 'Horaires',
            color: _green,
          ),
          const SizedBox(width: 10),
          _buildStatCard(
            icon: Icons.chat_bubble_outline_rounded,
            count: reviewsCount,
            label: 'Avis patients',
            color: const Color(0xFF00C880),
            onTap: () => _openAddReviewSheet(context, docId, docName),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String count,
    required String label,
    required Color color,
    VoidCallback? onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14.0, horizontal: 8.0),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.08),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border(bottom: BorderSide(color: color, width: 2.5)),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 6),
              Text(
                count,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(
                  fontSize: count.length > 7 ? 14 : 17,
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFF0D2B1F),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  fontSize: 11,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // BOUTONS ACTION
  // ══════════════════════════════════════════════════════════════
  Widget _buildActionButtons({
    required String docId,
    required String docName,
    required String phone,
    required bool isAvailable,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Row(
        children: [
          // Bouton Message Médecin
          Expanded(
            child: GestureDetector(
              onTap: () {
                openChat(
                  context,
                  otherUserId: docId,
                  otherUserName: docName,
                  otherUserRole: 'medecin',
                );
              },
              child: Container(
                height: 48.0,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _green, width: 1.5),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.chat_bubble_outline_rounded, color: _green, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Message',
                      style: GoogleFonts.outfit(
                        color: _green,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          // Bouton Appeler
          Expanded(
            child: GestureDetector(
              onTap: () => _callPhone(phone),
              child: Container(
                height: 48.0,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_darkGreen, _green],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: _green.withValues(alpha: 0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.phone_in_talk_rounded, color: Colors.white, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Appeler',
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Badge Disponibilité en temps réel
          Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: isAvailable ? const Color(0xFFE8F7F2) : const Color(0xFFFFEBEE),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isAvailable ? _green.withValues(alpha: 0.4) : const Color(0xFFE53935).withValues(alpha: 0.4),
                width: 1.2,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isAvailable ? Icons.check_circle_rounded : Icons.cancel_rounded,
                  color: isAvailable ? _green : const Color(0xFFE53935),
                  size: 18,
                ),
                const SizedBox(width: 6),
                Text(
                  isAvailable ? 'Disponible' : 'Indisponible',
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isAvailable ? _green : const Color(0xFFE53935),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // SECTION SERVICES & EXAMENS DU MÉDECIN (INTERACTIVE & DYNAMIQUE)
  // ══════════════════════════════════════════════════════════════
  Widget _buildServicesAndExamsSection({
    required BuildContext context,
    required Map<String, dynamic>? docData,
    required String docName,
    required bool doctorIsAvailable,
    required String reason,
    required String returnTime,
  }) {
    final docId = _effectiveDocId;
    final clinicId = (docData?['clinic_uid'] ??
            docData?['clinic_id'] ??
            docData?['clinicId'] ??
            '')
        .toString();
    final docNameTrimmed = docName.trim().toLowerCase();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('prestations').snapshots(),
      builder: (context, snapshot) {
        final List<Map<String, dynamic>> clinicPrestations = [];
        if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
          for (final doc in snapshot.data!.docs) {
            final data = doc.data();
            final pDocId = (data['doctor_id'] ??
                    data['doctorId'] ??
                    data['practitioner_id'] ??
                    '')
                .toString();
            final pClinicId = (data['clinic_uid'] ??
                    data['clinic_id'] ??
                    data['clinicId'] ??
                    '')
                .toString();
            final pDocName = (data['doctor_name'] ?? data['doctorName'] ?? '')
                .toString()
                .toLowerCase();

            bool matches = false;
            if (docId.isNotEmpty && pDocId == docId) {
              matches = true;
            } else if (clinicId.isNotEmpty &&
                pClinicId == clinicId &&
                (pDocId.isEmpty || pDocId == 'all' || pDocId == docId)) {
              matches = true;
            } else if (pDocId.isEmpty &&
                pDocName.isNotEmpty &&
                docNameTrimmed.isNotEmpty &&
                docNameTrimmed.contains(pDocName)) {
              matches = true;
            }

            if (matches) {
              clinicPrestations.add({
                'id': doc.id,
                ...data,
              });
            }
          }
        }

        final isServices = _selectedOfferTab == 'services';
        final servicesList = clinicPrestations.where((p) {
          final t = (p['type'] ?? 'service').toString().toLowerCase();
          return t == 'service' || t == 'consultation' || !t.contains('exam');
        }).toList();

        final examensList = clinicPrestations.where((p) {
          final t = (p['type'] ?? '').toString().toLowerCase();
          return t == 'examen' || t == 'exam' || t.contains('exam');
        }).toList();

        final currentList = isServices ? servicesList : examensList;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(color: const Color(0xFFE5ECE8), width: 1.0),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Titre section
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F7F2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.local_pharmacy_rounded,
                            color: Color(0xFF0F8A7E),
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Prestations du praticien',
                          style: GoogleFonts.outfit(
                            fontSize: 16.0,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF0D2B1F),
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F7F2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        isServices
                            ? '${servicesList.length} service${servicesList.length > 1 ? 's' : ''}'
                            : '${examensList.length} examen${examensList.length > 1 ? 's' : ''}',
                        style: GoogleFonts.outfit(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF0F8A7E),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Sélecteur Toggle : [ Services ] / [ Examens ]
                Container(
                  padding: const EdgeInsets.all(4.0),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F3),
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () =>
                              setState(() => _selectedOfferTab = 'services'),
                          borderRadius: BorderRadius.circular(9.0),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(vertical: 10.0),
                            decoration: BoxDecoration(
                              color: isServices
                                  ? Colors.white
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(9.0),
                              boxShadow: isServices
                                  ? [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.08),
                                        blurRadius: 6,
                                        offset: const Offset(0, 2),
                                      ),
                                    ]
                                  : [],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.medical_services_rounded,
                                  size: 17,
                                  color: isServices
                                      ? const Color(0xFF0F8A7E)
                                      : Colors.grey[600],
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Services',
                                  style: GoogleFonts.outfit(
                                    fontSize: 13.5,
                                    fontWeight: isServices
                                        ? FontWeight.bold
                                        : FontWeight.w500,
                                    color: isServices
                                        ? const Color(0xFF0F8A7E)
                                        : Colors.grey[700],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: InkWell(
                          onTap: () =>
                              setState(() => _selectedOfferTab = 'examens'),
                          borderRadius: BorderRadius.circular(9.0),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(vertical: 10.0),
                            decoration: BoxDecoration(
                              color: !isServices
                                  ? Colors.white
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(9.0),
                              boxShadow: !isServices
                                  ? [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.08),
                                        blurRadius: 6,
                                        offset: const Offset(0, 2),
                                      ),
                                    ]
                                  : [],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.biotech_rounded,
                                  size: 18,
                                  color: !isServices
                                      ? const Color(0xFF0F8A7E)
                                      : Colors.grey[600],
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Examens',
                                  style: GoogleFonts.outfit(
                                    fontSize: 13.5,
                                    fontWeight: !isServices
                                        ? FontWeight.bold
                                        : FontWeight.w500,
                                    color: !isServices
                                        ? const Color(0xFF0F8A7E)
                                        : Colors.grey[700],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Liste dynamique ou État vide
                if (currentList.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        vertical: 24.0, horizontal: 16.0),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9FBFA),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: const Color(0xFFE8F0EC),
                          style: BorderStyle.solid),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isServices
                              ? Icons.medical_services_outlined
                              : Icons.biotech_outlined,
                          size: 38,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          isServices
                              ? 'Aucun service renseigné'
                              : 'Aucun examen renseigné',
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: const Color(0xFF0D2B1F),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Les prestations ajoutées par la clinique pour ce praticien apparaîtront ici.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ListView3D.separated(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: currentList.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (ctx, i) {
                      final item = currentList[i];
                      final title =
                          (item['title'] ?? item['name'] ?? 'Prestation')
                              .toString();
                      final desc =
                          (item['desc'] ?? item['description'] ?? '')
                              .toString();
                      final price =
                          (item['price'] ?? 'Sur devis').toString();
                      final duration =
                          (item['duration'] ?? '30 min').toString();
                      final itemColor = isServices
                          ? const Color(0xFF00A884)
                          : const Color(0xFF0F8A7E);
                      final iconData = isServices
                          ? Icons.medical_services_rounded
                          : Icons.biotech_rounded;

                      return Container(
                        padding: const EdgeInsets.all(12.0),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFBFDFD),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE8F0EC)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: itemColor.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(iconData,
                                  color: itemColor, size: 22),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          title,
                                          style: GoogleFonts.outfit(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13.5,
                                            color: const Color(0xFF0D2B1F),
                                          ),
                                        ),
                                      ),
                                      Text(
                                        price.contains('FCFA')
                                            ? price
                                            : '$price FCFA',
                                        style: GoogleFonts.outfit(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13,
                                          color: const Color(0xFF00A884),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (desc.isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(
                                      desc,
                                      style: GoogleFonts.outfit(
                                        fontSize: 11.5,
                                        color: Colors.grey[600],
                                        height: 1.3,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(Icons.timer_outlined,
                                              size: 14,
                                              color: Colors.grey[500]),
                                          const SizedBox(width: 4),
                                          Text(
                                            duration,
                                            style: GoogleFonts.outfit(
                                              fontSize: 11,
                                              color: Colors.grey[500],
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                      InkWell(
                                        onTap: () => _openBooking(
                                            doctorIsAvailable,
                                            reason,
                                            returnTime,
                                            docName,
                                            prestation: item),
                                        borderRadius:
                                            BorderRadius.circular(16),
                                        child: Container(
                                          padding:
                                              const EdgeInsets.symmetric(
                                                  horizontal: 10,
                                                  vertical: 4),
                                          decoration: BoxDecoration(
                                            gradient:
                                                const LinearGradient(
                                              colors: [
                                                Color(0xFF00C896),
                                                Color(0xFF0F8A7E)
                                              ],
                                            ),
                                            borderRadius:
                                                BorderRadius.circular(16),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                isServices
                                                    ? 'Réserver'
                                                    : 'Programmer',
                                                style: GoogleFonts.outfit(
                                                  fontSize: 11,
                                                  fontWeight:
                                                      FontWeight.bold,
                                                  color: Colors.white,
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              const Icon(
                                                  Icons.arrow_forward_rounded,
                                                  size: 12,
                                                  color: Colors.white),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }



  // ══════════════════════════════════════════════════════════════
  // CARTES D'INFORMATION (À propos, Tarifs, Langues)
  // ══════════════════════════════════════════════════════════════
  Widget _buildAboutSection(Map<String, dynamic>? data, String specialty, String city) {
    final bio = (data?['bio'] as String?)?.trim().isNotEmpty == true
        ? (data!['bio'] as String).trim()
        : (data?['about'] as String?)?.trim().isNotEmpty == true
            ? (data!['about'] as String).trim()
            : 'Médecin praticien ($specialty), en exercice à $city. Enregistré et validé par Allô Docteur.';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.info_outline_rounded, color: _green, size: 20),
                const SizedBox(width: 8),
                Text(
                  'À propos du médecin',
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0D2B1F),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              bio,
              style: GoogleFonts.outfit(
                fontSize: 13,
                color: Colors.grey[700],
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPricingSection(Map<String, dynamic>? data) {
    final feeTeleStr = data?['feeTeleconsult']?.toString().trim();
    final feeTele = (feeTeleStr != null && feeTeleStr.isNotEmpty)
        ? feeTeleStr
        : (data?['fee_teleconsult'] != null)
            ? '${data!['fee_teleconsult']} FCFA'
            : '2 000 FCFA';

    final feeCabinetStr = data?['feeHome']?.toString().trim();
    final feeCabinet = (feeCabinetStr != null && feeCabinetStr.isNotEmpty)
        ? feeCabinetStr
        : (data?['fee_home'] != null)
            ? '${data!['fee_home']} FCFA'
            : (data?['consultation_price'] != null)
                ? '${data!['consultation_price']} FCFA'
                : '5 000 FCFA';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.payments_outlined, color: _green, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Tarifs des consultations',
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0D2B1F),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildPriceRow(
              icon: Icons.videocam_outlined,
              label: 'Téléconsultation vidéo',
              price: feeTele,
            ),
            const Divider(height: 16),
            _buildPriceRow(
              icon: Icons.home_work_outlined,
              label: 'Consultation en cabinet / Domicile',
              price: feeCabinet,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceRow({
    required IconData icon,
    required String label,
    required String price,
  }) {
    return Row(
      children: [
        Icon(icon, color: Colors.grey[600], size: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: GoogleFonts.outfit(fontSize: 13, color: Colors.grey[800], fontWeight: FontWeight.w500),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFE8F7F2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            price,
            style: GoogleFonts.outfit(fontSize: 12.5, fontWeight: FontWeight.w700, color: _darkGreen),
          ),
        ),
      ],
    );
  }

  Widget _buildScheduleAndLanguagesSection(Map<String, dynamic>? data, String city) {
    List<String> languages = [];
    if (data != null) {
      final rawLanguages = data['languages'] ?? data['langues'] ?? data['spoken_languages'];
      if (rawLanguages is List) {
        languages = rawLanguages.map((e) => e.toString().trim()).where((s) => s.isNotEmpty).toList();
      } else if (rawLanguages is String && rawLanguages.trim().isNotEmpty) {
        languages = rawLanguages
            .split(RegExp(r'[,;•\n/|]'))
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
      }
    }

    final displayCity = city.isNotEmpty ? '$city, Congo' : 'Brazzaville, Congo';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.language_rounded, color: _green, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Langues parlées & Localisation',
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0D2B1F),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (languages.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4.0),
                child: Text(
                  'Aucune langue renseignée par la clinique pour ce praticien',
                  style: GoogleFonts.outfit(
                    fontSize: 12.5,
                    fontStyle: FontStyle.italic,
                    color: Colors.grey[500],
                  ),
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: languages.map((lang) => _buildChipTag(lang)).toList(),
              ),
            const SizedBox(height: 12),
            InkWell(
              onTap: () async {
                final query = Uri.encodeComponent(displayCity);
                final mapUri = Uri.parse('https://www.google.com/maps/search/?api=1&query=$query');
                try {
                  if (await canLaunchUrl(mapUri)) {
                    await launchUrl(mapUri, mode: LaunchMode.externalApplication);
                  }
                } catch (_) {}
              },
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    const Icon(Icons.location_on_rounded, color: _green, size: 18),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        displayCity,
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey[800],
                        ),
                      ),
                    ),
                    Icon(Icons.open_in_new_rounded, size: 14, color: Colors.grey[400]),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChipTag(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F4F8),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF1C2B42)),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // SECTION AVIS DES PATIENTS (Interactive & Dynamique)
  // ══════════════════════════════════════════════════════════════
  Widget _buildReviewsSection({
    required BuildContext context,
    required String docId,
    required String docName,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> reviews,
    required double avgRating,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Titre de section + Bouton "Donner mon avis"
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.rate_review_outlined, color: _green, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Avis des patients',
                      style: GoogleFonts.outfit(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0D2B1F),
                      ),
                    ),
                  ],
                ),
                InkWell(
                  onTap: () => _openAddReviewSheet(context, docId, docName),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F7F2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _green.withValues(alpha: 0.4), width: 1),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.edit_outlined, color: _green, size: 14),
                        const SizedBox(width: 4),
                        Text(
                          'Donner un avis',
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _darkGreen,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            if (reviews.isNotEmpty) ...[
              // Résumé Note Globale
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FBFA),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    Text(
                      avgRating.toStringAsFixed(1),
                      style: GoogleFonts.outfit(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF0D2B1F),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildStarsBar(avgRating, size: 18),
                        const SizedBox(height: 4),
                        Text(
                          'Basé sur ${reviews.length} avis de patient${reviews.length > 1 ? "s" : ""}',
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Liste des avis récents
              ListView3D.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: reviews.length,
                separatorBuilder: (_, __) => const Divider(height: 20, color: Color(0xFFF0F4F8)),
                itemBuilder: (context, index) {
                  final r = reviews[index].data();
                  final pName = (r['patientName'] as String?)?.trim().isNotEmpty == true
                      ? (r['patientName'] as String).trim()
                      : 'Patient Allô Docteur';
                  final ratingVal = ((r['rating'] as num?)?.toDouble()) ?? 5.0;
                  final comment = (r['comment'] as String?) ?? '';
                  final dateText = _formatTimestamp(r['createdAt']);
                  final isMe = r['patientUid'] == currentUserUid;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: const Color(0xFFE8F7F2),
                            child: Text(
                              pName.isNotEmpty ? pName[0].toUpperCase() : 'P',
                              style: GoogleFonts.outfit(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: _darkGreen,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      pName,
                                      style: GoogleFonts.outfit(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: const Color(0xFF0D2B1F),
                                      ),
                                    ),
                                    if (isMe) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFE8F7F2),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          'Moi',
                                          style: GoogleFonts.outfit(fontSize: 10, color: _green, fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                Text(
                                  dateText,
                                  style: GoogleFonts.outfit(
                                    fontSize: 11,
                                    color: Colors.grey.shade500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _buildStarsBar(ratingVal, size: 14),
                        ],
                      ),
                      if (comment.trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          comment.trim(),
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            color: Colors.grey.shade800,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ] else ...[
              // État sans avis : inciter le patient à noter
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FBFA),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.star_outline_rounded, size: 36, color: Color(0xFFFFA000)),
                    const SizedBox(height: 8),
                    Text(
                      'Aucun avis pour le moment',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF0D2B1F),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Avez-vous déjà consulté le Dr. $docName ?\nPartagez votre retour d\'expérience pour aider les autres patients.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton3D.icon(
                      onPressed: () => _openAddReviewSheet(context, docId, docName),
                      icon: const Icon(Icons.rate_review_rounded, size: 16),
                      label: Text(
                        'Laisser le premier avis',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _darkGreen,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStarsBar(double rating, {double size = 16}) {
    final List<Widget> stars = [];
    for (int i = 1; i <= 5; i++) {
      if (rating >= i) {
        stars.add(Icon(Icons.star_rounded, size: size, color: const Color(0xFFFFA000)));
      } else if (rating >= i - 0.5) {
        stars.add(Icon(Icons.star_half_rounded, size: size, color: const Color(0xFFFFA000)));
      } else {
        stars.add(Icon(Icons.star_outline_rounded, size: size, color: Colors.grey.shade300));
      }
    }
    return Row(mainAxisSize: MainAxisSize.min, children: stars);
  }

  String _formatTimestamp(dynamic ts) {
    if (ts == null) return 'Récemment';
    DateTime date;
    if (ts is Timestamp) {
      date = ts.toDate();
    } else if (ts is DateTime) {
      date = ts;
    } else {
      return 'Récemment';
    }

    final diff = DateTime.now().difference(date);
    if (diff.inDays == 0) {
      if (diff.inHours == 0) {
        if (diff.inMinutes < 2) return 'À l\'instant';
        return 'Il y a ${diff.inMinutes} min';
      }
      return 'Aujourd\'hui';
    } else if (diff.inDays == 1) {
      return 'Hier';
    } else if (diff.inDays < 7) {
      return 'Il y a ${diff.inDays} jours';
    } else {
      final d = date.day.toString().padLeft(2, '0');
      final m = date.month.toString().padLeft(2, '0');
      final y = date.year.toString();
      return '$d/$m/$y';
    }
  }
}

// ════════════════════════════════════════════════════════════════
// BOTTOM SHEET D'AJOUT D'AVIS PATIENT
// ════════════════════════════════════════════════════════════════
class _AddReviewBottomSheet extends StatefulWidget {
  const _AddReviewBottomSheet({
    required this.doctorId,
    required this.doctorName,
  });

  final String doctorId;
  final String doctorName;

  @override
  State<_AddReviewBottomSheet> createState() => _AddReviewBottomSheetState();
}

class _AddReviewBottomSheetState extends State<_AddReviewBottomSheet> {
  int _rating = 5;
  final TextEditingController _commentController = TextEditingController();
  bool _isSubmitting = false;

  static const Color _green = Color(0xFF00A884);
  static const Color _darkGreen = Color(0xFF007560);

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  String get _ratingLabel {
    switch (_rating) {
      case 1:
        return '★☆☆☆☆ - Très décevant';
      case 2:
        return '★★☆☆☆ - Décevant';
      case 3:
        return '★★★☆☆ - Moyen / Correct';
      case 4:
        return '★★★★☆ - Très bien';
      case 5:
      default:
        return '★★★★★ - Excellent !';
    }
  }

  Future<void> _submitReview() async {
    final comment = _commentController.text.trim();
    if (comment.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez écrire un commentaire pour expliquer votre note.'),
          backgroundColor: Color(0xFFE53935),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final pUid = currentUserUid;
      final pName = currentUserDisplayName.trim().isNotEmpty
          ? currentUserDisplayName.trim()
          : (currentUserEmail.isNotEmpty ? currentUserEmail.split('@').first : 'Patient');
      final pPhoto = currentUserPhoto;

      final db = FirebaseFirestore.instance;
      final reviewsCol = db.collection('practitioners').doc(widget.doctorId).collection('reviews');

      // 1. Un avis = une consultation terminée avec ce médecin, pas encore notée.
      final apptSnap = await db
          .collection('appointments')
          .where('patient_id', isEqualTo: pUid)
          .where('status', isEqualTo: 'completed')
          .get();
      String? apptId;
      for (final a in apptSnap.docs) {
        final d = a.data();
        if (d['doctor_id'] != widget.doctorId && d['doctor_uid'] != widget.doctorId) continue;
        if (!(await reviewsCol.doc(a.id).get()).exists) {
          apptId = a.id;
          break;
        }
      }
      if (apptId == null) {
        if (mounted) {
          setState(() => _isSubmitting = false);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Vous pourrez noter ce médecin après chaque consultation terminée avec lui.'),
            backgroundColor: Colors.orange,
          ));
        }
        return;
      }

      // 2. Nouvelle moyenne (avis existants + celui-ci), écrite dans le même lot que l'avis.
      // La somme des notes est tenue à jour : les règles vérifient que la moyenne
      // correspond exactement à l'ancienne somme plus la note de cet avis.
      final existing = await reviewsCol.get();
      final proDoc = await db.collection('practitioners').doc(widget.doctorId).get();
      final userDoc = await db.collection('users').doc(widget.doctorId).get();
      final prev = proDoc.data() ?? userDoc.data() ?? {};
      final prevCount = (prev['reviews_count'] as num?)?.toInt() ?? 0;
      int prevSum;
      if (prev['rating_sum'] is num) {
        prevSum = (prev['rating_sum'] as num).toInt();
      } else {
        prevSum = 0;
        for (final r in existing.docs) {
          prevSum += ((r.data()['rating'] as num?)?.round() ?? 5).clamp(1, 5);
        }
        // Compteur ancien sans somme : chaque avis manquant compte comme la moyenne existante.
        if (prevCount > existing.docs.length) {
          final avg = ((prev['rating'] as num?)?.round() ?? 5).clamp(1, 5);
          prevSum += avg * (prevCount - existing.docs.length);
        }
      }
      final sum = prevSum + _rating.round();
      final count = prevCount + 1;
      final updateData = {
        'rating': sum / count,
        'rating_sum': sum,
        'reviews_count': count,
        'reviewsCount': count,
        'rating_count': count,
        'last_review_id': apptId,
      };
      final batch = db.batch();
      batch.set(reviewsCol.doc(apptId), {
        'patientUid': pUid,
        'patientName': pName,
        'patientPhoto': pPhoto,
        'rating': _rating.round(),
        'comment': comment,
        'appointment_id': apptId,
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (proDoc.exists) {
        batch.update(db.collection('practitioners').doc(widget.doctorId), updateData);
      }
      if (userDoc.exists) {
        batch.update(db.collection('users').doc(widget.doctorId), updateData);
      }
      await batch.commit();

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Votre avis a été publié avec succès ! Merci.'),
            backgroundColor: Color(0xFF00A884),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de la publication : $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        top: 16,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Barre de préhension
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // En-tête
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F7F2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.rate_review_rounded, color: _green, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Donner votre avis',
                        style: GoogleFonts.outfit(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF0D2B1F),
                        ),
                      ),
                      Text(
                        'Dr. ${widget.doctorName}',
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _green,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton3D(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: Colors.grey),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Sélecteur d'étoiles
            Center(
              child: Column(
                children: [
                  Text(
                    'Quelle note attribuez-vous ?',
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      final starValue = index + 1;
                      return IconButton3D(
                        iconSize: 38,
                        splashRadius: 24,
                        onPressed: () => setState(() => _rating = starValue),
                        icon: Icon(
                          starValue <= _rating ? Icons.star_rounded : Icons.star_outline_rounded,
                          color: const Color(0xFFFFA000),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8E1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFFE082)),
                    ),
                    child: Text(
                      _ratingLabel,
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFFE65100),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Champ de commentaire
            Text(
              'Votre commentaire',
              style: GoogleFonts.outfit(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF0D2B1F),
              ),
            ),
            const SizedBox(height: 8),
            Field3D(child: TextField(
              controller: _commentController,
              maxLines: 4,
              maxLength: 500,
              style: GoogleFonts.outfit(fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Expliquez comment s\'est passée la consultation, l\'écoute du médecin, la ponctualité...',
                hintStyle: GoogleFonts.outfit(fontSize: 13, color: Colors.grey.shade400),
                filled: true,
                fillColor: const Color(0xFFF9FBFA),
                contentPadding: const EdgeInsets.all(14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _green, width: 1.5),
                ),
              ),
            )),

            const SizedBox(height: 14),

            // Bouton de soumission
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton3D(
                onPressed: _isSubmitting ? null : _submitReview,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _darkGreen,
                  foregroundColor: Colors.white,
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.send_rounded, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            'Publier mon avis',
                            style: GoogleFonts.outfit(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// PEINTURE DES VAGUES DU HAUT (Médecin)
// ════════════════════════════════════════════════════════════════
class _DoctorWavesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    const h = 260.0;

    final topRect = Rect.fromLTWH(0, 0, w, h);
    final topGradient = const LinearGradient(
      colors: [Color(0xFF0F8A7E), Color(0xFF139687), Color(0xFF26C6A2)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ).createShader(topRect);

    final topPaint = Paint()
      ..shader = topGradient
      ..style = PaintingStyle.fill;

    final topPath = Path();
    topPath.moveTo(0, 0);
    topPath.lineTo(w, 0);
    topPath.lineTo(w, h * 0.78);
    topPath.cubicTo(w * 0.70, h * 1.02, w * 0.35, h * 0.78, 0, h * 0.94);
    topPath.close();
    canvas.drawPath(topPath, topPaint);

    final wavePaint = Paint()
      ..color = const Color(0xFF00C896).withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;

    final wavePath = Path();
    wavePath.moveTo(0, h * 0.94);
    wavePath.cubicTo(w * 0.35, h * 0.78, w * 0.70, h * 1.02, w, h * 0.78);
    wavePath.cubicTo(w * 0.65, h * 1.06, w * 0.30, h * 0.84, 0, h * 1.0);
    wavePath.close();
    canvas.drawPath(wavePath, wavePaint);

    // Croix filigrane
    final crossPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;

    final crossH = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(w * 0.85, h * 0.4), width: 44, height: 14),
      const Radius.circular(7),
    );
    final crossV = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(w * 0.85, h * 0.4), width: 14, height: 44),
      const Radius.circular(7),
    );
    canvas.drawRRect(crossH, crossPaint);
    canvas.drawRRect(crossV, crossPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
