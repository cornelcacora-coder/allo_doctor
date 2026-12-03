import '/flutter_flow/app_material_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'intro_model.dart';
export 'intro_model.dart';

class IntroWidget extends StatefulWidget {
  const IntroWidget({super.key});

  static String routeName = 'Intro';
  static String routePath = '/intro';

  @override
  State<IntroWidget> createState() => _IntroWidgetState();
}

class _Role {
  const _Role(this.icon, this.title, this.subtitle, this.route);
  final FaIconData icon;
  final String title;
  final String subtitle;
  final String route;
}

class _IntroWidgetState extends State<IntroWidget> {
  late IntroModel _model;
  final scaffoldKey = GlobalKey<ScaffoldState>();

  List<_Role> get _roles => [
        _Role(FontAwesomeIcons.user, 'Patient', 'Consultations, ordonnances et pharmacie',
            LoginPatientWidget.routeName),
        _Role(FontAwesomeIcons.userDoctor, 'Médecin', 'Agenda, patients et téléconsultation',
            LoginDoctorWidget.routeName),
        _Role(FontAwesomeIcons.pills, 'Pharmacien', 'Commandes, stock et ordonnances',
            LoginPharmacyWidget.routeName),
        _Role(FontAwesomeIcons.hospital, 'Établissement', 'Clinique, services et personnel',
            LoginClinicWidget.routeName),
        _Role(FontAwesomeIcons.motorcycle, 'Livreur', 'Missions de livraison et signatures',
            LoginLivreurWidget.routeName),
      ];

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => IntroModel());
  }

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final roles = _roles;
    return Scaffold(
      key: scaffoldKey,
      backgroundColor: AppPalette.bgLight,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
              children: [
                // ─── Marque ───────────────────────────────────────────
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppPalette.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Center(
                        child: FaIcon(FontAwesomeIcons.stethoscope, color: Colors.white, size: 20),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Allô Docteur',
                      style: GoogleFonts.outfit(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppPalette.textDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                Text(
                  'Qui êtes-vous ?',
                  style: GoogleFonts.outfit(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: AppPalette.textDark,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Choisissez votre espace pour vous connecter ou créer un compte.',
                  style: GoogleFonts.outfit(fontSize: 14.5, color: AppPalette.textMuted, height: 1.4),
                ),
                const SizedBox(height: 24),

                // ─── Liste des profils (un seul conteneur) ────────────
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppPalette.border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (var i = 0; i < roles.length; i++) ...[
                        if (i > 0) const Divider(height: 1, indent: 76),
                        _RoleTile(
                          role: roles[i],
                          onTap: () => context.pushNamed(roles[i].route),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                // ─── Pied de page ─────────────────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const FaIcon(FontAwesomeIcons.lock, size: 12, color: AppPalette.textMuted),
                    const SizedBox(width: 6),
                    Text(
                      'Données de santé protégées',
                      style: GoogleFonts.outfit(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppPalette.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'En continuant, vous acceptez nos Conditions d\'utilisation\net notre Politique de confidentialité.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(fontSize: 11.5, color: AppPalette.textMuted, height: 1.4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleTile extends StatelessWidget {
  const _RoleTile({required this.role, required this.onTap});
  final _Role role;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppPalette.soft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: FaIcon(role.icon, size: 18, color: AppPalette.primary),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      role.title,
                      style: GoogleFonts.outfit(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppPalette.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      role.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(fontSize: 13, color: AppPalette.textMuted),
                    ),
                  ],
                ),
              ),
              const FaIcon(FontAwesomeIcons.chevronRight, size: 13, color: AppPalette.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
