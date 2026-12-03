import '/pharmacy/chat/pharmacy_chat_inbox_page_widget.dart';
import '/components/app_nav_bar.dart';
import '/flutter_flow/app_i18n.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import 'package:flutter/material.dart';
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
  void initState() {
    super.initState();
    _model = createModel(context, () => NavBarPharmaModel());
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
          AppNavItem(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: t('ph_nav_home'),
              isActive: (r) => r.isEmpty || r == '/' || r.contains('homepharmacy'),
              onTap: () => context.pushNamed(HomePharmacyWidget.routeName)),
          AppNavItem(icon: Icons.description_outlined, activeIcon: Icons.description_rounded, label: t('ph_nav_rx'),
              isActive: (r) => r.contains('ordonnance'),
              onTap: () => context.pushNamed(OrdonnanceWidget.routeName)),
          AppNavItem(icon: Icons.point_of_sale_outlined, activeIcon: Icons.point_of_sale_rounded, label: t('ph_nav_wallet'),
              isActive: (r) => r.contains('wallet') || r.contains('transaction'),
              onTap: () => context.pushNamed(PharmaWalletWidget.routeName)),
          AppNavItem(icon: Icons.chat_bubble_outline_rounded, activeIcon: Icons.chat_bubble_rounded, label: t('ph_nav_messages'),
              isActive: (r) => r.contains('chat'),
              onTap: () => context.pushNamed(PharmacyChatInboxPageWidget.routeName)),
          AppNavItem(icon: Icons.account_circle_outlined, activeIcon: Icons.account_circle_rounded, label: t('ph_nav_profile'),
              isActive: (r) => r.contains('profil'),
              onTap: () => context.pushNamed(ProfileUserWidget.routeName)),
        ],
        center: AppNavAction(icon: Icons.add_rounded, label: 'Produit',
            onTap: () => context.pushNamed(AddProductToWidget.routeName)),
      ),
    );
  }
}
