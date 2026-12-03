import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '/flutter_flow/app_material_theme.dart';
import '/flutter_flow/buttons3d.dart';
import '/flutter_flow/flutter_flow_util.dart';

/// Un onglet de la barre de navigation.
class AppNavItem {
  const AppNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
    required this.onTap,
    this.badgeCount = 0,
  });
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool Function(String route) isActive;
  final VoidCallback onTap;
  final int badgeCount;
}

/// Action centrale mise en avant (bouton rond).
class AppNavAction {
  const AppNavAction({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

/// Barre de navigation unique pour les 5 modules : même style, même animation, partout.
/// - onglet actif en « pilule » animée avec son libellé ;
/// - action centrale en relief avec son libellé visible (rien de caché) ;
/// - largeur limitée et centrée sur tablette/ordinateur ; mode sombre.
class AppNavBar extends StatelessWidget {
  const AppNavBar({super.key, required this.items, this.center});

  /// 4 onglets conseillés (2 de chaque côté de l'action centrale).
  final List<AppNavItem> items;
  final AppNavAction? center;

  @override
  Widget build(BuildContext context) {
    String route = '';
    try {
      route = GoRouterState.of(context).matchedLocation.toLowerCase();
    } catch (_) {}
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    final half = (items.length / 2).ceil();
    final left = items.take(half).toList();
    final right = items.skip(half).toList();

    Widget tab(AppNavItem it) => Expanded(child: _NavTab(item: it, active: it.isActive(route), dark: dark));

    return SafeArea(
      top: false,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(
            padding: EdgeInsets.fromLTRB(12, 0, 12, bottomInset > 0 ? 4 : 12),
            child: Container(
              height: 68,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: dark ? const Color(0xFF1D2D26) : Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: dark ? const Color(0xFF2E3E38) : const Color(0xFFE3EDE7)),
                boxShadow: const [BoxShadow(color: Color(0x1A0D2B1F), blurRadius: 24, offset: Offset(0, 8))],
              ),
              child: Row(
                children: [
                  ...left.map(tab),
                  if (center != null) _CenterAction(action: center!),
                  ...right.map(tab),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  const _NavTab({required this.item, required this.active, required this.dark});
  final AppNavItem item;
  final bool active;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final inactive = dark ? const Color(0xFF9DB3AA) : const Color(0xFF6B8378);
    final activeColor = dark ? Colors.white : AppPalette.primary;
    return Semantics(
      button: true,
      selected: active,
      label: item.label,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: active ? null : item.onTap,
        child: FittedBox(fit: BoxFit.scaleDown, child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.symmetric(horizontal: active ? 16 : 8, vertical: 4),
              decoration: BoxDecoration(
                color: active
                    ? (dark ? AppPalette.primary.withValues(alpha: 0.45) : AppPalette.soft)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Badge(
                isLabelVisible: item.badgeCount > 0,
                label: Text('${item.badgeCount > 99 ? '99+' : item.badgeCount}'),
                backgroundColor: AppPalette.danger,
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(active),
                  tween: Tween(begin: active ? 0 : 1, end: 1),
                  duration: const Duration(milliseconds: 520),
                  curve: Curves.easeOutBack,
                  builder: (context, t, child) => Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.003)
                      ..rotateY((1 - t) * 3.14159),
                    child: child,
                  ),
                  child: Icon(
                    active ? item.activeIcon : item.icon,
                    size: 23,
                    color: active ? activeColor : inactive,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                fontSize: 11,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? activeColor : inactive,
              ),
            ),
          ],
        )),
      ),
    );
  }
}

class _CenterAction extends StatelessWidget {
  const _CenterAction({required this.action});
  final AppNavAction action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Tooltip(
        message: action.label,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: action.onTap,
          child: FittedBox(fit: BoxFit.scaleDown, child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [AppPalette.primary, AppPalette.secondary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [BoxShadow(color: Color(0x40007560), blurRadius: 12, offset: Offset(0, 5))],
                ),
                child: Spin3D(child: Icon(action.icon, color: Colors.white, size: 22)),
              ),
              const SizedBox(height: 2),
              Text(
                action.label,
                style: GoogleFonts.outfit(fontSize: 10, fontWeight: FontWeight.w700, color: AppPalette.primary),
              ),
            ],
          )),
        ),
      ),
    );
  }
}
