import '/flutter_flow/app_i18n.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'nav_bar_doctor_model.dart';
export 'nav_bar_doctor_model.dart';

class NavBarDoctorWidget extends StatefulWidget {
  const NavBarDoctorWidget({super.key});

  @override
  State<NavBarDoctorWidget> createState() => _NavBarDoctorWidgetState();
}

class _NavBarDoctorWidgetState extends State<NavBarDoctorWidget> {
  late NavBarDoctorModel _model;

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => NavBarDoctorModel());
    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    _model.maybeDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppI18n.instance,
      builder: (context, _) {
        String currentRoute = '';
    try {
      currentRoute = GoRouterState.of(context).matchedLocation.toLowerCase();
    } catch (_) {}

    final isAccueil = currentRoute.isEmpty ||
        currentRoute.contains('homedoctor') ||
        currentRoute == '/';
    final isAgenda = currentRoute.contains('agenda');
    final isVisites = currentRoute.contains('visite') || currentRoute.contains('patient');
    final isMessages = currentRoute.contains('chat');
    final isProfil = currentRoute.contains('profile') || currentRoute.contains('profil');

    const activeColor = Color(0xFF007A55);
    const inactiveColor = Color(0xFF8FA89F);

    final bottomInset = MediaQuery.of(context).padding.bottom;

    return SafeArea(
      top: false,
      bottom: true,
      child: Align(
        alignment: const AlignmentDirectional(0.0, 1.0),
        child: Padding(
          padding: EdgeInsets.fromLTRB(14.0, 0.0, 14.0, bottomInset > 0 ? 4.0 : 12.0),
          child: Container(
            height: 70.0,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.all(Radius.circular(32.0)),
              border: Border.all(color: const Color(0xFFE3EDE7), width: 1.0),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x18000000),
                  blurRadius: 20.0,
                  offset: Offset(0.0, 4.0),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // 1. Accueil
                  _buildNavItem(
                    icon: isAccueil ? Icons.space_dashboard_rounded : Icons.space_dashboard_outlined,
                    label: AppI18n.instance.t('home'),
                    isActive: isAccueil,
                    activeColor: activeColor,
                    inactiveColor: inactiveColor,
                    onTap: () {
                      if (!isAccueil) context.pushNamed(HomeDoctorWidget.routeName);
                    },
                  ),

                  // 2. Agenda
                  _buildNavItem(
                    icon: isAgenda ? Icons.event_note_rounded : Icons.event_note_outlined,
                    label: AppI18n.instance.t('doc_agenda'),
                    isActive: isAgenda,
                    activeColor: activeColor,
                    inactiveColor: inactiveColor,
                    onTap: () {
                      if (!isAgenda) context.pushNamed(AgendaWidget.routeName);
                    },
                  ),

                  // 3. Centre — Téléconsultation (bouton FAB surélevé)
                  GestureDetector(
                    onTap: () => context.pushNamed(TeleconsultationWidget.routeName),
                    child: Transform.translate(
                      offset: const Offset(0, -10),
                      child: Container(
                        width: 54.0,
                        height: 54.0,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF007A55), Color(0xFF00C07A)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3.0),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x44007A55),
                              blurRadius: 14.0,
                              offset: Offset(0.0, 5.0),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.video_call_rounded,
                          color: Colors.white,
                          size: 26.0,
                        ),
                      ),
                    ),
                  ),

                  // 4. Visites
                  _buildNavItem(
                    icon: isVisites ? Icons.people_alt_rounded : Icons.people_alt_outlined,
                    label: AppI18n.instance.t('doc_visits'),
                    isActive: isVisites,
                    activeColor: activeColor,
                    inactiveColor: inactiveColor,
                    onTap: () {
                      if (!isVisites) context.pushNamed(VisiteWidget.routeName);
                    },
                  ),

                  // 5. Messages
                  _buildNavItem(
                    icon: isMessages ? Icons.forum_rounded : Icons.forum_outlined,
                    label: AppI18n.instance.t('messages'),
                    isActive: isMessages,
                    activeColor: activeColor,
                    inactiveColor: inactiveColor,
                    onTap: () {
                      if (!isMessages) context.pushNamed(DoctorChatInboxWidget.routeName);
                    },
                  ),

                  // 6. Profil
                  _buildNavItem(
                    icon: isProfil ? Icons.account_circle_rounded : Icons.account_circle_outlined,
                    label: AppI18n.instance.t('profile'),
                    isActive: isProfil,
                    activeColor: activeColor,
                    inactiveColor: inactiveColor,
                    onTap: () {
                      if (!isProfil) context.pushNamed(ProfileUserWidget.routeName);
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
        );
      },
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required bool isActive,
    required Color activeColor,
    required Color inactiveColor,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 24.0,
                color: isActive ? activeColor : inactiveColor,
              ),
              const SizedBox(height: 3.0),
              Text(
                label,
                style: GoogleFonts.outfit(
                  fontSize: 10.0,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                  color: isActive ? activeColor : inactiveColor,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2.0),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: isActive ? 20.0 : 0.0,
                height: 2.5,
                decoration: BoxDecoration(
                  color: activeColor,
                  borderRadius: BorderRadius.circular(2.0),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
