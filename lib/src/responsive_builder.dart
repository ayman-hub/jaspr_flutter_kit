import 'dart:js_interop';

import 'package:jaspr/jaspr.dart';
import 'package:web/web.dart' as web;

/// Viewport breakpoint categories used by [ResponsiveBuilder] and [ResponsiveValue].
enum DeviceType {
  mobile,
  tablet,
  desktop;

  bool get isMobile => this == DeviceType.mobile;
  bool get isTablet => this == DeviceType.tablet;
  bool get isDesktop => this == DeviceType.desktop;
  bool get isCompact => this != DeviceType.desktop;
}

/// Holds per-breakpoint values, similar to responsive helper utilities in Flutter.
class ResponsiveValue<T> {
  final T mobile;
  final T? tablet;
  final T desktop;

  const ResponsiveValue({
    required this.mobile,
    this.tablet,
    required this.desktop,
  });

  T resolve(DeviceType device) => switch (device) {
        DeviceType.mobile => mobile,
        DeviceType.tablet => tablet ?? desktop,
        DeviceType.desktop => desktop,
      };
}

/// Dart-driven responsive builder.
///
/// Uses `window.matchMedia` so it ONLY triggers a rebuild when crossing the
/// mobile/tablet/desktop breakpoint, avoiding unnecessary rebuilds on every pixel.
class ResponsiveBuilder extends StatefulComponent {
  final Component Function(BuildContext context, DeviceType device) builder;

  const ResponsiveBuilder({
    required this.builder,
    super.key,
  });

  @override
  State<ResponsiveBuilder> createState() => _ResponsiveBuilderState();
}

class _ResponsiveBuilderState extends State<ResponsiveBuilder> {
  late DeviceType _device;
  web.MediaQueryList? _mobileQuery;
  web.MediaQueryList? _tabletQuery;
  JSFunction? _listener;

  @override
  void initState() {
    super.initState();
    _mobileQuery = web.window.matchMedia('(max-width: 767px)');
    _tabletQuery = web.window.matchMedia('(max-width: 1023px)');
    _device = _computeDevice();

    _listener = ((web.Event _) {
      final next = _computeDevice();
      if (next != _device) {
        setState(() => _device = next);
      }
    }).toJS;

    _mobileQuery?.addEventListener('change', _listener);
    _tabletQuery?.addEventListener('change', _listener);
  }

  DeviceType _computeDevice() {
    if (_mobileQuery?.matches ?? false) return DeviceType.mobile;
    if (_tabletQuery?.matches ?? false) return DeviceType.tablet;
    return DeviceType.desktop;
  }

  @override
  void dispose() {
    if (_listener != null) {
      _mobileQuery?.removeEventListener('change', _listener);
      _tabletQuery?.removeEventListener('change', _listener);
    }
    super.dispose();
  }

  @override
  Component build(BuildContext context) {
    return component.builder(context, _device);
  }
}
