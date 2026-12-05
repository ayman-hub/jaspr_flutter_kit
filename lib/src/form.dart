import 'dart:js_interop';

import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/jaspr.dart' hide Text;
import 'package:web/web.dart' as web;

import 'focus.dart';
import 'layout.dart';
import 'widget_aliases.dart';

/// Signature for validating a form field value.
typedef FormFieldValidator<T> = String? Function(T? value);

/// Contract implemented by form fields so [FormState] can validate/reset them uniformly.
abstract interface class ValidatableFormField {
  bool validate();
  void reset();
}

/// Controls the text of a [TextFormField], backed by Jaspr's [ValueNotifier].
class TextEditingController extends ValueNotifier<String> {
  TextEditingController([super.initial = '']);

  String get text => value;
  set text(String newText) => value = newText;

  void clear() => value = '';
}

/// Holds a reference to [FormState] for calling `validate()` / `reset()`.
class FormKey {
  FormState? _state;

  FormState? get currentState => _state;

  void _attach(FormState state) => _state = state;

  void _detach(FormState state) {
    if (_state == state) _state = null;
  }
}

/// Common reusable form field validators.
class Validators {
  static FormFieldValidator<String> required([String message = 'هذا الحقل مطلوب']) {
    return (v) => (v == null || v.trim().isEmpty) ? message : null;
  }

  static FormFieldValidator<T> requiredValue<T>([
    String message = 'يرجى اختيار قيمة',
  ]) {
    return (v) => v == null ? message : null;
  }

  static FormFieldValidator<String> email([
    String message = 'صيغة البريد الإلكتروني غير صحيحة',
  ]) {
    final regex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    return (v) {
      if (v == null || v.trim().isEmpty) return 'البريد الإلكتروني مطلوب';
      if (!regex.hasMatch(v.trim())) return message;
      return null;
    };
  }

  static FormFieldValidator<String> minLength(
    int min, [
    String? message,
  ]) {
    return (v) {
      if (v == null || v.length < min) {
        return message ?? 'يجب أن يكون $min أحرف على الأقل';
      }
      return null;
    };
  }
}

class _FormScope extends InheritedComponent {
  final FormState formState;

  const _FormScope({
    required this.formState,
    required super.child,
  });

  @override
  bool updateShouldNotify(_FormScope oldComponent) =>
      formState != oldComponent.formState;
}

/// Groups and validates descendant form fields, like Flutter's `Form`.
class Form extends StatefulWidget {
  final FormKey? formKey;
  final void Function()? onSubmit;
  final Widget child;

  const Form({
    this.formKey,
    this.onSubmit,
    required this.child,
    super.key,
  });

  static FormState? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedComponentOfExactType<_FormScope>()
        ?.formState;
  }

  @override
  State<Form> createState() => FormState();
}

class FormState extends State<Form> {
  final Set<ValidatableFormField> _fields = {};

  @override
  void initState() {
    super.initState();
    component.formKey?._attach(this);
  }

  @override
  void didUpdateComponent(Form oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (oldComponent.formKey != component.formKey) {
      oldComponent.formKey?._detach(this);
      component.formKey?._attach(this);
    }
  }

  @override
  void dispose() {
    component.formKey?._detach(this);
    _fields.clear();
    super.dispose();
  }

  void register(ValidatableFormField field) => _fields.add(field);
  void unregister(ValidatableFormField field) => _fields.remove(field);

  /// Validates every registered field and returns `true` if all pass.
  bool validate() {
    var allValid = true;
    for (final field in _fields.toList()) {
      if (!field.validate()) {
        allValid = false;
      }
    }
    return allValid;
  }

  /// Resets all registered fields and clears validation errors.
  void reset() {
    for (final field in _fields.toList()) {
      field.reset();
    }
  }

  @override
  Widget build(BuildContext context) {
    return _FormScope(
      formState: this,
      child: dom.form(
        attributes: const {'novalidate': ''},
        events: {
          'submit': (event) {
            event.preventDefault();
            component.onSubmit?.call();
          },
        },
        [component.child],
      ),
    );
  }
}

