import '/components/app_nav_bar.dart';
import '/flutter_flow/app_i18n.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import 'package:flutter/material.dart';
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
  void initState() {
    super.initState();
    _model = createModel(context, () => NavBarDoctorModel());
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
          AppNavItem(icon: Icons.space_dashboard_outlined, activeIcon: Icons.space_dashboard_rounded, label: t('home'),
              isActive: (r) => r.isEmpty || r == '/' || r.contains('homedoctor'),
              onTap: () => context.pushNamed(HomeDoctorWidget.routeName)),
          AppNavItem(icon: Icons.event_note_outlined, activeIcon: Icons.event_note_rounded, label: t('doc_agenda'),
              isActive: (r) => r.contains('agenda'),
              onTap: () => context.pushNamed(AgendaWidget.routeName)),
          AppNavItem(icon: Icons.people_alt_outlined, activeIcon: Icons.people_alt_rounded, label: t('doc_visits'),
              isActive: (r) => r.contains('visite') || r.contains('patient'),
              onTap: () => context.pushNamed(VisiteWidget.routeName)),
          AppNavItem(icon: Icons.forum_outlined, activeIcon: Icons.forum_rounded, label: t('messages'),
              isActive: (r) => r.contains('chat'),
              onTap: () => context.pushNamed(DoctorChatInboxWidget.routeName)),
          AppNavItem(icon: Icons.account_circle_outlined, activeIcon: Icons.account_circle_rounded, label: t('profile'),
              isActive: (r) => r.contains('profil'),
              onTap: () => context.pushNamed(ProfileUserWidget.routeName)),
        ],
        center: AppNavAction(icon: Icons.video_call_rounded, label: 'Téléconsult',
            // La visio s'ouvre depuis un rendez-vous validé : on mène à l'agenda.
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Appuyez sur « Visio » sous un rendez-vous de téléconsultation validé.')));
              context.pushNamed(AgendaWidget.routeName);
            }),
      ),
    );
  }
}
