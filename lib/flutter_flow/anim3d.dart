import 'package:flutter/material.dart';

/// Ouvre une fenêtre (dialogue) avec une animation 3D :
/// elle bascule en perspective et grossit jusqu'à sa place.
Future<T?> showDialog3D<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  Color? barrierColor,
  bool useRootNavigator = true,
  RouteSettings? routeSettings,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: barrierColor ?? Colors.black54,
    useRootNavigator: useRootNavigator,
    routeSettings: routeSettings,
    transitionDuration: const Duration(milliseconds: 420),
    pageBuilder: (ctx, _, __) => Builder(builder: builder),
    transitionBuilder: (ctx, animation, _, child) {
      final t = Curves.easeOutBack.transform(animation.value);
      final o = Curves.easeOut.transform(animation.value);
      return Opacity(
        opacity: o,
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0015)
            ..rotateX((1 - t) * 0.6)
            ..scaleByDouble(0.85 + 0.15 * t, 0.85 + 0.15 * t, 1, 1),
          child: child,
        ),
      );
    },
  );
}

/// Ouvre un panneau du bas (formulaire) qui se redresse en 3D depuis le bas.
Future<T?> showModalBottomSheet3D<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  Color? backgroundColor,
  Color? barrierColor,
  double? elevation,
  ShapeBorder? shape,
  Clip? clipBehavior,
  BoxConstraints? constraints,
  bool isScrollControlled = false,
  bool isDismissible = true,
  bool enableDrag = true,
  bool? showDragHandle,
  bool useSafeArea = false,
  bool useRootNavigator = false,
  RouteSettings? routeSettings,
}) {
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: backgroundColor,
    barrierColor: barrierColor,
    elevation: elevation,
    shape: shape,
    clipBehavior: clipBehavior,
    constraints: constraints,
    isScrollControlled: isScrollControlled,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    showDragHandle: showDragHandle,
    useSafeArea: useSafeArea,
    useRootNavigator: useRootNavigator,
    routeSettings: routeSettings,
    builder: (ctx) => Entrance3D(alignment: Alignment.bottomCenter, child: Builder(builder: builder)),
  );
}

/// Apparition 3D réutilisable (cartes, formulaires, sections).
class Entrance3D extends StatelessWidget {
  const Entrance3D({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.alignment = Alignment.bottomCenter,
  });

  final Widget child;
  final Duration delay;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final total = 480 + delay.inMilliseconds;
    final start = delay.inMilliseconds / total;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      child: child,
      builder: (context, v, child) {
        final p = ((v - start) / (1 - start)).clamp(0.0, 1.0);
        final t = Curves.easeOutCubic.transform(p);
        return Opacity(
          opacity: t,
          child: Transform(
            alignment: alignment,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0015)
              ..rotateX((1 - t) * 0.5)
              ..translateByDouble(0, 24 * (1 - t), 0, 1),
            child: child,
          ),
        );
      },
    );
  }
}
