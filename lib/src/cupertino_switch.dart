import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/jaspr.dart' show BuildContext;

import 'layout.dart';
import 'widget_aliases.dart';

/// Alias for [CupertinoSwitch].
typedef IOSSwitch = CupertinoSwitch;

/// Authentic iOS-style toggle switch (`51x31` pill track, `#34C759` active green,
/// and spring-animated `27x27` thumb), matching Flutter's `CupertinoSwitch`.
class CupertinoSwitch extends StatelessWidget {
  final bool value;
  final void Function(bool value)? onChanged;
  final dom.Color activeColor;
  final dom.Color trackColor;
  final dom.Color thumbColor;
  final String? label;
  final String? subtitle;

  const CupertinoSwitch({
    required this.value,
    required this.onChanged,
    this.activeColor = const dom.Color('#34C759'),
    this.trackColor = const dom.Color('#E2E8F0'),
    this.thumbColor = dom.Colors.white,
    this.label,
    this.subtitle,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final isDisabled = onChanged == null;

    final track = dom.button(
      type: dom.ButtonType.button,
      disabled: isDisabled,
      attributes: {
        'role': 'switch',
        'aria-checked': value ? 'true' : 'false',
        if (label != null) 'aria-label': label!,
      },
      onClick: isDisabled ? null : () => onChanged!(!value),
      styles: dom.Styles(
        position: const dom.Position.relative(),
        display: .inlineFlex,
        alignItems: .center,
        flex: const dom.Flex(shrink: 0),
        width: 51.px,
        height: 31.px,
        padding: dom.Padding.zero,
        border: dom.Border.none,
        radius: dom.BorderRadius.all(dom.Radius.circular(999.px)),
        backgroundColor: value ? activeColor : trackColor,
        cursor: isDisabled ? dom.Cursor.notAllowed : dom.Cursor.pointer,
        opacity: isDisabled ? 0.5 : 1.0,
        outline: const dom.Outline(style: .none),
        raw: const {'direction': 'ltr'},
        transition: const dom.Transition(
          'background-color, opacity',
          duration: Duration(milliseconds: 220),
          curve: dom.Curve.easeInOut,
        ),
      ),
      [
        dom.span(
          styles: dom.Styles(
            position: const dom.Position.absolute(
              top: dom.Unit.pixels(2),
              left: dom.Unit.pixels(2),
            ),
            width: 27.px,
            height: 27.px,
            backgroundColor: thumbColor,
            radius: dom.BorderRadius.all(dom.Radius.circular(999.px)),
            shadow: const dom.BoxShadow.combine([
              dom.BoxShadow(
                offsetX: dom.Unit.zero,
                offsetY: dom.Unit.pixels(3),
                blur: dom.Unit.pixels(8),
                color: dom.Color('#00000026'),
              ),
              dom.BoxShadow(
                offsetX: dom.Unit.zero,
                offsetY: dom.Unit.pixels(1),
                blur: dom.Unit.pixels(2),
                color: dom.Color('#00000014'),
              ),
            ]),
            transform: value
                ? dom.Transform.translate(x: 20.px)
                : dom.Transform.translate(x: dom.Unit.zero),
            transition: const dom.Transition(
              'transform',
              duration: Duration(milliseconds: 220),
              curve: dom.Curve.cubicBezier(0.34, 1.4, 0.64, 1),
            ),
          ),
          const [],
        ),
      ],
    );

    if (label == null && subtitle == null) {
      return track;
    }

    return Container(
      onTap: isDisabled ? null : () => onChanged!(!value),
      cursor: isDisabled ? dom.Cursor.notAllowed : dom.Cursor.pointer,
      padding: EdgeInsets.symmetric(horizontal: 14.px, vertical: 10.px),
      decoration: BoxDecoration(
        color: const dom.Color('#F8FAFC'),
        borderRadius: dom.BorderRadius.all(dom.Radius.circular(12.px)),
        border: dom.Border.all(width: 1.px, color: const dom.Color('#E2E8F0')),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        gap: 12.px,
        children: [
          Expanded(
            child: Column(
              gap: 2.px,
              children: [
                if (label != null)
                  Text(
                    label!,
                    fontSize: 14.px,
                    fontWeight: dom.FontWeight.w700,
                    color: const dom.Color('#0F172A'),
                  ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    fontSize: 12.px,
                    color: const dom.Color('#64748B'),
                  ),
              ],
            ),
          ),
          dom.div(
            events: {'click': (e) => e.stopPropagation()},
            [track],
          ),
        ],
      ),
    );
  }
}
