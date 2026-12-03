import 'package:flutter/material.dart';

/// Effet 3D des boutons : au survol le bouton se soulève, à l'appui il
/// s'enfonce et s'incline vers le doigt. Ne bloque jamais le clic.
class Press3D extends StatefulWidget {
  const Press3D({super.key, required this.child, this.enabled = true});
  final Widget child;
  final bool enabled;

  @override
  State<Press3D> createState() => _Press3DState();
}

class _Press3DState extends State<Press3D> {
  Offset _tilt = Offset.zero;
  bool _down = false;
  bool _hover = false;

  void _aim(Offset p) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || box.size.isEmpty) return;
    _tilt = Offset(
      ((p.dx / box.size.width) - 0.5).clamp(-0.5, 0.5) * 2,
      ((p.dy / box.size.height) - 0.5).clamp(-0.5, 0.5) * 2,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    final scale = _down ? 0.95 : (_hover ? 1.03 : 1.0);
    final tilt = _down ? _tilt : Offset.zero;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() {
        _hover = false;
        _down = false;
      }),
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (e) => setState(() {
          _down = true;
          _aim(e.localPosition);
        }),
        onPointerUp: (_) => setState(() => _down = false),
        onPointerCancel: (_) => setState(() => _down = false),
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: scale),
          duration: Duration(milliseconds: _down ? 90 : 260),
          curve: _down ? Curves.easeOut : Curves.elasticOut,
          child: widget.child,
          builder: (context, s, child) => TweenAnimationBuilder<Offset>(
            tween: Tween(end: tilt),
            duration: const Duration(milliseconds: 140),
            child: child,
            builder: (context, t, child) => Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.002)
                ..rotateX(-t.dy * 0.25)
                ..rotateY(t.dx * 0.25)
                ..scaleByDouble(s, s, 1, 1),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Versions 3D des boutons Material (mêmes paramètres) ──────────────────

class ElevatedButton3D extends StatelessWidget {
  const ElevatedButton3D({
    super.key,
    required this.onPressed,
    this.onLongPress,
    this.onHover,
    this.onFocusChange,
    this.style,
    this.focusNode,
    this.autofocus = false,
    this.clipBehavior,
    required this.child,
  });

  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final ValueChanged<bool>? onHover;
  final ValueChanged<bool>? onFocusChange;
  final ButtonStyle? style;
  final FocusNode? focusNode;
  final bool autofocus;
  final Clip? clipBehavior;
  final Widget? child;

  static Widget icon({
    Key? key,
    required VoidCallback? onPressed,
    VoidCallback? onLongPress,
    ButtonStyle? style,
    FocusNode? focusNode,
    bool autofocus = false,
    Widget? icon,
    required Widget label,
    IconAlignment? iconAlignment,
  }) =>
      Press3D(
        key: key,
        enabled: onPressed != null,
        child: ElevatedButton.icon(
          onPressed: onPressed,
          onLongPress: onLongPress,
          style: style,
          focusNode: focusNode,
          autofocus: autofocus,
          icon: icon,
          label: label,
          iconAlignment: iconAlignment,
        ),
      );

  @override
  Widget build(BuildContext context) => Press3D(
        enabled: onPressed != null,
        child: ElevatedButton(
          onPressed: onPressed,
          onLongPress: onLongPress,
          onHover: onHover,
          onFocusChange: onFocusChange,
          style: style,
          focusNode: focusNode,
          autofocus: autofocus,
          clipBehavior: clipBehavior,
          child: child,
        ),
      );
}

class OutlinedButton3D extends StatelessWidget {
  const OutlinedButton3D({
    super.key,
    required this.onPressed,
    this.onLongPress,
    this.style,
    this.focusNode,
    this.autofocus = false,
    required this.child,
  });

  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final ButtonStyle? style;
  final FocusNode? focusNode;
  final bool autofocus;
  final Widget? child;

  static Widget icon({
    Key? key,
    required VoidCallback? onPressed,
    VoidCallback? onLongPress,
    ButtonStyle? style,
    FocusNode? focusNode,
    bool autofocus = false,
    Widget? icon,
    required Widget label,
    IconAlignment? iconAlignment,
  }) =>
      Press3D(
        key: key,
        enabled: onPressed != null,
        child: OutlinedButton.icon(
          onPressed: onPressed,
          onLongPress: onLongPress,
          style: style,
          focusNode: focusNode,
          autofocus: autofocus,
          icon: icon,
          label: label,
          iconAlignment: iconAlignment,
        ),
      );

  @override
  Widget build(BuildContext context) => Press3D(
        enabled: onPressed != null,
        child: OutlinedButton(
          onPressed: onPressed,
          onLongPress: onLongPress,
          style: style,
          focusNode: focusNode,
          autofocus: autofocus,
          child: child,
        ),
      );
}

class TextButton3D extends StatelessWidget {
  const TextButton3D({
    super.key,
    required this.onPressed,
    this.onLongPress,
    this.style,
    this.focusNode,
    this.autofocus = false,
    required this.child,
  });

  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final ButtonStyle? style;
  final FocusNode? focusNode;
  final bool autofocus;
  final Widget child;

  static Widget icon({
    Key? key,
    required VoidCallback? onPressed,
    VoidCallback? onLongPress,
    ButtonStyle? style,
    FocusNode? focusNode,
    bool autofocus = false,
    Widget? icon,
    required Widget label,
    IconAlignment? iconAlignment,
  }) =>
      Press3D(
        key: key,
        enabled: onPressed != null,
        child: TextButton.icon(
          onPressed: onPressed,
          onLongPress: onLongPress,
          style: style,
          focusNode: focusNode,
          autofocus: autofocus,
          icon: icon,
          label: label,
          iconAlignment: iconAlignment,
        ),
      );

  @override
  Widget build(BuildContext context) => Press3D(
        enabled: onPressed != null,
        child: TextButton(
          onPressed: onPressed,
          onLongPress: onLongPress,
          style: style,
          focusNode: focusNode,
          autofocus: autofocus,
          child: child,
        ),
      );
}
