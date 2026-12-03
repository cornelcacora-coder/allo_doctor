import '/patient/chat/patient_chat_inbox_widget.dart';
import '/components/app_nav_bar.dart';
import '/flutter_flow/app_i18n.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import 'package:flutter/material.dart';
import 'nav_bar_user_model.dart';
export 'nav_bar_user_model.dart';

class NavBarUserWidget extends StatefulWidget {
  const NavBarUserWidget({super.key});

  @override
  State<NavBarUserWidget> createState() => _NavBarUserWidgetState();
}

class _NavBarUserWidgetState extends State<NavBarUserWidget> {
  late NavBarUserModel _model;

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => NavBarUserModel());
  }

  @override
  void dispose() {
    _model.maybeDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppI18n.instance.t;
    return ListenableBuilder(
      listenable: AppI18n.instance,
      builder: (context, _) => AppNavBar(
        items: [
          AppNavItem(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: t('home'),
              isActive: (r) => r.isEmpty || r == '/' || r.contains('home'),
              onTap: () => context.pushNamed(HomeHubWidget.routeName)),
          AppNavItem(icon: Icons.local_pharmacy_outlined, activeIcon: Icons.local_pharmacy_rounded, label: t('pharma'),
              isActive: (r) => r.contains('pharma'),
              onTap: () => context.pushNamed(PharmaListWidget.routeName)),
          AppNavItem(icon: Icons.chat_bubble_outline_rounded, activeIcon: Icons.chat_bubble_rounded, label: t('messages'),
              isActive: (r) => r.contains('chat'),
              onTap: () => context.pushNamed(PatientChatInboxWidget.routeName)),
          AppNavItem(icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: t('profile'),
              isActive: (r) => r.contains('profil'),
              onTap: () => context.pushNamed(ProfileUserWidget.routeName)),
        ],
        center: AppNavAction(icon: Icons.medical_services_rounded, label: 'Carnet',
            onTap: () => context.pushNamed(CarnetSanteWidget.routeName)),
      ),
    );
  }
}
