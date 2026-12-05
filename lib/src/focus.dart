import 'dart:js_interop';

import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/jaspr.dart';
import 'package:web/web.dart' as web;

import 'widget_aliases.dart';

/// Controls and observes focus on a DOM-backed widget, similar to Flutter's `FocusNode`.
class FocusNode extends ChangeNotifier {
  static int _counter = 0;

  /// Unique DOM `id` assigned to the focusable element so [requestFocus] works
  /// immediately even before the element has been focused once.
  final String domId = 'fk-focus-${++_counter}';

  bool _hasFocus = false;
  bool _disposed = false;
  web.HTMLElement? _element;

  bool get hasFocus => _hasFocus;

  void attach(web.HTMLElement element) {
    _element = element;
  }

  void detach(web.HTMLElement element) {
    if (_element == element) {
      _element = null;
    }
  }

  void updateFocus(bool focused) {
    if (_disposed) return;
    if (_hasFocus != focused) {
      _hasFocus = focused;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _element = null;
    super.dispose();
  }

  /// Programmatically focuses the attached element.
  void requestFocus() {
    final target = _element ?? web.document.getElementById(domId);
    if (target.isA<web.HTMLElement>()) {
      (target as web.HTMLElement).focus();
    }
    updateFocus(true);
  }

  /// Programmatically removes focus from the attached element.
  void unfocus() {
    final target = _element ?? web.document.getElementById(domId);
    if (target.isA<web.HTMLElement>()) {
      (target as web.HTMLElement).blur();
    }
    updateFocus(false);
  }
}

/// Tracks focus state around a [child] or [builder] using `tabindex` and DOM focus events.
class Focus extends StatefulWidget {
  final FocusNode? focusNode;
  final bool autofocus;
  final void Function(bool hasFocus)? onFocusChange;
  final Widget Function(BuildContext context, bool hasFocus)? builder;
  final Widget? child;

  const Focus({
    this.focusNode,
    this.autofocus = false,
    this.onFocusChange,
    this.builder,
    this.child,
    super.key,
  }) : assert(builder != null || child != null, 'Provide builder or child.');

  @override
  State<Focus> createState() => _FocusState();
}

class _FocusState extends State<Focus> {
  FocusNode? _ownedNode;
  bool _hasFocus = false;

  FocusNode get _node => component.focusNode ?? (_ownedNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _node.addListener(_onNodeChanged);
  }

  @override
  void didUpdateComponent(Focus oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (oldComponent.focusNode != component.focusNode) {
      (oldComponent.focusNode ?? _ownedNode)?.removeListener(_onNodeChanged);
      _node.addListener(_onNodeChanged);
    }
  }

  void _onNodeChanged() {
    if (mounted && _hasFocus != _node.hasFocus) {
      setState(() => _hasFocus = _node.hasFocus);
      component.onFocusChange?.call(_hasFocus);
    }
  }

  @override
  void dispose() {
    _node.removeListener(_onNodeChanged);
    _ownedNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return dom.div(
      id: _node.domId,
      attributes: {
        'tabindex': '0',
        if (component.autofocus) 'autofocus': '',
      },
      events: {
        'focusin': (e) {
          final target = e.currentTarget;
          if (target.isA<web.HTMLElement>()) {
            _node.attach(target as web.HTMLElement);
          }
          _node.updateFocus(true);
        },
        'focusout': (_) {
          _node.updateFocus(false);
        },
      },
      styles: dom.Styles(
        outline: const dom.Outline(style: .none),
        radius: dom.BorderRadius.all(dom.Radius.circular(12.px)),
        shadow: _hasFocus
            ? const dom.BoxShadow(
                offsetX: dom.Unit.zero,
                offsetY: dom.Unit.zero,
                spread: dom.Unit.pixels(3),
                color: dom.Color('#2563EB33'),
              )
            : null,
        transition: const dom.Transition(
          'box-shadow',
          duration: Duration(milliseconds: 160),
        ),
      ),
      [
        component.builder != null
            ? component.builder!(context, _hasFocus)
            : component.child!,
      ],
    );
  }
}
