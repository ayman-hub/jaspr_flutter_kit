import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/jaspr.dart';

import 'layout.dart';

/// Animates changes to size, spacing, decoration, transform, or opacity using
/// CSS hardware-accelerated transitions controlled directly from Dart state.
class AnimatedContainer extends StatelessComponent {
  final Duration duration;
  final dom.Curve curve;
  final dom.Unit? width;
  final dom.Unit? height;
  final EdgeInsets? padding;
  final EdgeInsets? margin;
  final dom.Color? color;
  final dom.BorderRadius? borderRadius;
  final dom.Border? border;
  final BoxDecoration? decoration;
  final Alignment? alignment;
  final dom.Transform? transform;
  final double? opacity;
  final void Function()? onTap;
  final Component? child;

  const AnimatedContainer({
    this.duration = const Duration(milliseconds: 300),
    this.curve = dom.Curve.easeInOut,
    this.width,
    this.height,
    this.padding,
    this.margin,
    this.color,
    this.borderRadius,
    this.border,
    this.decoration,
    this.alignment,
    this.transform,
    this.opacity,
    this.onTap,
    this.child,
    super.key,
  });

  @override
  Component build(BuildContext context) {
    final resolvedColor = decoration?.color ?? color;
    final resolvedRadius = decoration?.borderRadius ?? borderRadius;
    final resolvedBorder = decoration?.border ?? border;

    return dom.div(
      events: onTap != null ? {'click': (_) => onTap!()} : null,
      styles: dom.Styles(
        display: alignment != null ? .flex : null,
        justifyContent: alignment?.justify,
        alignItems: alignment?.align,
        width: width,
        height: height,
        padding: padding,
        margin: margin,
        boxSizing: .borderBox,
        backgroundColor: resolvedColor,
        backgroundImage: decoration?.backgroundImage,
        radius: resolvedRadius,
        border: resolvedBorder,
        shadow: decoration?.boxShadow,
        transform: transform,
        opacity: opacity,
        cursor: onTap != null ? .pointer : null,
        transition: dom.Transition('all', duration: duration, curve: curve),
      ),
      [if (child != null) child!],
    );
  }
}

/// Smoothly animates [opacity] changes via CSS transitions.
class AnimatedOpacity extends StatelessComponent {
  final double opacity;
  final Duration duration;
  final dom.Curve curve;
  final Component child;

  const AnimatedOpacity({
    required this.opacity,
    this.duration = const Duration(milliseconds: 280),
    this.curve = dom.Curve.easeInOut,
    required this.child,
    super.key,
  });

  @override
  Component build(BuildContext context) {
    return dom.div(
      styles: dom.Styles(
        opacity: opacity,
        pointerEvents: opacity <= 0.01 ? .none : .auto,
        transition: dom.Transition('opacity', duration: duration, curve: curve),
      ),
      [child],
    );
  }
}

/// Smoothly animates 2D scale changes via CSS `transform`.
class AnimatedScale extends StatelessComponent {
  final double scale;
  final Duration duration;
  final dom.Curve curve;
  final Component child;

  const AnimatedScale({
    required this.scale,
    this.duration = const Duration(milliseconds: 260),
    this.curve = dom.Curve.easeOut,
    required this.child,
    super.key,
  });

  @override
  Component build(BuildContext context) {
    return dom.div(
      styles: dom.Styles(
        transform: dom.Transform.scale(scale),
        transition: dom.Transition('transform', duration: duration, curve: curve),
      ),
      [child],
    );
  }
}

/// Smoothly translates [child] by [offsetX] and [offsetY] via CSS `transform`.
class AnimatedSlide extends StatelessComponent {
  final dom.Unit offsetX;
  final dom.Unit offsetY;
  final Duration duration;
  final dom.Curve curve;
  final Component child;

  const AnimatedSlide({
    this.offsetX = dom.Unit.zero,
    this.offsetY = dom.Unit.zero,
    this.duration = const Duration(milliseconds: 300),
    this.curve = dom.Curve.easeOut,
    required this.child,
    super.key,
  });

  @override
  Component build(BuildContext context) {
    return dom.div(
      styles: dom.Styles(
        transform: dom.Transform.translate(x: offsetX, y: offsetY),
        transition: dom.Transition('transform', duration: duration, curve: curve),
      ),
      [child],
    );
  }
}
