import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import '/auth/firebase_auth/auth_util.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/livreur/chat/livreur_chat_inbox_widget.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'nav_bar_livreur_model.dart';
export 'nav_bar_livreur_model.dart';

class NavBarLivreurWidget extends StatefulWidget {
  const NavBarLivreurWidget({super.key});

  @override
  State<NavBarLivreurWidget> createState() => _NavBarLivreurWidgetState();
}

class _NavBarLivreurWidgetState extends State<NavBarLivreurWidget> {
  late NavBarLivreurModel _model;

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => NavBarLivreurModel());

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
        currentRoute.contains('homelivreur') ||
        currentRoute == '/';
    final isTracking = currentRoute.contains('tracking') || currentRoute.contains('delivery');
    final isMessages = currentRoute.contains('chat');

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
                          context.pushNamed(HomeLivreurWidget.routeName);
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

                  // 2. Missions
                  Expanded(
                    child: InkWell(
                      splashColor: Colors.transparent,
                      focusColor: Colors.transparent,
                      hoverColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      onTap: () async {
                        context.pushNamed(HomeLivreurWidget.routeName);
                      },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.local_shipping_outlined,
                            size: 23.0,
                            color: inactiveColor,
                          ),
                          const SizedBox(height: 2.0),
                          Text(
                            'Missions',
                            style: GoogleFonts.outfit(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                              color: inactiveColor,
                              letterSpacing: 0.0,
                            ),
                          ),
                          const SizedBox(height: 4.5),
                        ],
                      ),
                    ),
                  ),

                  // 3. Center Floating Action Button (Course / Moto)
                  InkWell(
                    splashColor: Colors.transparent,
                    focusColor: Colors.transparent,
                    hoverColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                    onTap: () async {
                      context.pushNamed(HomeLivreurWidget.routeName);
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
                        Icons.delivery_dining_rounded,
                        color: Colors.white,
                        size: 26.0,
                      ),
                    ),
                  ),

                  // 4. Suivi
                  Expanded(
                    child: InkWell(
                      splashColor: Colors.transparent,
                      focusColor: Colors.transparent,
                      hoverColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      onTap: () async {
                        final uid = currentUserUid;
                        String? targetDeliveryId;
                        if (uid.isNotEmpty) {
                          try {
                            final snap = await FirebaseFirestore.instance
                                .collection('deliveries')
                                .where('livreur_id', isEqualTo: uid)
                                .where('status', isEqualTo: 'in_progress')
                                .limit(1)
                                .get();
                            if (snap.docs.isNotEmpty) {
                              targetDeliveryId = snap.docs.first.id;
                            }
                          } catch (_) {}
                        }
                        if (context.mounted) {
                          context.pushNamed(
                            DeliveryTrackingWidget.routeName,
                            queryParameters: targetDeliveryId != null ? {'deliveryId': targetDeliveryId} : {},
                          );
                        }
                      },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Icon(
                            isTracking ? Icons.navigation_rounded : Icons.navigation_outlined,
                            size: 23.0,
                            color: isTracking ? activeColor : inactiveColor,
                          ),
                          const SizedBox(height: 2.0),
                          Text(
                            'Suivi',
                            style: GoogleFonts.outfit(
                              fontSize: 10.5,
                              fontWeight: isTracking ? FontWeight.bold : FontWeight.w500,
                              color: isTracking ? activeColor : inactiveColor,
                              letterSpacing: 0.0,
                            ),
                          ),
                          if (isTracking)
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
                          context.pushNamed(LivreurChatInboxWidget.routeName);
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
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
