import '/flutter_flow/app_i18n.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import '/pharmacy/chat/pharmacy_chat_inbox_page_widget.dart';
import '/patient/profile_user/profile_user_widget.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'nav_bar_pharma_model.dart';
export 'nav_bar_pharma_model.dart';

class NavBarPharmaWidget extends StatefulWidget {
  const NavBarPharmaWidget({super.key});

  @override
  State<NavBarPharmaWidget> createState() => _NavBarPharmaWidgetState();
}

class _NavBarPharmaWidgetState extends State<NavBarPharmaWidget> {
  late NavBarPharmaModel _model;

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => NavBarPharmaModel());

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
      builder: (context, _) => _buildNavBar(context),
    );
  }

  Widget _buildNavBar(BuildContext context) {
    String currentRoute = '';
    try {
      currentRoute = GoRouterState.of(context).matchedLocation.toLowerCase();
    } catch (_) {}

    final isAccueil = currentRoute.isEmpty ||
        currentRoute.contains('homepharmacy') ||
        currentRoute == '/';
    final isOrdonnance = currentRoute.contains('ordonnance');
    final isCaisse = currentRoute.contains('wallet') || currentRoute.contains('transaction');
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
                          context.pushNamed(HomePharmacyWidget.routeName);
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
                            AppI18n.instance.t('ph_nav_home'),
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

                  // 2. Ordonnance
                  Expanded(
                    child: InkWell(
                      splashColor: Colors.transparent,
                      focusColor: Colors.transparent,
                      hoverColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      onTap: () async {
                        if (!isOrdonnance) {
                          context.pushNamed(OrdonnanceWidget.routeName);
                        }
                      },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Icon(
                            isOrdonnance ? Icons.description_rounded : Icons.description_outlined,
                            size: 23.0,
                            color: isOrdonnance ? activeColor : inactiveColor,
                          ),
                          const SizedBox(height: 2.0),
                          Text(
                            AppI18n.instance.t('ph_nav_rx'),
                            style: GoogleFonts.outfit(
                              fontSize: 10.5,
                              fontWeight: isOrdonnance ? FontWeight.bold : FontWeight.w500,
                              color: isOrdonnance ? activeColor : inactiveColor,
                              letterSpacing: 0.0,
                            ),
                          ),
                          if (isOrdonnance)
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

                  // 3. Center Floating Action Button (Ajouter Médicament)
                  InkWell(
                    splashColor: Colors.transparent,
                    focusColor: Colors.transparent,
                    hoverColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                    onTap: () async {
                      context.pushNamed(AddProductToWidget.routeName);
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
                        Icons.medication_liquid_rounded,
                        color: Colors.white,
                        size: 22.0,
                      ),
                    ),
                  ),

                  // 4. Caisse
                  Expanded(
                    child: InkWell(
                      splashColor: Colors.transparent,
                      focusColor: Colors.transparent,
                      hoverColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      onTap: () async {
                        if (!isCaisse) {
                          context.pushNamed(PharmaWalletWidget.routeName);
                        }
                      },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Icon(
                            isCaisse ? Icons.point_of_sale_rounded : Icons.point_of_sale_outlined,
                            size: 23.0,
                            color: isCaisse ? activeColor : inactiveColor,
                          ),
                          const SizedBox(height: 2.0),
                          Text(
                            AppI18n.instance.t('ph_nav_wallet'),
                            style: GoogleFonts.outfit(
                              fontSize: 10.5,
                              fontWeight: isCaisse ? FontWeight.bold : FontWeight.w500,
                              color: isCaisse ? activeColor : inactiveColor,
                              letterSpacing: 0.0,
                            ),
                          ),
                          if (isCaisse)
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
                          context.pushNamed(PharmacyChatInboxPageWidget.routeName);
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
                            AppI18n.instance.t('ph_nav_messages'),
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
                            AppI18n.instance.t('ph_nav_profile'),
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
