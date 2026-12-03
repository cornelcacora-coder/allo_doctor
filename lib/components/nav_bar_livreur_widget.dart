import '/auth/firebase_auth/auth_util.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/livreur/chat/livreur_chat_inbox_widget.dart';
import '/components/app_nav_bar.dart';
import '/flutter_flow/app_i18n.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import 'package:flutter/material.dart';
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
  void initState() {
    super.initState();
    _model = createModel(context, () => NavBarLivreurModel());
  }

  @override
  void dispose() {
    _model.maybeDispose();
    super.dispose();
  }

  Future<void> _openTracking() async {
    String? id;
    try {
      final snap = await FirebaseFirestore.instance
          .collection('deliveries')
          .where('livreur_id', isEqualTo: currentUserUid)
          .where('status', isEqualTo: 'in_progress')
          .limit(1)
          .get();
      if (snap.docs.isNotEmpty) id = snap.docs.first.id;
    } catch (_) {}
    if (!mounted) return;
    context.pushNamed(DeliveryTrackingWidget.routeName,
        queryParameters: id != null ? {'deliveryId': id} : {});
  }

  @override
  Widget build(BuildContext context) {
    final t = AppI18n.instance.t;
    return ListenableBuilder(
      listenable: AppI18n.instance,
      builder: (context, _) => AppNavBar(
        items: [
          AppNavItem(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: t('home'),
              isActive: (r) => r.isEmpty || r == '/' || r.contains('homelivreur'),
              onTap: () => context.pushNamed(HomeLivreurWidget.routeName)),
          AppNavItem(icon: Icons.navigation_outlined, activeIcon: Icons.navigation_rounded, label: 'Suivi',
              isActive: (r) => r.contains('tracking'),
              onTap: _openTracking),
          AppNavItem(icon: Icons.chat_bubble_outline_rounded, activeIcon: Icons.chat_bubble_rounded, label: t('messages'),
              isActive: (r) => r.contains('chat'),
              onTap: () => context.pushNamed(LivreurChatInboxWidget.routeName)),
        ],
        center: AppNavAction(icon: Icons.delivery_dining_rounded, label: 'Missions',
            onTap: () => context.pushNamed(HomeLivreurWidget.routeName)),
      ),
    );
  }
}
