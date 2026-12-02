import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import '/clinique/chat/clinique_chat_inbox_widget.dart';
import '/patient/profile_user/profile_user_widget.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'nav_bar_clinic_model.dart';
export 'nav_bar_clinic_model.dart';

class NavBarClinicWidget extends StatefulWidget {
  const NavBarClinicWidget({super.key});

  @override
  State<NavBarClinicWidget> createState() => _NavBarClinicWidgetState();
}

class _NavBarClinicWidgetState extends State<NavBarClinicWidget> {
  late NavBarClinicModel _model;

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => NavBarClinicModel());

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    _model.maybeDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String currentRoute = '';
    try {
      currentRoute = GoRouterState.of(context).matchedLocation.toLowerCase();
    } catch (_) {}

    final isAccueil = currentRoute.isEmpty ||
        currentRoute.contains('homeclinique') ||
        currentRoute == '/';
    final isAgenda = currentRoute.contains('agenda');
    final isPatients = currentRoute.contains('patient');
    final isLabo = currentRoute.contains('labo');
    final isMessages = currentRoute.contains('chat');
    final isProfil = currentRoute.contains('profile') || currentRoute.contains('profil');

    const activeColor = Color(0xFF007A55);
    const inactiveColor = Color(0xFF4A6B5E);

    final bottomInset = MediaQuery.of(context).padding.bottom;
    return SafeArea(
      top: false,
      bottom: true,
      child: Align(
        alignment: const AlignmentDirectional(0.0, 1.0),
        child: Padding(
          padding: EdgeInsets.fromLTRB(14.0, 0.0, 14.0, bottomInset > 0 ? 4.0 : 12.0),
          child: Container(
            height: 64.0,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.all(Radius.circular(32.0)),
              border: Border.fromBorderSide(
                BorderSide(
                  color: Color(0xFFE3EDE7),
                  width: 1.0,
                ),
              ),
              boxShadow: [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 18.0,
                  offset: Offset(0.0, 4.0),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // 1. Accueil
                  Expanded(
                    child: InkWell(
                      splashColor: Colors.transparent,
                      focusColor: Colors.transparent,
                      hoverColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      onTap: () async {
                        if (!isAccueil) {
                          context.pushNamed(HomeCliniqueWidget.routeName);
                        }
                      },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Icon(
                            isAccueil ? Icons.home_rounded : Icons.home_outlined,
                            size: 23.0,
                            color: isAccueil ? activeColor : inactiveColor,
                          ),
                          const SizedBox(height: 2.0),
                          Text(
                            'Accueil',
                            style: GoogleFonts.outfit(
                              fontSize: 10.5,
                              fontWeight: isAccueil ? FontWeight.bold : FontWeight.w500,
                              color: isAccueil ? activeColor : inactiveColor,
                              letterSpacing: 0.0,
                            ),
                          ),
                          if (isAccueil)
                            Container(
                              margin: const EdgeInsets.only(top: 2.0),
                              width: 18.0,
                              height: 2.5,
                              decoration: BoxDecoration(
                                color: activeColor,
                                borderRadius: BorderRadius.circular(2.0),
                              ),
                            )
                          else
                            const SizedBox(height: 4.5),
                        ],
                      ),
                    ),
                  ),

                  // 2. Agenda
                  Expanded(
                    child: InkWell(
                      splashColor: Colors.transparent,
                      focusColor: Colors.transparent,
                      hoverColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      onTap: () async {
                        if (!isAgenda) {
                          context.pushNamed(ClinicAgendaWidget.routeName);
                        }
                      },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Icon(
                            isAgenda ? Icons.calendar_month_rounded : Icons.calendar_month_outlined,
                            size: 23.0,
                            color: isAgenda ? activeColor : inactiveColor,
                          ),
                          const SizedBox(height: 2.0),
                          Text(
                            'Agenda',
                            style: GoogleFonts.outfit(
                              fontSize: 10.5,
                              fontWeight: isAgenda ? FontWeight.bold : FontWeight.w500,
                              color: isAgenda ? activeColor : inactiveColor,
                              letterSpacing: 0.0,
                            ),
                          ),
                          if (isAgenda)
                            Container(
                              margin: const EdgeInsets.only(top: 2.0),
                              width: 18.0,
                              height: 2.5,
                              decoration: BoxDecoration(
                                color: activeColor,
                                borderRadius: BorderRadius.circular(2.0),
                              ),
                            )
                          else
                            const SizedBox(height: 4.5),
                        ],
                      ),
                    ),
                  ),

                  // 3. Center Floating Action Button (Patients Clinique)
                  InkWell(
                    splashColor: Colors.transparent,
                    focusColor: Colors.transparent,
                    hoverColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                    onTap: () async {
                      context.pushNamed(ClinicPatientsWidget.routeName);
                    },
                    child: Container(
                      width: 46.0,
                      height: 46.0,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF007A55), Color(0xFF00A86B)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white,
                          width: 2.5,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x33007A55),
                            blurRadius: 10.0,
                            offset: Offset(0.0, 4.0),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.people_alt_rounded,
                        color: Colors.white,
                        size: 21.0,
                      ),
                    ),
                  ),

                  // 4. Labo
                  Expanded(
                    child: InkWell(
                      splashColor: Colors.transparent,
                      focusColor: Colors.transparent,
                      hoverColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      onTap: () async {
                        if (!isLabo) {
                          context.pushNamed(ClinicLaboWidget.routeName);
                        }
                      },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Icon(
                            isLabo ? Icons.biotech_rounded : Icons.biotech_outlined,
                            size: 23.0,
                            color: isLabo ? activeColor : inactiveColor,
                          ),
                          const SizedBox(height: 2.0),
                          Text(
                            'Labo',
                            style: GoogleFonts.outfit(
                              fontSize: 10.5,
                              fontWeight: isLabo ? FontWeight.bold : FontWeight.w500,
                              color: isLabo ? activeColor : inactiveColor,
                              letterSpacing: 0.0,
                            ),
                          ),
                          if (isLabo)
                            Container(
                              margin: const EdgeInsets.only(top: 2.0),
                              width: 18.0,
                              height: 2.5,
                              decoration: BoxDecoration(
                                color: activeColor,
                                borderRadius: BorderRadius.circular(2.0),
                              ),
                            )
                          else
                            const SizedBox(height: 4.5),
                        ],
                      ),
                    ),
                  ),

                  // 5. Messages
                  Expanded(
                    child: InkWell(
                      splashColor: Colors.transparent,
                      focusColor: Colors.transparent,
                      hoverColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      onTap: () async {
                        if (!isMessages) {
                          context.pushNamed(CliniqueChatInboxWidget.routeName);
                        }
                      },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Icon(
                            isMessages
                                ? Icons.chat_bubble_rounded
                                : Icons.chat_bubble_outline_rounded,
                            size: 22.0,
                            color: isMessages ? activeColor : inactiveColor,
                          ),
                          const SizedBox(height: 2.0),
                          Text(
                            'Messages',
                            style: GoogleFonts.outfit(
                              fontSize: 10.5,
                              fontWeight: isMessages ? FontWeight.bold : FontWeight.w500,
                              color: isMessages ? activeColor : inactiveColor,
                              letterSpacing: 0.0,
                            ),
                          ),
                          if (isMessages)
                            Container(
                              margin: const EdgeInsets.only(top: 2.0),
                              width: 18.0,
                              height: 2.5,
                              decoration: BoxDecoration(
                                color: activeColor,
                                borderRadius: BorderRadius.circular(2.0),
                              ),
                            )
                          else
                            const SizedBox(height: 4.5),
                        ],
                      ),
                    ),
                  ),

                  // 6. Profil
                  Expanded(
                    child: InkWell(
                      splashColor: Colors.transparent,
                      focusColor: Colors.transparent,
                      hoverColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      onTap: () async {
                        if (!isProfil) {
                          context.pushNamed(ProfileUserWidget.routeName);
                        }
                      },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Icon(
                            isProfil
                                ? Icons.account_circle_rounded
                                : Icons.account_circle_outlined,
                            size: 23.0,
                            color: isProfil ? activeColor : inactiveColor,
                          ),
                          const SizedBox(height: 2.0),
                          Text(
                            'Profil',
                            style: GoogleFonts.outfit(
                              fontSize: 10.5,
                              fontWeight: isProfil ? FontWeight.bold : FontWeight.w500,
                              color: isProfil ? activeColor : inactiveColor,
                              letterSpacing: 0.0,
                            ),
                          ),
                          if (isProfil)
                            Container(
                              margin: const EdgeInsets.only(top: 2.0),
                              width: 18.0,
                              height: 2.5,
                              decoration: BoxDecoration(
                                color: activeColor,
                                borderRadius: BorderRadius.circular(2.0),
                              ),
                            )
                          else
                            const SizedBox(height: 4.5),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