/// Flutter-style validated text input wrapping HTML `<input>` with [FocusNode] support.
class TextFormField extends StatefulWidget {
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String initialValue;
  final String? label;
  final String? hint;
  final FormFieldValidator<String>? validator;
  final bool obscureText;
  final dom.InputType? inputType;
  final bool autovalidate;
  final bool autofocus;
  final bool enabled;
  final void Function(String value)? onChanged;
  final void Function(String value)? onFieldSubmitted;

  const TextFormField({
    this.controller,
    this.focusNode,
    this.initialValue = '',
    this.label,
    this.hint,
    this.validator,
    this.obscureText = false,
    this.inputType,
    this.autovalidate = false,
    this.autofocus = false,
    this.enabled = true,
    this.onChanged,
    this.onFieldSubmitted,
    super.key,
  });

  @override
  State<TextFormField> createState() => _TextFormFieldState();
}

class _TextFormFieldState extends State<TextFormField>
    implements ValidatableFormField {
  late String _value;
  String? _errorText;
  bool _isFocused = false;
  FormState? _attachedForm;

  @override
  void initState() {
    super.initState();
    _value = component.controller?.text ?? component.initialValue;
    component.controller?.addListener(_onControllerChanged);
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
  void didUpdateComponent(TextFormField oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (oldComponent.controller != component.controller) {
      oldComponent.controller?.removeListener(_onControllerChanged);
      component.controller?.addListener(_onControllerChanged);
      _value = component.controller?.text ?? component.initialValue;
    }
  }

  void _onControllerChanged() {
    final next = component.controller?.text ?? '';
    if (next != _value) {
      setState(() {
        _value = next;
        if (component.autovalidate) {
          _errorText = component.validator?.call(_value);
        }
      });
    }
  }

  @override
  void dispose() {
    component.controller?.removeListener(_onControllerChanged);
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
    component.controller?.text = component.initialValue;
    setState(() {
      _value = component.initialValue;
      _errorText = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasError = _errorText != null;
    final resolvedType = component.obscureText
        ? dom.InputType.password
        : (component.inputType ?? dom.InputType.text);

    final borderColor = hasError
        ? const dom.Color('#EF4444')
        : (_isFocused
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
        dom.input<String>(
          id: component.focusNode?.domId,
          type: resolvedType,
          value: _value,
          disabled: !component.enabled,
          attributes: {
            if (component.hint != null) 'placeholder': component.hint!,
            if (component.autofocus) 'autofocus': '',
          },
          events: {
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
            'keydown': (e) {
              if (e.isA<web.KeyboardEvent>() &&
                  (e as web.KeyboardEvent).key == 'Enter') {
                component.onFieldSubmitted?.call(_value);
              }
            },
          },
          onInput: (val) {
            _value = val;
            if (component.controller != null &&
                component.controller!.text != val) {
              component.controller!.text = val;
            }
            if (component.autovalidate || hasError) {
              setState(() => _errorText = component.validator?.call(val));
            }
            component.onChanged?.call(val);
          },
          styles: dom.Styles(
            width: 100.percent,
            padding: dom.Padding.symmetric(horizontal: 14.px, vertical: 11.px),
            boxSizing: .borderBox,
            border: dom.Border.all(width: 1.5.px, color: borderColor),
            radius: dom.BorderRadius.all(dom.Radius.circular(10.px)),
            outline: const dom.Outline(style: .none),
            shadow: _isFocused
                ? dom.BoxShadow(
                    offsetX: dom.Unit.zero,
                    offsetY: dom.Unit.zero,
                    spread: 3.px,
                    color: hasError
                        ? const dom.Color('#EF444429')
                        : const dom.Color('#2563EB29'),
                  )
                : null,
            fontSize: 14.px,
            color: const dom.Color('#0F172A'),
            backgroundColor: component.enabled
                ? dom.Colors.white
                : const dom.Color('#F1F5F9'),
            transition: const dom.Transition(
              'border-color, box-shadow',
              duration: Duration(milliseconds: 160),
            ),
          ),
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
}
