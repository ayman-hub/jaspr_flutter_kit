import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/jaspr.dart' hide Text;

import 'layout.dart';
import 'widget_aliases.dart';

/// Placement of a [Tooltip] or [RichTooltip] relative to its anchor child.
enum TooltipPosition { top, bottom, left, right }

/// How a tooltip is activated.
enum TooltipTrigger { hover, click, both }

/// Classic Flutter-style [Tooltip] with hover/focus/click support and placement options.
class Tooltip extends StatefulWidget {
  final String message;
  final TooltipPosition position;
  final TooltipTrigger trigger;
  final dom.Color? backgroundColor;
  final Widget child;

  const Tooltip({
    required this.message,
    this.position = TooltipPosition.top,
    this.trigger = TooltipTrigger.hover,
    this.backgroundColor,
    required this.child,
    super.key,
  });

  @override
  State<Tooltip> createState() => _TooltipState();
}

class _TooltipState extends State<Tooltip> {
  bool _visible = false;

  void _show() {
    if (!_visible) setState(() => _visible = true);
  }

  void _hide() {
    if (_visible) setState(() => _visible = false);
  }

  @override
  Widget build(BuildContext context) {
    final allowHover = component.trigger == TooltipTrigger.hover ||
        component.trigger == TooltipTrigger.both;
    final allowClick = component.trigger == TooltipTrigger.click ||
        component.trigger == TooltipTrigger.both;

    final (pos, baseTransform, activeTransform) = _geometry(component.position);

    return dom.div(
      attributes: const {'tabindex': '0'},
      events: {
        if (allowHover) 'mouseenter': (_) => _show(),
        if (allowHover) 'mouseleave': (_) => _hide(),
        'focusin': (_) => _show(),
        'focusout': (_) => _hide(),
        if (allowClick) 'click': (_) => setState(() => _visible = !_visible),
      },
      styles: const dom.Styles(
        position: dom.Position.relative(),
        display: .inlineFlex,
        alignItems: .center,
        outline: dom.Outline(style: .none),
      ),
      [
        component.child,
        dom.div(
          attributes: {'role': 'tooltip'},
          styles: dom.Styles(
            position: pos,
            zIndex: const dom.ZIndex(60),
            padding: dom.Padding.symmetric(horizontal: 10.px, vertical: 6.px),
            backgroundColor:
                component.backgroundColor ?? const dom.Color('#0F172A'),
            color: dom.Colors.white,
            radius: dom.BorderRadius.all(dom.Radius.circular(8.px)),
            fontSize: 12.px,
            fontWeight: dom.FontWeight.w600,
            whiteSpace: dom.WhiteSpace.noWrap,
            pointerEvents: .none,
            opacity: _visible ? 1.0 : 0.0,
            transform: _visible ? activeTransform : baseTransform,
            shadow: const dom.BoxShadow(
              offsetX: dom.Unit.zero,
              offsetY: dom.Unit.pixels(6),
              blur: dom.Unit.pixels(16),
              color: dom.Color('#0F172A33'),
            ),
            transition: const dom.Transition(
              'opacity, transform',
              duration: Duration(milliseconds: 160),
              curve: dom.Curve.easeOut,
            ),
          ),
          [Component.text(component.message)],
        ),
      ],
    );
  }
}

/// A richer interactive tooltip / info popover ("other tooltip") supporting
/// a title, detailed body, badge, and hover or click activation.
class RichTooltip extends StatefulWidget {
  final String title;
  final String description;
  final String? badge;
  final TooltipPosition position;
  final TooltipTrigger trigger;
  final Widget child;

  const RichTooltip({
    required this.title,
    required this.description,
    this.badge,
    this.position = TooltipPosition.bottom,
    this.trigger = TooltipTrigger.both,
    required this.child,
    super.key,
  });

  @override
  State<RichTooltip> createState() => _RichTooltipState();
}

