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

/// Carte animée en 3D : apparition en bascule, puis inclinaison vers le
/// doigt / la souris (sans bloquer les clics de la carte).
class Card3D extends StatefulWidget {
  const Card3D({super.key, required this.child});
  final Widget child;

  @override
  State<Card3D> createState() => _Card3DState();
}

class _Card3DState extends State<Card3D> {
  Offset _tilt = Offset.zero;
  bool _down = false;

  void _aim(Offset local) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || box.size.isEmpty) return;
    setState(() => _tilt = Offset(
          (local.dx / box.size.width - 0.5).clamp(-0.5, 0.5) * 2,
          (local.dy / box.size.height - 0.5).clamp(-0.5, 0.5) * 2,
        ));
  }

  void _reset() => setState(() {
        _tilt = Offset.zero;
        _down = false;
      });

  @override
  Widget build(BuildContext context) {
    return Entrance3D(
      child: MouseRegion(
        onHover: (e) => _aim(e.localPosition),
        onExit: (_) => _reset(),
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (e) {
            _down = true;
            _aim(e.localPosition);
          },
          onPointerUp: (_) => _reset(),
          onPointerCancel: (_) => _reset(),
          child: TweenAnimationBuilder<Offset>(
            tween: Tween(end: _tilt),
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            child: widget.child,
            builder: (context, t, child) {
              final s = _down ? 0.98 : 1.0;
              return Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0012)
                  ..rotateX(-t.dy * 0.06)
                  ..rotateY(t.dx * 0.06)
                  ..scaleByDouble(s, s, 1, 1),
                child: child,
              );
            },
          ),
        ),
      ),
    );
  }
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

/// Pour une tuile qui est un [Expanded] : garde l'Expanded à l'extérieur
/// et anime son contenu en 3D.
Widget card3DExpanded(Expanded e) => Expanded(flex: e.flex, child: Card3D(child: e.child));

/// Listes animées en 3D : chaque élément bascule en place, en cascade.
/// Mêmes paramètres que ListView.builder / ListView.separated.
class ListView3D {
  static Widget _item(Widget? w, int i, bool reverse) {
    if (w == null) return const SizedBox.shrink();
    if (reverse) return w; // fils de discussion : pas d'animation
    return Entrance3D(delay: Duration(milliseconds: 55 * (i > 8 ? 8 : i)), child: w);
  }

  static Widget builder({
    Key? key,
    Axis scrollDirection = Axis.vertical,
    bool reverse = false,
    ScrollController? controller,
    bool? primary,
    ScrollPhysics? physics,
    bool shrinkWrap = false,
    EdgeInsetsGeometry? padding,
    double? itemExtent,
    required NullableIndexedWidgetBuilder itemBuilder,
    int? itemCount,
    ScrollViewKeyboardDismissBehavior keyboardDismissBehavior = ScrollViewKeyboardDismissBehavior.manual,
  }) =>
      ListView.builder(
        key: key,
        scrollDirection: scrollDirection,
        reverse: reverse,
        controller: controller,
        primary: primary,
        physics: physics,
        shrinkWrap: shrinkWrap,
        padding: padding,
        itemExtent: itemExtent,
        itemCount: itemCount,
        keyboardDismissBehavior: keyboardDismissBehavior,
        itemBuilder: (c, i) => _item(itemBuilder(c, i), i, reverse),
      );

  static Widget separated({
    Key? key,
    Axis scrollDirection = Axis.vertical,
    bool reverse = false,
    ScrollController? controller,
    bool? primary,
    ScrollPhysics? physics,
    bool shrinkWrap = false,
    EdgeInsetsGeometry? padding,
    required NullableIndexedWidgetBuilder itemBuilder,
    required IndexedWidgetBuilder separatorBuilder,
    required int itemCount,
    ScrollViewKeyboardDismissBehavior keyboardDismissBehavior = ScrollViewKeyboardDismissBehavior.manual,
  }) =>
      ListView.separated(
        key: key,
        scrollDirection: scrollDirection,
        reverse: reverse,
        controller: controller,
        primary: primary,
        physics: physics,
        shrinkWrap: shrinkWrap,
        padding: padding,
        itemCount: itemCount,
        keyboardDismissBehavior: keyboardDismissBehavior,
        separatorBuilder: separatorBuilder,
        itemBuilder: (c, i) => _item(itemBuilder(c, i), i, reverse),
      );
}

