import 'package:flutter/material.dart';

/// Animación de entrada para pantallas y secciones.
class CampusEntrance extends StatelessWidget {
  const CampusEntrance({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 220),
  });

  final Widget child;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return child;
    }

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: duration,
      curve: Curves.easeOutCubic,
      child: child,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 10 * (1 - value)),
            child: child,
          ),
        );
      },
    );
  }
}

/// Retroalimentación visual al presionar un botón.
class CampusPressAnimation extends StatefulWidget {
  const CampusPressAnimation({
    super.key,
    required this.child,
    this.enabled = true,
  });

  final Widget child;
  final bool enabled;

  @override
  State<CampusPressAnimation> createState() => _CampusPressAnimationState();
}

class _CampusPressAnimationState extends State<CampusPressAnimation> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!mounted || _pressed == value) return;

    setState(() {
      _pressed = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Listener(
      onPointerDown: widget.enabled ? (_) => _setPressed(true) : null,
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: !reduceMotion && widget.enabled && _pressed ? 0.98 : 1,
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 100),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Barra de progreso con transición suave.
class CampusAnimatedProgress extends StatelessWidget {
  const CampusAnimatedProgress({
    super.key,
    required this.value,
    required this.color,
  });

  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0.0, 1.0).toDouble()),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      builder: (context, progress, _) {
        return LinearProgressIndicator(
          value: progress,
          minHeight: 8,
          borderRadius: BorderRadius.circular(20),
          color: color,
          backgroundColor: color.withValues(alpha: 0.12),
        );
      },
    );
  }
}

/// Transición visual para textos que cambian de estado.
class CampusAnimatedStatus extends StatelessWidget {
  const CampusAnimatedStatus({
    super.key,
    required this.child,
    required this.status,
  });

  final Widget child;
  final String status;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 200),
      child: KeyedSubtree(key: ValueKey(status), child: child),
    );
  }
}