class _RichTooltipState extends State<RichTooltip> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final allowHover = component.trigger == TooltipTrigger.hover ||
        component.trigger == TooltipTrigger.both;
    final allowClick = component.trigger == TooltipTrigger.click ||
        component.trigger == TooltipTrigger.both;

    final (pos, baseTransform, activeTransform) = _geometry(component.position);

    return dom.div(
      events: {
        if (allowHover) 'mouseenter': (_) => setState(() => _open = true),
        if (allowHover) 'mouseleave': (_) => setState(() => _open = false),
        if (allowClick)
          'click': (e) {
            e.stopPropagation();
            setState(() => _open = !_open);
          },
      },
      styles: const dom.Styles(
        position: dom.Position.relative(),
        display: .inlineFlex,
        alignItems: .center,
      ),
      [
        component.child,
        dom.div(
          attributes: {'role': 'dialog', 'aria-label': component.title},
          styles: dom.Styles(
            position: pos,
            zIndex: const dom.ZIndex(65),
            width: 240.px,
            padding: dom.Padding.all(12.px),
            boxSizing: .borderBox,
            backgroundColor: dom.Colors.white,
            border: dom.Border.all(
              width: 1.px,
              color: const dom.Color('#CBD5E1'),
            ),
            radius: dom.BorderRadius.all(dom.Radius.circular(12.px)),
            shadow: const dom.BoxShadow(
              offsetX: dom.Unit.zero,
              offsetY: dom.Unit.pixels(12),
              blur: dom.Unit.pixels(28),
              color: dom.Color('#0F172A24'),
            ),
            pointerEvents: _open ? .auto : .none,
            opacity: _open ? 1.0 : 0.0,
            transform: _open ? activeTransform : baseTransform,
            transition: const dom.Transition(
              'opacity, transform',
              duration: Duration(milliseconds: 180),
              curve: dom.Curve.easeOut,
            ),
          ),
          [
            Column(
              gap: 6.px,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  gap: 8.px,
                  children: [
                    Text(
                      component.title,
                      fontSize: 13.px,
                      fontWeight: dom.FontWeight.w800,
                      color: const dom.Color('#0F172A'),
                    ),
                    if (component.badge != null)
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 7.px,
                          vertical: 2.px,
                        ),
                        decoration: BoxDecoration(
                          color: const dom.Color('#DBEAFE'),
                          borderRadius: dom.BorderRadius.all(
                            dom.Radius.circular(999.px),
                          ),
                        ),
                        child: Text(
                          component.badge!,
                          fontSize: 10.px,
                          fontWeight: dom.FontWeight.w800,
                          color: const dom.Color('#1D4ED8'),
                        ),
                      ),
                  ],
                ),
                Text(
                  component.description,
                  fontSize: 12.px,
                  color: const dom.Color('#475569'),
                  lineHeight: 1.5.em,
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

(dom.Position, dom.Transform, dom.Transform) _geometry(TooltipPosition pos) {
  return switch (pos) {
    TooltipPosition.top => (
        const dom.Position.absolute(
          bottom: dom.Unit.percent(100),
          left: dom.Unit.percent(50),
        ),
        dom.Transform.combine([
          dom.Transform.translate(x: (-50).percent, y: (-4).px),
        ]),
        dom.Transform.combine([
          dom.Transform.translate(x: (-50).percent, y: (-8).px),
        ]),
      ),
    TooltipPosition.bottom => (
        const dom.Position.absolute(
          top: dom.Unit.percent(100),
          left: dom.Unit.percent(50),
        ),
        dom.Transform.combine([
          dom.Transform.translate(x: (-50).percent, y: 4.px),
        ]),
        dom.Transform.combine([
          dom.Transform.translate(x: (-50).percent, y: 8.px),
        ]),
      ),
    TooltipPosition.left => (
        const dom.Position.absolute(
          right: dom.Unit.percent(100),
          top: dom.Unit.percent(50),
        ),
        dom.Transform.combine([
          dom.Transform.translate(x: (-4).px, y: (-50).percent),
        ]),
        dom.Transform.combine([
          dom.Transform.translate(x: (-8).px, y: (-50).percent),
        ]),
      ),
    TooltipPosition.right => (
        const dom.Position.absolute(
          left: dom.Unit.percent(100),
          top: dom.Unit.percent(50),
        ),
        dom.Transform.combine([
          dom.Transform.translate(x: 4.px, y: (-50).percent),
        ]),
        dom.Transform.combine([
          dom.Transform.translate(x: 8.px, y: (-50).percent),
        ]),
      ),
  };
}
