import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/jaspr.dart' hide Text;

import 'form.dart';
import 'layout.dart';
import 'widget_aliases.dart';

/// Flutter-style animated [Checkbox] supporting `tristate` (`true`, `false`, `null`),
/// custom colors, optional circular/iOS shape, and optional inline label.
class Checkbox extends StatelessWidget {
  final bool? value;
  final void Function(bool? value)? onChanged;
  final bool tristate;
  final dom.Color activeColor;
  final dom.Color checkColor;
  final dom.BorderRadius? borderRadius;
  final String? label;

  const Checkbox({
    required this.value,
    required this.onChanged,
    this.tristate = false,
    this.activeColor = const dom.Color('#2563EB'),
    this.checkColor = dom.Colors.white,
    this.borderRadius,
    this.label,
    super.key,
  }) : assert(tristate || value != null, 'Non-tristate Checkbox value cannot be null.');

  void _handleTap() {
    final cb = onChanged;
    if (cb == null) return;
    if (!tristate) {
      cb(!(value ?? false));
      return;
    }
    switch (value) {
      case false:
        cb(true);
      case true:
        cb(null);
      case null:
        cb(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDisabled = onChanged == null;
    final isChecked = value == true;
    final isMixed = tristate && value == null;
    final isActive = isChecked || isMixed;

    final box = dom.button(
      type: dom.ButtonType.button,
      disabled: isDisabled,
      attributes: {
        'role': 'checkbox',
        'aria-checked': isMixed ? 'mixed' : (isChecked ? 'true' : 'false'),
        if (label != null) 'aria-label': label!,
      },
      onClick: isDisabled ? null : _handleTap,
      styles: dom.Styles(
        display: .inlineFlex,
        alignItems: .center,
        justifyContent: .center,
        flex: const dom.Flex(shrink: 0),
        width: 22.px,
        height: 22.px,
        padding: dom.Padding.zero,
        backgroundColor: isActive ? activeColor : dom.Colors.white,
        border: dom.Border.all(
          width: 2.px,
          color: isActive ? activeColor : const dom.Color('#94A3B8'),
        ),
        radius: borderRadius ?? dom.BorderRadius.all(dom.Radius.circular(6.px)),
        cursor: isDisabled ? dom.Cursor.notAllowed : dom.Cursor.pointer,
        opacity: isDisabled ? 0.5 : 1.0,
        outline: const dom.Outline(style: .none),
        transition: const dom.Transition(
          'background-color, border-color, transform',
          duration: Duration(milliseconds: 160),
          curve: dom.Curve.easeOut,
        ),
      ),
      [
        dom.span(
          styles: dom.Styles(
            color: checkColor,
            fontSize: 13.px,
            fontWeight: dom.FontWeight.w800,
            lineHeight: 1.em,
            transform: isActive
                ? const dom.Transform.scale(1.0)
                : const dom.Transform.scale(0.3),
            opacity: isActive ? 1.0 : 0.0,
            transition: const dom.Transition(
              'opacity, transform',
              duration: Duration(milliseconds: 150),
              curve: dom.Curve.easeOut,
            ),
          ),
          [Component.text(isMixed ? '–' : '✓')],
        ),
      ],
    );

    if (label == null) return box;

    return dom.div(
      events: isDisabled ? null : {'click': (_) => _handleTap()},
      styles: dom.Styles(
        display: .inlineFlex,
        alignItems: .center,
        gap: dom.Gap.all(10.px),
        cursor: isDisabled ? dom.Cursor.notAllowed : dom.Cursor.pointer,
        userSelect: dom.UserSelect.none,
      ),
      [
        dom.div(events: {'click': (e) => e.stopPropagation()}, [box]),
        Text(
          label!,
          fontSize: 14.px,
          fontWeight: dom.FontWeight.w600,
          color: isDisabled
              ? const dom.Color('#94A3B8')
              : const dom.Color('#0F172A'),
        ),
      ],
    );
  }
}

/// Card-styled list tile with a [Checkbox], matching Flutter's `CheckboxListTile`.
class CheckboxListTile extends StatelessWidget {
  final bool? value;
  final void Function(bool? value)? onChanged;
  final bool tristate;
  final String title;
  final String? subtitle;
  final dom.Color activeColor;
  final dom.BorderRadius? checkboxRadius;

  const CheckboxListTile({
    required this.value,
    required this.onChanged,
    required this.title,
    this.tristate = false,
    this.subtitle,
    this.activeColor = const dom.Color('#2563EB'),
    this.checkboxRadius,
    super.key,
  });

  void _toggle() {
    final cb = onChanged;
    if (cb == null) return;
    if (!tristate) {
      cb(!(value ?? false));
      return;
    }
    switch (value) {
      case false:
        cb(true);
      case true:
        cb(null);
      case null:
        cb(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDisabled = onChanged == null;
    final isSelected = value == true;

    return Container(
      onTap: isDisabled ? null : _toggle,
      cursor: isDisabled ? dom.Cursor.notAllowed : dom.Cursor.pointer,
      padding: EdgeInsets.symmetric(horizontal: 14.px, vertical: 10.px),
      decoration: BoxDecoration(
        color: isSelected
            ? const dom.Color('#EFF6FF')
            : const dom.Color('#F8FAFC'),
        borderRadius: dom.BorderRadius.all(dom.Radius.circular(12.px)),
        border: dom.Border.all(
          width: 1.px,
          color: isSelected
              ? const dom.Color('#93C5FD')
              : const dom.Color('#E2E8F0'),
        ),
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
                Text(
                  title,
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
            [
              Checkbox(
                value: value,
                tristate: tristate,
                activeColor: activeColor,
                borderRadius: checkboxRadius,
                onChanged: onChanged,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Validated checkbox integrated with [Form] & [FormKey].
class CheckboxFormField extends StatefulWidget {
  final bool initialValue;
  final String title;
  final FormFieldValidator<bool>? validator;
  final void Function(bool value)? onChanged;

  const CheckboxFormField({
    this.initialValue = false,
    required this.title,
    this.validator,
    this.onChanged,
    super.key,
  });

  @override
  State<CheckboxFormField> createState() => _CheckboxFormFieldState();
}

class _CheckboxFormFieldState extends State<CheckboxFormField>
    implements ValidatableFormField {
  late bool _value;
  String? _errorText;
  FormState? _attachedForm;

  @override
  void initState() {
    super.initState();
    _value = component.initialValue;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final form = Form.maybeOf(context);
    if (form != _attachedForm) {
      _attachedForm?.unregister(this);
      _attachedForm = form;
      _attachedForm?.register(this);
    }
  }

  @override
  void dispose() {
    _attachedForm?.unregister(this);
    super.dispose();
  }

  @override
  bool validate() {
    final err = component.validator?.call(_value);
    setState(() => _errorText = err);
    return err == null;
  }

  @override
  void reset() {
    setState(() {
      _value = component.initialValue;
      _errorText = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      gap: 6.px,
      children: [
        Checkbox(
          value: _value,
          label: component.title,
          onChanged: (next) {
            final v = next ?? false;
            setState(() {
              _value = v;
              if (_errorText != null) {
                _errorText = component.validator?.call(v);
              }
            });
            component.onChanged?.call(v);
          },
        ),
        if (_errorText != null)
          Text(
            _errorText!,
            fontSize: 12.px,
            fontWeight: dom.FontWeight.w600,
            color: const dom.Color('#DC2626'),
          ),
      ],
    );
  }
}
