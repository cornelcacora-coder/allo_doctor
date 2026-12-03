import '/components/product_card_widget.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/flutter_flow/anim3d.dart';
import '/components/pharmacy_chat_sheet.dart';
import '/flutter_flow/app_i18n.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'pharma_view_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
export 'pharma_view_model.dart';

class PharmaViewWidget extends StatefulWidget {
  const PharmaViewWidget({
    super.key,
    this.pharmacyId,
    this.name,
    this.address,
    this.phone,
    this.hours,
    this.isGuard = false,
    this.photoUrl,
  });

  final String? pharmacyId;
  final String? name;
  final String? address;
  final String? phone;
  final String? hours;
  final bool isGuard;
  final String? photoUrl;

  static String routeName = 'PharmaView';
  static String routePath = '/pharmaView';

  @override
  State<PharmaViewWidget> createState() => _PharmaViewWidgetState();
}

class _PharmaViewWidgetState extends State<PharmaViewWidget> {
  void _showPharmaMoreOptions(BuildContext context) {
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
                leading: const Icon(Icons.phone_rounded, color: Color(0xFF00A884)),
                title: Text(AppI18n.instance.t('call_pharmacy'), style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
                subtitle: Text(widget.phone ?? AppI18n.instance.t('direct_contact')),
                onTap: () {
                  Navigator.pop(ctx);
                  _callPhone();
                },
              ),
              ListTile(
                leading: const Icon(Icons.chat_bubble_rounded, color: Color(0xFF0F8A7E)),
                title: Text(AppI18n.instance.t('send_message'), style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
                subtitle: Text(AppI18n.instance.t('order_or_advice')),
                onTap: () {
                  Navigator.pop(ctx);
                  _openChat();
                },
              ),
              ListTile(
                leading: const Icon(Icons.share_rounded, color: Color(0xFF007560)),
                title: Text(AppI18n.instance.t('share_pharmacy'), style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
                subtitle: Text(AppI18n.instance.t('recommend_pharmacy')),
                onTap: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(AppI18n.instance.t('link_copied')),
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

  late PharmaViewModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();
  String? _selectedCategory;

  // ── Palette Lumineuse Médicale Allô Docteur ─────────────────
  static const Color _tealDeep = Color(0xFF0F8A7E);
  static const Color _tealPrimary = Color(0xFF139687);
  static const Color _tealAccent = Color(0xFF00C896);
  static const Color _tealMint = Color(0xFF00A884);
  static const Color _mintBg = Color(0xFFE8F7F2);
  static const Color _ink = Color(0xFF0D2B1F);

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => PharmaViewModel());
    _model.textController ??= TextEditingController();
    _model.textFieldFocusNode ??= FocusNode();
    AppI18n.instance.addListener(_onLanguageChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  void _onLanguageChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    AppI18n.instance.removeListener(_onLanguageChanged);
    _model.dispose();
    super.dispose();
  }

  Future<void> _callPhone() async {
    final p = (widget.phone ?? '').replaceAll(' ', '');
    if (p.isNotEmpty) {
      final uri = Uri.parse('tel:$p');
      if (await canLaunchUrl(uri)) await launchUrl(uri);
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(AppI18n.instance.t('phone_missing_pharma')),
      ));
    }
  }

  void _openChat() {
    final pharmId = widget.pharmacyId ?? '';
    if (pharmId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppI18n.instance.t('pharma_id_missing'))));
      return;
    }
    showModalBottomSheet3D(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: MediaQuery.viewInsetsOf(ctx),
        child: PharmacyChatSheet(
          pharmacyId: pharmId,
          pharmacyName: widget.name ?? 'Pharmacie',
        ),
      ),
    );
  }

  Widget _buildGreenCross() {
    return Container(
      color: Colors.white,
      child: Center(
        child: Container(
          width: 52,
          height: 52,
          decoration: const BoxDecoration(
            color: Color(0xFFE8F7F2),
            shape: BoxShape.circle,
          ),
          child: const Center(
            child: Icon(
              Icons.add_rounded,
              color: Color(0xFF00C896),
              size: 36,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: const Color(0xFFF7FAF9),
        body: Stack(
          children: [
            // ── VAGUES ORGANIQUES DU HAUT (PAS DE PHOTO DE DEVANTURE) ──
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: CustomPaint(
                painter: _PharmaTopWavesPainter(),
                size: Size(MediaQuery.of(context).size.width, 270),
              ),
            ),

            // ── VAGUES DU BAS ─────────────────────────────────────────
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: CustomPaint(
                painter: _PharmaBottomWavesPainter(),
                size: Size(MediaQuery.of(context).size.width, 90),
              ),
            ),

            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  // ── BARRE DE NAVIGATION SUPÉRIEURE ─────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Bouton retour
                        InkWell(
                          onTap: () => context.safePop(),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            width: 40.0,
                            height: 40.0,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.22),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.35),
                                width: 1.0,
                              ),
                            ),
                            child: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              color: Colors.white,
                              size: 18.0,
                            ),
                          ),
                        ),

                        // Titre en haut
                        Flexible(
                          child: Text(
                            widget.name ?? 'Pharmacie',
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),

                        // Menu options
                        InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => _showPharmaMoreOptions(context),
                          child: Container(
                            width: 40.0,
                            height: 40.0,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.22),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.35),
                                width: 1.0,
                              ),
                            ),
                            child: const Icon(
                              Icons.more_vert_rounded,
                              color: Colors.white,
                              size: 22.0,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ── CONTENU SCROLLABLE ─────────────────────────
                  Expanded(
                    child: CustomScrollView(
                      physics: const BouncingScrollPhysics(),
                      slivers: [
                        const SliverToBoxAdapter(child: SizedBox(height: 12)),
                        SliverToBoxAdapter(child: _buildProfileSection()),
                        const SliverToBoxAdapter(child: SizedBox(height: 18)),

                        // ── STATS DYNAMIQUES (3 cartes) ──────────
                        SliverToBoxAdapter(child: _buildStatsSection()),
                        const SliverToBoxAdapter(child: SizedBox(height: 16)),

                        // ── BOUTONS D'ACTION (Appeler & Chat Interne - SANS WHATSAPP)
                        SliverToBoxAdapter(child: _buildActionButtons()),
                        const SliverToBoxAdapter(child: SizedBox(height: 16)),

                        // ── BARRE DE RECHERCHE ───────────────────
                        SliverToBoxAdapter(child: _buildSearchBar()),
                        const SliverToBoxAdapter(child: SizedBox(height: 16)),

                        // ── GRILLE DE CATÉGORIES ─────────────────
                        SliverToBoxAdapter(child: _buildCategoriesGrid()),
                        const SliverToBoxAdapter(child: SizedBox(height: 20)),

                        // ── GRILLE DES PRODUITS ──────────────────
                        _buildProductGrid(),

                        const SliverToBoxAdapter(child: SizedBox(height: 110)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // 1. SECTION PROFIL SANS IMAGE DE BÂTIMENT (AVATAR + BADGE)
  // ══════════════════════════════════════════════════════════════
  Widget _buildProfileSection() {
    return Column(
      children: [
        Stack(
          alignment: Alignment.bottomRight,
          clipBehavior: Clip.none,
          children: [
            // Anneau turquoise/émeraude avec fond blanc pur
            Container(
              width: 104.0,
              height: 104.0,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                border: Border.all(color: _tealAccent, width: 3.5),
                boxShadow: [
                  BoxShadow(
                    color: _tealPrimary.withValues(alpha: 0.20),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ClipOval(
                child: (widget.photoUrl != null && widget.photoUrl!.isNotEmpty)
                    ? CachedNetworkImage(
                        imageUrl: widget.photoUrl!,
                        fit: BoxFit.cover,
                        fadeInDuration: Duration.zero,
                        errorWidget: (_, __, ___) => _buildGreenCross(),
                      )
                    : _buildGreenCross(),
              ),
            ),

            // Badge vert émeraude vérifié en bas à droite
            Positioned(
              right: 0,
              bottom: 2,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: _tealMint,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2.2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(Icons.check, color: Colors.white, size: 16),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Nom de la pharmacie
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Text(
            widget.name ?? 'Pharmacie',
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: 21.0,
              fontWeight: FontWeight.w900,
              color: _ink,
              letterSpacing: -0.2,
            ),
          ),
        ),
        const SizedBox(height: 6),

        // Badge pill "Certified Digital Pharmacy"
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 5.0),
          decoration: BoxDecoration(
            color: _mintBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _tealMint.withValues(alpha: 0.3), width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle_rounded, color: _tealMint, size: 15),
              const SizedBox(width: 6),
              Text(
                AppI18n.instance.t('certified_digital_pharma'),
                style: GoogleFonts.outfit(
                  color: _tealPrimary,
                  fontSize: 12.0,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════
  // 2. STATS DYNAMIQUES FIRESTORE (3 CARTES EN LIGNE)
  // ══════════════════════════════════════════════════════════════
  Widget _buildStatsSection() {
    final pharmId = widget.pharmacyId ?? '';

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: pharmId.isNotEmpty && pharmId == currentUserUid
          ? FirebaseFirestore.instance.collection('prescriptions').where('pharmacy_uid', isEqualTo: pharmId).snapshots()
          : const Stream<QuerySnapshot<Map<String, dynamic>>>.empty(),
      builder: (context, snap) {
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: pharmId.isNotEmpty && pharmId == currentUserUid
              ? FirebaseFirestore.instance
                  .collection('orders')
                  .where('pharmacy_id', isEqualTo: pharmId)
                  .snapshots()
              : const Stream.empty(),
          builder: (context, ordersSnap) {
        int pending = 0, delivered = 0, inProgress = 0;
        if (snap.hasData && snap.data!.docs.isNotEmpty) {
          final docs = snap.data!.docs.where((d) {
            final pId = (d.data()['pharmacy_uid'] ??
                    d.data()['pharmacy_id'] ??
                    d.data()['pharmacyId'] ??
                    '')
                .toString();
            return pharmId.isNotEmpty && pId == pharmId;
          });
          for (final doc in docs) {
            final st = (doc.data()['status'] as String? ?? '').toLowerCase().trim();
            if (st == 'sent_to_pharmacy' || st == 'active' || st == 'pending' || st == 'en attente') {
              pending++;
            } else if (st == 'delivered' || st == 'livré' || st == 'livrer' || st == 'livrée' || st == 'completed') {
              delivered++;
            } else if (st == 'in_preparation' || st == 'preparing' || st == 'processing' ||
                st == 'in_progress' || st == 'en cours' || st == 'ready' || st == 'out_for_delivery') {
              inProgress++;
            }
          }
        }
        if (ordersSnap.hasData && ordersSnap.data!.docs.isNotEmpty) {
          for (final doc in ordersSnap.data!.docs) {
            final st = (doc.data()['status'] as String? ?? 'pending').toLowerCase().trim();
            if (st == 'pending' || st == 'en attente') {
              pending++;
            } else if (st == 'delivered' || st == 'livré' || st == 'livrée') {
              delivered++;
            } else if (st == 'confirmed' || st == 'in_preparation' || st == 'ready' ||
                st == 'out_for_delivery' || st == 'in_progress' || st == 'en cours') {
              inProgress++;
            }
          }
        }

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18.0),
          child: Row(
            children: [
              _buildStatCard(
                icon: Icons.groups_rounded,
                count: '$pending',
                label: AppI18n.instance.t('pending_stat'),
                accentColor: _tealMint,
              ),
              const SizedBox(width: 10),
              _buildStatCard(
                icon: Icons.medical_services_rounded,
                count: '$delivered',
                label: AppI18n.instance.t('delivered_stat'),
                accentColor: _tealPrimary,
              ),
              const SizedBox(width: 10),
              _buildStatCard(
                icon: Icons.directions_run_rounded,
                count: '$inProgress',
                label: AppI18n.instance.t('in_progress_stat'),
                accentColor: const Color(0xFF00A884),
              ),
            ],
          ),
        );
          },
        );
      },
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String count,
    required String label,
    required Color accentColor,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 8.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
          border: Border(
            bottom: BorderSide(color: accentColor, width: 3.0),
          ),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: const BoxDecoration(
                color: _mintBg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: accentColor, size: 20),
            ),
            const SizedBox(height: 6),
            Text(
              count,
              style: GoogleFonts.outfit(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: _ink,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 11.5,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // 3. BOUTONS D'ACTION (APPELER + CHAT INTERNE - SANS WHATSAPP)
  // ══════════════════════════════════════════════════════════════
  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18.0),
      child: Row(
        children: [
          // Bouton grand "Appeler" dégradé
          Expanded(
            child: GestureDetector(
              onTap: _callPhone,
              child: Container(
                height: 50.0,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_tealAccent, _tealPrimary],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: [
                    BoxShadow(
                      color: _tealMint.withValues(alpha: 0.35),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.phone_in_talk_rounded,
                        color: Colors.white, size: 21),
                    const SizedBox(width: 8),
                    Text(
                      AppI18n.instance.t('call_btn'),
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Bouton Chat Interne (SANS WhatsApp)
          GestureDetector(
            onTap: _openChat,
            child: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: _mintBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _tealMint.withValues(alpha: 0.25),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Center(
                child: Icon(
                  Icons.chat_bubble_rounded,
                  color: _tealPrimary,
                  size: 24,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // 4. BARRE DE RECHERCHE CAPSULE + BOUTONS INTÉGRÉS
  // ══════════════════════════════════════════════════════════════
  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18.0),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 50,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const SizedBox(width: 16),
                  Icon(Icons.search_rounded, color: Colors.grey[400], size: 21),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Field3D(child: TextField(
                      controller: _model.textController,
                      focusNode: _model.textFieldFocusNode,
                      onChanged: (_) => safeSetState(() {}),
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        color: _ink,
                      ),
                      decoration: InputDecoration(
                        hintText: AppI18n.instance.t('search_medicine_hint'),
                        hintStyle: GoogleFonts.outfit(
                          fontSize: 13.5,
                          color: Colors.grey[400],
                        ),
                        border: InputBorder.none,
                        isDense: true,
                      ),
                    )),
                  ),
                  // Bouton rond vert à l'intérieur
                  GestureDetector(
                    onTap: () => safeSetState(() {}),
                    child: Container(
                      width: 38,
                      height: 38,
                      margin: const EdgeInsets.only(right: 6),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [_tealAccent, _tealPrimary],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.search_rounded,
                        color: Colors.white,
                        size: 19,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Bouton chat secondaire
          GestureDetector(
            onTap: _openChat,
            child: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: _mintBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _tealMint.withValues(alpha: 0.25),
                  width: 1.2,
                ),
              ),
              child: const Center(
                child: Icon(
                  Icons.chat_bubble_outline_rounded,
                  color: _tealPrimary,
                  size: 21,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // 5. GRILLE DE CATÉGORIES
  // ══════════════════════════════════════════════════════════════
  Widget _buildCategoriesGrid() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18.0),
      child: Column(
        children: [
          // Rangée 1 : Tous, Urgence, Beauté, Nutrition
          Row(
            children: [
              _buildCategoryCard(
                name: 'Tous',
                label: AppI18n.instance.t('cat_all'),
                icon: Icons.medication_rounded,
                iconColor: _tealAccent,
              ),
              const SizedBox(width: 8),
              _buildCategoryCard(
                name: 'Urgence',
                label: AppI18n.instance.t('cat_urgency'),
                icon: Icons.notifications_active_rounded,
                iconColor: const Color(0xFFE53935),
              ),
              const SizedBox(width: 8),
              _buildCategoryCard(
                name: 'Beauté',
                label: AppI18n.instance.t('cat_beauty'),
                icon: Icons.sanitizer_rounded,
                iconColor: const Color(0xFF7E57C2),
              ),
              const SizedBox(width: 8),
              _buildCategoryCard(
                name: 'Nutrition',
                label: AppI18n.instance.t('cat_nutrition'),
                icon: Icons.restaurant_rounded,
                iconColor: const Color(0xFFE67E22),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Rangée 2 : Hygiène intime, Tendance
          Row(
            children: [
              _buildCategoryCard(
                name: 'Hygiène intime',
                label: AppI18n.instance.t('cat_hygiene'),
                icon: Icons.shield_rounded,
                iconColor: const Color(0xFF1E88E5),
                isWide: true,
              ),
              const SizedBox(width: 10),
              _buildCategoryCard(
                name: 'Tendance',
                label: AppI18n.instance.t('cat_trending'),
                icon: Icons.trending_up_rounded,
                iconColor: const Color(0xFF00A884),
                isWide: true,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryCard({
    required String name,
    String? label,
    required IconData icon,
    required Color iconColor,
    bool isWide = false,
  }) {
    final isSelected = (_selectedCategory == null
        ? name == 'Tous'
        : _selectedCategory == name);

    return Expanded(
      flex: isWide ? 1 : 1,
      child: GestureDetector(
        onTap: () => safeSetState(() {
          _selectedCategory = (name == 'Tous') ? null : name;
        }),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: EdgeInsets.symmetric(
            vertical: isWide ? 12.0 : 10.0,
            horizontal: 6.0,
          ),
          decoration: BoxDecoration(
            color: isSelected ? _mintBg : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? _tealAccent : const Color(0xFFE5ECE8),
              width: isSelected ? 1.5 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: isSelected
                    ? _tealAccent.withValues(alpha: 0.18)
                    : Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: isWide
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, color: iconColor, size: 20),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        label ?? name,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: isSelected ? _tealDeep : _ink,
                        ),
                      ),
                    ),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, color: iconColor, size: 22),
                    const SizedBox(height: 5),
                    Text(
                      label ?? name,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: isSelected ? _tealDeep : _ink,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // 6. GRILLE DES PRODUITS FIRESTORE
  // ══════════════════════════════════════════════════════════════
  Widget _buildProductGrid() {
    final pharmId = widget.pharmacyId ?? '';

    if (pharmId.isEmpty) {
      return SliverToBoxAdapter(child: _buildEmptyState(''));
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('pharmacies')
          .doc(pharmId)
          .collection('products')
          .snapshots(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(40.0),
              child: Center(child: CircularProgressIndicator(color: _tealAccent)),
            ),
          );
        }

        if (snap.hasError) {
          return SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Center(
                child: Text(AppI18n.instance.t('error_loading_products'),
                    style: GoogleFonts.outfit(color: Colors.grey)),
              ),
            ),
          );
        }

        final docs = snap.data?.docs ?? [];

        final searchText =
            (_model.textController?.text ?? '').trim().toLowerCase();
        final filtered = docs.where((d) {
          final n = (d.data()['name']?.toString() ?? '').toLowerCase();
          final c = (d.data()['category']?.toString() ?? '').toLowerCase();
          final matchSearch = searchText.isEmpty ||
              n.contains(searchText) ||
              c.contains(searchText);
          final matchCat = _selectedCategory == null ||
              c.contains(_selectedCategory!.toLowerCase());
          return matchSearch && matchCat;
        }).toList();

        if (filtered.isEmpty) {
          return SliverToBoxAdapter(child: _buildEmptyState(searchText));
        }

        return SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 18.0),
          sliver: SliverGrid(
            delegate: SliverChildBuilderDelegate(
              (context, i) {
                final data = filtered[i].data();
                final pName = data['name']?.toString() ?? 'Produit';
                final pPrice = (data['price'] ?? data['prix'] ?? '0').toString();
                final pCover = data['image_url']?.toString() ??
                    data['cover']?.toString() ??
                    '';
                final pCategory = data['category']?.toString() ?? data['categorie']?.toString() ?? 'Pharmacie';
                final pStock = data['stock'] is num ? (data['stock'] as num).toInt() : (data['is_in_stock'] == false ? 0 : 10);
                final pAvailability = data['availability']?.toString() ?? (pStock <= 0 ? 'En Rupture' : 'En Stock');
                final pDescription = data['description']?.toString() ??
                    data['notice']?.toString() ??
                    '';
                final pId = filtered[i].id;

                return InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    context.pushNamed(
                      ProductViewWidget.routeName,
                      queryParameters: {
                        'productId': pId,
                        'pharmacyId': pharmId,
                        'name': pName,
                        'price': pPrice,
                        'cover': pCover,
                        'category': pCategory,
                        'description': pDescription,
                        'pharmacyName': widget.name ?? '',
                        'stock': pStock.toString(),
                        'availability': pAvailability,
                      },
                    );
                  },
                  child: ProductCardWidget(
                    isFavorite: false,
                    category: pCategory,
                    name: pName,
                    price: pPrice,
                    cover: pCover,
                    stock: pStock,
                    availability: pAvailability,
                  ),
                );
              },
              childCount: filtered.length,
            ),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12.0,
              mainAxisSpacing: 12.0,
              childAspectRatio: 0.78,
            ),
          ),
        );
      },
    );
  }

  // ══════════════════════════════════════════════════════════════
  // 7. ÉTAT VIDE
  // ══════════════════════════════════════════════════════════════
  Widget _buildEmptyState(String searchText) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36.0, horizontal: 24.0),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: const BoxDecoration(
                color: _mintBg,
                shape: BoxShape.circle,
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 52,
                    height: 58,
                    decoration: BoxDecoration(
                      color: _tealAccent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(
                      child: Icon(Icons.add, color: Colors.white, size: 28),
                    ),
                  ),
                  Positioned(
                    bottom: 18,
                    right: 16,
                    child: Transform.rotate(
                      angle: -0.6,
                      child: Container(
                        width: 24,
                        height: 12,
                        decoration: BoxDecoration(
                          color: _tealDeep,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              searchText.isEmpty
                  ? AppI18n.instance.t('no_product_available')
                  : '${AppI18n.instance.t('no_result_for')}$searchText"',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                color: _ink,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              AppI18n.instance.t('contact_pharma_availability'),
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                color: Colors.grey[600],
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// VAGUES DU HAUT (Design Lumineux Dégradé Teal / Émeraude)
// ════════════════════════════════════════════════════════════════
class _PharmaTopWavesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    const h = 270.0;

    // Dégradé supérieur teal lumineux
    final topRect = Rect.fromLTWH(0, 0, w, h);
    final topGradient = const LinearGradient(
      colors: [Color(0xFF0F8A7E), Color(0xFF139687), Color(0xFF00A884)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ).createShader(topRect);

    final topPaint = Paint()
      ..shader = topGradient
      ..style = PaintingStyle.fill;

    final topPath = Path();
    topPath.moveTo(0, 0);
    topPath.lineTo(w, 0);
    topPath.lineTo(w, h * 0.72);
    topPath.cubicTo(w * 0.72, h * 0.98, w * 0.35, h * 0.75, 0, h * 0.92);
    topPath.close();
    canvas.drawPath(topPath, topPaint);

    // Vague d'accentuation mint translucide
    final wavePaint = Paint()
      ..color = const Color(0xFF00C896).withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;

    final wavePath = Path();
    wavePath.moveTo(0, h * 0.92);
    wavePath.cubicTo(w * 0.35, h * 0.75, w * 0.72, h * 0.98, w, h * 0.72);
    wavePath.cubicTo(w * 0.65, h * 1.04, w * 0.30, h * 0.82, 0, h * 0.99);
    wavePath.close();
    canvas.drawPath(wavePath, wavePaint);

    // Croix filigrane en haut à droite
    final crossPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;

    final crossH = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(w * 0.88, h * 0.40), width: 44, height: 14),
      const Radius.circular(7),
    );
    final crossV = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(w * 0.88, h * 0.40), width: 14, height: 44),
      const Radius.circular(7),
    );
    canvas.drawRRect(crossH, crossPaint);
    canvas.drawRRect(crossV, crossPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ════════════════════════════════════════════════════════════════
// VAGUES DU BAS
// ════════════════════════════════════════════════════════════════
class _PharmaBottomWavesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final rect = Rect.fromLTWH(0, 0, w, h);
    final gradient = const LinearGradient(
      colors: [Color(0xFF00C896), Color(0xFF0F8A7E)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ).createShader(rect);

    final path = Path();
    path.moveTo(0, h);
    path.lineTo(0, h * 0.45);
    path.cubicTo(w * 0.35, h * 0.85, w * 0.65, 0, w, h * 0.35);
    path.lineTo(w, h);
    path.close();

    final paint = Paint()
      ..shader = gradient
      ..style = PaintingStyle.fill;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
