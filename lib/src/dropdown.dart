import 'dart:js_interop';

import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/jaspr.dart' hide Text;
import 'package:web/web.dart' as web;

import 'focus.dart';
import 'form.dart';
import 'layout.dart';
import 'widget_aliases.dart';

/// Item inside a [DropdownButtonFormField].
class DropdownMenuItem<T> {
  final T value;
  final String label;
  final String? subtitle;

  const DropdownMenuItem({
    required this.value,
    required this.label,
    this.subtitle,
  });
}

/// Flutter-style custom dropdown field with Form validation, FocusNode support,
/// click-outside & Escape closing, and animated menu overlay.
class DropdownButtonFormField<T> extends StatefulWidget {
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final String? label;
  final String hint;
  final FocusNode? focusNode;
  final FormFieldValidator<T>? validator;
  final void Function(T? value)? onChanged;

  const DropdownButtonFormField({
    required this.items,
    this.value,
    this.label,
    this.hint = 'اختر من القائمة...',
    this.focusNode,
    this.validator,
    this.onChanged,
    super.key,
  });

  @override
  State<DropdownButtonFormField<T>> createState() =>
      _DropdownButtonFormFieldState<T>();
}

class _DropdownButtonFormFieldState<T>
    extends State<DropdownButtonFormField<T>>
    implements ValidatableFormField {
  T? _selected;
  bool _isOpen = false;
  bool _isFocused = false;
  String? _errorText;
  FormState? _attachedForm;
  JSFunction? _docClickListener;
  JSFunction? _keyListener;

  @override
  void initState() {
    super.initState();
    _selected = component.value;

    _docClickListener = ((web.Event _) {
      if (_isOpen && mounted) {
        setState(() => _isOpen = false);
      }
    }).toJS;
    web.document.addEventListener('click', _docClickListener);

    _keyListener = ((web.KeyboardEvent e) {
      if (_isOpen && e.key == 'Escape' && mounted) {
        setState(() => _isOpen = false);
      }
    }).toJS;
    web.window.addEventListener('keydown', _keyListener);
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
  void didUpdateComponent(DropdownButtonFormField<T> oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (oldComponent.value != component.value) {
      _selected = component.value;
    }
  }

  @override
  void dispose() {
    if (_docClickListener != null) {
      web.document.removeEventListener('click', _docClickListener);
    }
    if (_keyListener != null) {
      web.window.removeEventListener('keydown', _keyListener);
    }
    _attachedForm?.unregister(this);
    super.dispose();
  }

  @override
  bool validate() {
    final err = component.validator?.call(_selected);
    setState(() => _errorText = err);
    return err == null;
  }

  @override
  void reset() {
    setState(() {
      _selected = component.value;
      _errorText = null;
      _isOpen = false;
    });
    component.onChanged?.call(_selected);
  }

  DropdownMenuItem<T>? _findSelected() {
    for (final item in component.items) {
      if (item.value == _selected) return item;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final currentItem = _findSelected();
    final hasError = _errorText != null;
    final borderColor = hasError
        ? const dom.Color('#EF4444')
        : ((_isOpen || _isFocused)
            ? const dom.Color('#2563EB')
            : const dom.Color('#CBD5E1'));

    return Column(
      gap: 6.px,
      children: [
        if (component.label != null)
          Text(
            component.label!,
            fontSize: 13.px,
            fontWeight: dom.FontWeight.w700,
            color: const dom.Color('#1E293B'),
          ),
        dom.div(
          styles: const dom.Styles(position: dom.Position.relative(), width: dom.Unit.percent(100)),
          [
            dom.button(
              id: component.focusNode?.domId,
              type: dom.ButtonType.button,
              events: {
                'click': (e) {
                  e.stopPropagation();
                  setState(() => _isOpen = !_isOpen);
                },
                'focus': (e) {
                  if (!mounted) return;
                  final target = e.currentTarget;
                  if (target.isA<web.HTMLElement>()) {
                    component.focusNode?.attach(target as web.HTMLElement);
                  }
                  component.focusNode?.updateFocus(true);
                  if (!_isFocused) setState(() => _isFocused = true);
                },
                'blur': (_) {
                  component.focusNode?.updateFocus(false);
                  if (mounted && _isFocused) setState(() => _isFocused = false);
                },
              },
              styles: dom.Styles(
                display: .flex,
                width: 100.percent,
                padding: dom.Padding.symmetric(horizontal: 14.px, vertical: 11.px),
                boxSizing: .borderBox,
                justifyContent: .spaceBetween,
                alignItems: .center,
                backgroundColor: dom.Colors.white,
                border: dom.Border.all(width: 1.5.px, color: borderColor),
                radius: dom.BorderRadius.all(dom.Radius.circular(10.px)),
                outline: const dom.Outline(style: .none),
                cursor: dom.Cursor.pointer,
                fontSize: 14.px,
                color: currentItem != null
                    ? const dom.Color('#0F172A')
                    : const dom.Color('#94A3B8'),
                shadow: (_isOpen || _isFocused)
                    ? dom.BoxShadow(
                        offsetX: dom.Unit.zero,
                        offsetY: dom.Unit.zero,
                        spread: 3.px,
                        color: hasError
                            ? const dom.Color('#EF444429')
                            : const dom.Color('#2563EB29'),
                      )
                    : null,
                transition: const dom.Transition(
                  'border-color, box-shadow',
                  duration: Duration(milliseconds: 160),
                ),
              ),
              [
                Component.text(currentItem?.label ?? component.hint),
                dom.span(
                  styles: dom.Styles(
                    fontSize: 12.px,
                    color: const dom.Color('#64748B'),
                    transform: _isOpen
                        ? dom.Transform.rotate(const dom.Angle.deg(180))
                        : dom.Transform.none,
                    transition: const dom.Transition(
                      'transform',
                      duration: Duration(milliseconds: 160),
                    ),
                  ),
                  [const Component.text('▼')],
                ),
              ],
            ),
            dom.div(
              events: {'click': (e) => e.stopPropagation()},
              styles: dom.Styles(
                position: dom.Position.absolute(
                  top: 100.percent,
                  left: dom.Unit.zero,
                  right: dom.Unit.zero,
                ),
                zIndex: const dom.ZIndex(70),
                margin: dom.Margin.only(top: 6.px),
                padding: dom.Padding.all(6.px),
                boxSizing: .borderBox,
                backgroundColor: dom.Colors.white,
                border: dom.Border.all(
                  width: 1.px,
                  color: const dom.Color('#E2E8F0'),
                ),
                radius: dom.BorderRadius.all(dom.Radius.circular(12.px)),
                shadow: const dom.BoxShadow(
                  offsetX: dom.Unit.zero,
                  offsetY: dom.Unit.pixels(12),
                  blur: dom.Unit.pixels(28),
                  color: dom.Color('#0F172A1F'),
                ),
                pointerEvents: _isOpen ? .auto : .none,
                opacity: _isOpen ? 1.0 : 0.0,
                transform: _isOpen
                    ? dom.Transform.translate(y: dom.Unit.zero)
                    : dom.Transform.translate(y: (-6).px),
                transition: const dom.Transition(
                  'opacity, transform',
                  duration: Duration(milliseconds: 160),
                  curve: dom.Curve.easeOut,
                ),
              ),
              [
                Column(
                  gap: 4.px,
                  children: [
                    for (final item in component.items)
                      _menuOption(
                        item: item,
                        isSelected: item.value == _selected,
                        onSelect: () {
                          setState(() {
                            _selected = item.value;
                            _isOpen = false;
                            if (hasError) {
                              _errorText = component.validator?.call(_selected);
                            }
                          });
                          component.onChanged?.call(_selected);
                        },
                      ),
                  ],
                ),
              ],
            ),
          ],
        ),
        if (hasError)
          Text(
            _errorText!,
            fontSize: 12.px,
            fontWeight: dom.FontWeight.w600,
            color: const dom.Color('#DC2626'),
          ),
      ],
    );
  }

  Widget _menuOption({
    required DropdownMenuItem<T> item,
    required bool isSelected,
    required void Function() onSelect,
  }) {
    return Container(
      onTap: onSelect,
      padding: EdgeInsets.symmetric(horizontal: 10.px, vertical: 8.px),
      decoration: BoxDecoration(
        color: isSelected ? const dom.Color('#EFF6FF') : dom.Colors.transparent,
        borderRadius: dom.BorderRadius.all(dom.Radius.circular(8.px)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            gap: 2.px,
            children: [
              Text(
                item.label,
                fontSize: 13.px,
                fontWeight: isSelected ? dom.FontWeight.w700 : dom.FontWeight.w600,
                color: isSelected
                    ? const dom.Color('#1D4ED8')
                    : const dom.Color('#0F172A'),
              ),
              if (item.subtitle != null)
                Text(
                  item.subtitle!,
                  fontSize: 11.px,
                  color: const dom.Color('#64748B'),
                ),
            ],
          ),
          if (isSelected)
            const Text(
              '✓',
              fontSize: dom.Unit.pixels(13),
              fontWeight: dom.FontWeight.w800,
              color: dom.Color('#2563EB'),
            ),
        ],
      ),
    );
  }
}

/// Action entry inside a [PopupMenuButton].
class PopupMenuItem<T> {
  final T value;
  final String label;
  final String? badge;
  final bool isDanger;

  const PopupMenuItem({
    required this.value,
    required this.label,
    this.badge,
    this.isDanger = false,
  });
}

/// Action dropdown menu button, similar to Flutter's `PopupMenuButton`.
class PopupMenuButton<T> extends StatefulWidget {
  final List<PopupMenuItem<T>> items;
  final void Function(T value) onSelected;
  final Widget child;

  const PopupMenuButton({
    required this.items,
    required this.onSelected,
    required this.child,
    super.key,
  });

  @override
  State<PopupMenuButton<T>> createState() => _PopupMenuButtonState<T>();
}

class _PopupMenuButtonState<T> extends State<PopupMenuButton<T>> {
  bool _open = false;
  JSFunction? _docClickListener;

  @override
  void initState() {
    super.initState();
    _docClickListener = ((web.Event _) {
      if (_open && mounted) setState(() => _open = false);
    }).toJS;
    web.document.addEventListener('click', _docClickListener);
  }

  @override
  void dispose() {
    if (_docClickListener != null) {
      web.document.removeEventListener('click', _docClickListener);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return dom.div(
      styles: const dom.Styles(
        position: dom.Position.relative(),
        display: .inlineFlex,
      ),
      [
        dom.div(
          events: {
            'click': (e) {
              e.stopPropagation();
              setState(() => _open = !_open);
            },
          },
          styles: const dom.Styles(cursor: dom.Cursor.pointer),
          [component.child],
        ),
        dom.div(
          events: {'click': (e) => e.stopPropagation()},
          styles: dom.Styles(
            position: dom.Position.absolute(
              top: 100.percent,
              left: dom.Unit.zero,
            ),
            zIndex: const dom.ZIndex(75),
            minWidth: 190.px,
            margin: dom.Margin.only(top: 6.px),
            padding: dom.Padding.all(6.px),
            boxSizing: .borderBox,
            backgroundColor: dom.Colors.white,
            border: dom.Border.all(
              width: 1.px,
              color: const dom.Color('#E2E8F0'),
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
            transform: _open
                ? dom.Transform.translate(y: dom.Unit.zero)
                : dom.Transform.translate(y: (-6).px),
            transition: const dom.Transition(
              'opacity, transform',
              duration: Duration(milliseconds: 160),
              curve: dom.Curve.easeOut,
            ),
          ),
          [
            Column(
              gap: 4.px,
              children: [
                for (final item in component.items)
                  Container(
                    onTap: () {
                      setState(() => _open = false);
                      component.onSelected(item.value);
                    },
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.px,
                      vertical: 8.px,
                    ),
                    borderRadius: dom.BorderRadius.all(dom.Radius.circular(8.px)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      gap: 10.px,
                      children: [
                        Text(
                          item.label,
                          fontSize: 13.px,
                          fontWeight: dom.FontWeight.w600,
                          color: item.isDanger
                              ? const dom.Color('#DC2626')
                              : const dom.Color('#0F172A'),
                        ),
                        if (item.badge != null)
                          Text(
                            item.badge!,
                            fontSize: 11.px,
                            color: const dom.Color('#64748B'),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
