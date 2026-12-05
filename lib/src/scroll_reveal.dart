import 'dart:js_interop';

import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/jaspr.dart';
import 'package:web/web.dart' as web;

import 'widget_aliases.dart';

/// Entrance animation direction for [ScrollReveal].
enum RevealDirection { up, down, left, right, scale, fade }

/// Animates [child] automatically when it scrolls into view using the
/// browser's native `IntersectionObserver` + hardware-accelerated CSS transitions.
class ScrollReveal extends StatefulWidget {
  final Widget child;
  final RevealDirection direction;
  final Duration duration;
  final Duration delay;
  final double distancePx;
  final double threshold;
  final bool once;
  final String? scrollRootId;

  const ScrollReveal({
    required this.child,
    this.direction = RevealDirection.up,
    this.duration = const Duration(milliseconds: 550),
    this.delay = Duration.zero,
    this.distancePx = 28,
    this.threshold = 0.2,
    this.once = false,
    this.scrollRootId,
    super.key,
  });

  @override
  State<ScrollReveal> createState() => _ScrollRevealState();
}

class _ScrollRevealState extends State<ScrollReveal> {
  static int _counter = 0;
  late final String _domId = 'fk-reveal-${++_counter}';

  bool _visible = false;
  web.IntersectionObserver? _observer;

  @override
  void initState() {
    super.initState();
    web.window.requestAnimationFrame(((JSNumber _) => _attachObserver()).toJS);
  }

  void _attachObserver() {
    if (!mounted) return;
    final el = web.document.getElementById(_domId);
    if (el == null) return;

    final rootEl = component.scrollRootId != null
        ? web.document.getElementById(component.scrollRootId!)
        : null;

    _observer = web.IntersectionObserver(
      ((JSArray<web.IntersectionObserverEntry> entries, web.IntersectionObserver obs) {
        if (!mounted || entries.length == 0) return;
        final entry = entries[0];
        if (entry.isIntersecting) {
          if (!_visible) {
            setState(() => _visible = true);
          }
          if (component.once) {
            obs.unobserve(el);
          }
        } else if (!component.once && _visible) {
          setState(() => _visible = false);
        }
      }).toJS,
      web.IntersectionObserverInit(
        root: rootEl,
        threshold: component.threshold.toJS,
      ),
    );
    _observer!.observe(el);
  }

  @override
  void dispose() {
    _observer?.disconnect();
    _observer = null;
    super.dispose();
  }

  dom.Transform _hiddenTransform() {
    final d = component.distancePx;
    return switch (component.direction) {
      RevealDirection.up => dom.Transform.translate(y: d.px),
      RevealDirection.down => dom.Transform.translate(y: (-d).px),
      RevealDirection.left => dom.Transform.translate(x: (-d).px),
      RevealDirection.right => dom.Transform.translate(x: d.px),
      RevealDirection.scale => const dom.Transform.scale(0.92),
      RevealDirection.fade => dom.Transform.none,
    };
  }

  @override
  Widget build(BuildContext context) {
    return dom.div(
      id: _domId,
      styles: dom.Styles(
        opacity: _visible ? 1.0 : 0.0,
        transform: _visible ? dom.Transform.none : _hiddenTransform(),
        transition: dom.Transition(
          'opacity, transform',
          duration: component.duration,
          curve: const dom.Curve.cubicBezier(0.16, 1, 0.3, 1),
          delay: component.delay,
        ),
      ),
      [component.child],
    );
  }
}

/// Simple helper to smoothly scroll to any slide or section by DOM `id`.
class SlideScrollHelper {
  static void scrollToId(String elementId, {bool smooth = true}) {
    final el = web.document.getElementById(elementId);
    if (el == null) return;
    el.scrollIntoView(
      web.ScrollIntoViewOptions(
        behavior: smooth ? 'smooth' : 'auto',
        block: 'start',
      ),
    );
  }
}