/// Grilles animées en 3D : chaque case bascule en place, en cascade.
class GridView3D extends StatelessWidget {
  const GridView3D({
    super.key,
    required this.gridDelegate,
    this.children = const [],
    this.padding,
    this.primary,
    this.shrinkWrap = false,
    this.physics,
    this.scrollDirection = Axis.vertical,
    this.controller,
  });

  final SliverGridDelegate gridDelegate;
  final List<Widget> children;
  final EdgeInsetsGeometry? padding;
  final bool? primary;
  final bool shrinkWrap;
  final ScrollPhysics? physics;
  final Axis scrollDirection;
  final ScrollController? controller;

  static Widget _cell(Widget w, int i) =>
      Entrance3D(alignment: Alignment.center, delay: Duration(milliseconds: 60 * (i > 10 ? 10 : i)), child: w);

  static Widget builder({
    Key? key,
    required SliverGridDelegate gridDelegate,
    required NullableIndexedWidgetBuilder itemBuilder,
    int? itemCount,
    EdgeInsetsGeometry? padding,
    bool? primary,
    bool shrinkWrap = false,
    ScrollPhysics? physics,
    Axis scrollDirection = Axis.vertical,
    ScrollController? controller,
  }) =>
      GridView.builder(
        key: key,
        gridDelegate: gridDelegate,
        itemCount: itemCount,
        padding: padding,
        primary: primary,
        shrinkWrap: shrinkWrap,
        physics: physics,
        scrollDirection: scrollDirection,
        controller: controller,
        itemBuilder: (c, i) {
          final w = itemBuilder(c, i);
          return w == null ? null : _cell(w, i);
        },
      );

  @override
  Widget build(BuildContext context) => GridView(
        gridDelegate: gridDelegate,
        padding: padding,
        primary: primary,
        shrinkWrap: shrinkWrap,
        physics: physics,
        scrollDirection: scrollDirection,
        controller: controller,
        children: [for (var i = 0; i < children.length; i++) _cell(children[i], i)],
      );
}

/// Champ de formulaire animé en 3D : apparition en bascule, puis quand on
/// clique dedans il se soulève vers l'avant avec un halo vert.
class Field3D extends StatefulWidget {
  const Field3D({super.key, required this.child});
  final Widget child;

  @override
  State<Field3D> createState() => _Field3DState();
}

class _Field3DState extends State<Field3D> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    return Entrance3D(
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (f) {
          // Le focus peut changer pendant la fermeture d’une fenêtre.
          if (mounted) setState(() => _focused = f);
        },
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: _focused ? 1 : 0),
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          child: widget.child,
          builder: (context, t, child) => Transform(
            alignment: Alignment.bottomCenter,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0015)
              ..rotateX(-0.06 * t)
              ..scaleByDouble(1 + 0.015 * t, 1 + 0.015 * t, 1, 1),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF10E891).withValues(alpha: 0.28 * t),
                    blurRadius: 16 * t,
                    offset: Offset(0, 6 * t),
                  ),
                ],
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Titre animé en 3D : il pivote comme une page qu'on tourne en apparaissant.
class Text3D extends StatelessWidget {
  const Text3D({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutBack,
      child: child,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform(
          alignment: Alignment.centerLeft,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.002)
            ..rotateY((1 - t) * 1.1)
            ..rotateX((1 - t) * -0.3),
          child: child,
        ),
      ),
    );
  }
}
