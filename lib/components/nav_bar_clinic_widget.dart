import '/clinique/chat/clinique_chat_inbox_widget.dart';
import '/components/app_nav_bar.dart';
import '/flutter_flow/app_i18n.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import 'package:flutter/material.dart';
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
  void initState() {
    super.initState();
    _model = createModel(context, () => NavBarClinicModel());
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
              isActive: (r) => r.isEmpty || r == '/' || r.contains('homeclinique'),
              onTap: () => context.pushNamed(HomeCliniqueWidget.routeName)),
          AppNavItem(icon: Icons.calendar_month_outlined, activeIcon: Icons.calendar_month_rounded, label: 'Agenda',
              isActive: (r) => r.contains('agenda'),
              onTap: () => context.pushNamed(ClinicAgendaWidget.routeName)),
          AppNavItem(icon: Icons.biotech_outlined, activeIcon: Icons.biotech_rounded, label: 'Labo',
              isActive: (r) => r.contains('labo'),
              onTap: () => context.pushNamed(ClinicLaboWidget.routeName)),
          AppNavItem(icon: Icons.chat_bubble_outline_rounded, activeIcon: Icons.chat_bubble_rounded, label: t('messages'),
              isActive: (r) => r.contains('chat'),
              onTap: () => context.pushNamed(CliniqueChatInboxWidget.routeName)),
          AppNavItem(icon: Icons.account_circle_outlined, activeIcon: Icons.account_circle_rounded, label: t('profile'),
              isActive: (r) => r.contains('profil'),
              onTap: () => context.pushNamed(ProfileUserWidget.routeName)),
        ],
        center: AppNavAction(icon: Icons.people_alt_rounded, label: 'Patients',
            onTap: () => context.pushNamed(ClinicPatientsWidget.routeName)),
      ),
    );
  }
}
