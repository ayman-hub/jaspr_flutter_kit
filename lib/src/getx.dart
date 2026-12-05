import 'dart:js_interop';

import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/jaspr.dart';
import 'package:web/web.dart' as web;

import 'snackbar.dart';
import 'widget_aliases.dart';

/// Base controller class similar to Flutter's `GetxController`, supporting
/// both reactive (`Rx`) state and manual `GetBuilder` + `update([ids])`.
abstract class GetxController {
  bool _initialized = false;
  final Set<VoidCallback> _listeners = {};
  final Map<Object, Set<VoidCallback>> _idListeners = {};

  /// Called immediately when registered with `Get.put` or `Get.find` (lazy).
  void onInit() {}

  /// Called when the controller is removed via `Get.delete`.
  void onClose() {
    _listeners.clear();
    _idListeners.clear();
  }

  void addUpdateListener(VoidCallback listener) {
    _listeners.add(listener);
  }

  void removeUpdateListener(VoidCallback listener) {
    _listeners.remove(listener);
  }

  void addIdListener(Object id, VoidCallback listener) {
    _idListeners.putIfAbsent(id, () => {}).add(listener);
  }

  void removeIdListener(Object id, VoidCallback listener) {
    final set = _idListeners[id];
    if (set == null) return;
    set.remove(listener);
    if (set.isEmpty) {
      _idListeners.remove(id);
    }
  }

  /// Rebuilds [GetBuilder] listeners. Pass [ids] to update only matching builders.
  void update([List<Object>? ids, bool condition = true]) {
    if (!condition) return;
    if (ids == null) {
      for (final listener in _listeners.toList()) {
        listener();
      }
      for (final group in _idListeners.values.toList()) {
        for (final listener in group.toList()) {
          listener();
        }
      }
      return;
    }

    for (final id in ids) {
      final group = _idListeners[id];
      if (group != null) {
        for (final listener in group.toList()) {
          listener();
        }
      }
    }
  }
}

class _RxTracker {
  static final List<Set<Listenable>> _stack = [];

  static void record(Listenable listenable) {
    if (_stack.isNotEmpty) {
      _stack.last.add(listenable);
    }
  }

  static (T, Set<Listenable>) track<T>(T Function() fn) {
    final collected = <Listenable>{};
    _stack.add(collected);
    try {
      return (fn(), collected);
    } finally {
      _stack.removeLast();
    }
  }
}

/// Reactive observable value backed by Jaspr's [ValueNotifier].
class Rx<T> extends ValueNotifier<T> {
  Rx(super.initial);

  @override
  T get value {
    _RxTracker.record(this);
    return super.value;
  }

  /// Convenience call-syntax getter/setter like GetX (`count()` / `count(5)`).
  T call([T? newValue]) {
    if (newValue != null) {
      value = newValue;
    }
    return value;
  }

  /// Forces listeners to rebuild even if mutating an object in-place.
  void refresh() => notifyListeners();
}

/// Reactive list observable similar to GetX's `RxList<T>`.
class RxList<T> extends ChangeNotifier {
  final List<T> _items;

  RxList([List<T>? initial]) : _items = List<T>.from(initial ?? const []);

  List<T> get value {
    _RxTracker.record(this);
    return List.unmodifiable(_items);
  }

  int get length => value.length;
  bool get isEmpty => value.isEmpty;
  bool get isNotEmpty => value.isNotEmpty;

  T operator [](int index) => value[index];

  void assignAll(Iterable<T> items) {
    _items
      ..clear()
      ..addAll(items);
    notifyListeners();
  }

  void add(T item) {
    _items.add(item);
    notifyListeners();
  }

  void removeAt(int index) {
    _items.removeAt(index);
    notifyListeners();
  }

  void clear() {
    _items.clear();
    notifyListeners();
  }
}

typedef RxBool = Rx<bool>;
typedef RxInt = Rx<int>;
typedef RxDouble = Rx<double>;
typedef RxString = Rx<String>;

extension RxPrimitiveExt<T> on T {
  Rx<T> get obs => Rx<T>(this);
}

extension RxListExt<T> on List<T> {
  RxList<T> get obs => RxList<T>(this);
}

/// Automatically rebuilds whenever any [Rx] read inside [builder] changes.
class Obx extends StatefulWidget {
  final Widget Function() builder;

  const Obx(this.builder, {super.key});

  @override
  State<Obx> createState() => _ObxState();
}

class _ObxState extends State<Obx> {
  Set<Listenable> _subscriptions = {};

  void _onChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _syncSubscriptions(Set<Listenable> next) {
    for (final old in _subscriptions) {
      if (!next.contains(old)) {
        old.removeListener(_onChanged);
      }
    }
    for (final item in next) {
      if (!_subscriptions.contains(item)) {
        item.addListener(_onChanged);
      }
    }
    _subscriptions = next;
  }

  @override
  void dispose() {
    for (final item in _subscriptions) {
      item.removeListener(_onChanged);
    }
    _subscriptions.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (built, used) = _RxTracker.track(component.builder);
    _syncSubscriptions(used);
    return built;
  }
}

/// Rebuilds when [GetxController.update] is called, optionally filtered by [id].
class GetBuilder<T extends GetxController> extends StatefulWidget {
  final T? init;
  final Object? id;
  final bool global;
  final bool autoRemove;
  final void Function(GetBuilderState<T> state)? initState;
  final void Function(GetBuilderState<T> state)? dispose;
  final Widget Function(T controller) builder;

  const GetBuilder({
    this.init,
    this.id,
    this.global = true,
    this.autoRemove = false,
    this.initState,
    this.dispose,
    required this.builder,
    super.key,
  });

  @override
  State<GetBuilder<T>> createState() => GetBuilderState<T>();
}

class GetBuilderState<T extends GetxController> extends State<GetBuilder<T>> {
  late T controller;
  bool _ownsLocalController = false;

  @override
  void initState() {
    super.initState();
    _resolveController();
    _attachListener(component.id);
    component.initState?.call(this);
  }

  void _resolveController() {
    if (!component.global) {
      final local = component.init;
      if (local == null) {
        throw StateError(
          'GetBuilder<$T>(global: false) requires an `init` controller.',
        );
      }
      controller = local;
      _ownsLocalController = true;
      if (!controller._initialized) {
        controller._initialized = true;
        controller.onInit();
      }
      return;
    }

    if (Get.isRegistered<T>()) {
      controller = Get.find<T>();
    } else if (component.init != null) {
      controller = Get.put<T>(component.init!);
    } else {
      controller = Get.find<T>();
    }
  }

  void _attachListener(Object? id) {
    if (id != null) {
      controller.addIdListener(id, _handleUpdate);
    } else {
      controller.addUpdateListener(_handleUpdate);
    }
  }

  void _detachListener(Object? id) {
    if (id != null) {
      controller.removeIdListener(id, _handleUpdate);
    } else {
      controller.removeUpdateListener(_handleUpdate);
    }
  }

  void _handleUpdate() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void didUpdateComponent(GetBuilder<T> oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (oldComponent.id != component.id) {
      _detachListener(oldComponent.id);
      _attachListener(component.id);
    }
  }

  @override
  void dispose() {
    component.dispose?.call(this);
    _detachListener(component.id);
    if (_ownsLocalController) {
      controller.onClose();
    } else if (component.autoRemove) {
      Get.delete<T>();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => component.builder(controller);
}

/// Represents a language/region pair, analogous to Flutter's `Locale`.
class Locale {
  final String languageCode;
  final String? countryCode;

  const Locale(this.languageCode, [this.countryCode]);

  String get fullTag =>
      countryCode != null ? '${languageCode}_$countryCode' : languageCode;

  bool get isRtl =>
      languageCode == 'ar' ||
      languageCode == 'he' ||
      languageCode == 'fa' ||
      languageCode == 'ur';

  @override
  bool operator ==(Object other) =>
      other is Locale &&
      other.languageCode == languageCode &&
      other.countryCode == countryCode;

  @override
  int get hashCode => Object.hash(languageCode, countryCode);
}

/// Base class for GetX translation dictionaries, matching Flutter's `Translations`.
abstract class Translations {
  Map<String, Map<String, String>> get keys;
}

/// Adds `.tr` and `.trParams(...)` directly on any [String], just like GetX.
extension TransExt on String {
  String get tr => Get._translate(this);

  String trParams(Map<String, String> params) {
    var result = tr;
    params.forEach((key, value) {
      result = result.replaceAll('@$key', value);
    });
    return result;
  }
}

/// Route definition for [GetMaterialApp], analogous to GetX's `GetPage`.
class GetPage {
  final String name;
  final Widget Function() page;
  final void Function()? binding;
  final String? title;

  const GetPage({
    required this.name,
    required this.page,
    this.binding,
    this.title,
  });
}

class _RouteEntry {
  final String name;
  final dynamic arguments;
  final Map<String, String> parameters;

  const _RouteEntry({
    required this.name,
    this.arguments,
    this.parameters = const {},
  });

  String get fullPath {
    if (parameters.isEmpty) return name;
    final query = Uri(queryParameters: parameters).query;
    return '$name?$query';
  }
}

/// Lightweight GetX-inspired Dependency Injection + Reactive State + Routing hub.
class Get {
  static final Map<Type, Object> _instances = {};
  static final Map<Type, Object Function()> _lazyBuilders = {};

  static final Map<String, GetPage> _pages = {};
  static GetPage? _unknownRoute;
  static String _defaultTitle = 'Jaspr GetX App';

  static final List<_RouteEntry> _history = [const _RouteEntry(name: '/')];
  static final RxString currentRoute = '/'.obs;
  static bool _ignoreNextHashChange = false;

  // --- Localization ---

  static final Rx<Locale> locale = const Locale('ar', 'EG').obs;
  static Locale fallbackLocale = const Locale('en', 'US');
  static Translations? translations;
  static const String _localeStorageKey = 'fk_locale';

  static void _configureLocalization({
    Translations? translations,
    Locale? initialLocale,
    Locale? fallbackLocale,
  }) {
    if (translations != null) Get.translations = translations;
    if (fallbackLocale != null) Get.fallbackLocale = fallbackLocale;

    final saved = web.window.localStorage.getItem(_localeStorageKey);
    final resolved = (saved != null && saved.isNotEmpty)
        ? _parseLocaleTag(saved)
        : (initialLocale ?? locale.value);

    _applyDomLocale(resolved);
    locale.value = resolved;
  }

  /// Updates the active [Locale], persists it to `localStorage`, flips `<html dir>`,
  /// and triggers reactive rebuilds for all `.tr` strings.
  static void updateLocale(Locale newLocale) {
    _applyDomLocale(newLocale);
    web.window.localStorage.setItem(_localeStorageKey, newLocale.fullTag);
    locale.value = newLocale;
  }

  static void _applyDomLocale(Locale loc) {
    final htmlEl = web.document.documentElement;
    if (htmlEl != null) {
      htmlEl.setAttribute('lang', loc.languageCode);
      htmlEl.setAttribute('dir', loc.isRtl ? 'rtl' : 'ltr');
    }
  }

  static Locale _parseLocaleTag(String tag) {
    final parts = tag.split(RegExp(r'[_-]'));
    if (parts.length >= 2 && parts[1].isNotEmpty) {
      return Locale(parts[0], parts[1]);
    }
    return Locale(parts[0]);
  }

  static String _translate(String key) {
    final map = translations?.keys;
    if (map == null) return key;

    final loc = locale.value;
    return map[loc.fullTag]?[key] ??
        map[loc.languageCode]?[key] ??
        map[fallbackLocale.fullTag]?[key] ??
        map[fallbackLocale.languageCode]?[key] ??
        key;
  }

  // --- Dependency Injection ---

  static T put<T extends Object>(T instance, {bool permanent = false}) {
    _instances[T] = instance;
    if (instance is GetxController && !instance._initialized) {
      instance._initialized = true;
      instance.onInit();
    }
    return instance;
  }

  static void lazyPut<T extends Object>(T Function() builder) {
    _lazyBuilders[T] = builder;
  }

  static bool isRegistered<T extends Object>() =>
      _instances.containsKey(T) || _lazyBuilders.containsKey(T);

  static T find<T extends Object>() {
    final existing = _instances[T];
    if (existing != null) return existing as T;

    final builder = _lazyBuilders.remove(T);
    if (builder != null) {
      return put<T>(builder() as T);
    }
    throw StateError(
      'Get.find<$T>() failed: register it first with Get.put or Get.lazyPut.',
    );
  }

  static void delete<T extends Object>() {
    _lazyBuilders.remove(T);
    final removed = _instances.remove(T);
    if (removed is GetxController) {
      removed.onClose();
    }
  }

  // --- Routing ---

  static dynamic get arguments => _history.last.arguments;
  static Map<String, String> get parameters => _history.last.parameters;
  static bool get canPop => _history.length > 1;

  static void _configureRouting({
    required List<GetPage> pages,
    required String initialRoute,
    GetPage? unknownRoute,
    String? title,
  }) {
    _pages
      ..clear()
      ..addEntries(pages.map((p) => MapEntry(_normalizePath(p.name), p)));
    _unknownRoute = unknownRoute;
    if (title != null) _defaultTitle = title;

    final hashRoute = _parseCurrentHash();
    final startEntry = hashRoute ?? _parseRouteUri(initialRoute, null, null);
    _history
      ..clear()
      ..add(startEntry);
    _activateRoute(startEntry, updateHash: hashRoute == null, replace: true);
  }

  /// Navigates to a named route and pushes it onto the history stack.
  static void toNamed(
    String routeName, {
    dynamic arguments,
    Map<String, String>? parameters,
  }) {
    final entry = _parseRouteUri(routeName, arguments, parameters);
    _history.add(entry);
    _activateRoute(entry, updateHash: true, replace: false);
  }

  /// Replaces the current route with [routeName].
  static void offNamed(
    String routeName, {
    dynamic arguments,
    Map<String, String>? parameters,
  }) {
    final entry = _parseRouteUri(routeName, arguments, parameters);
    if (_history.isNotEmpty) {
      _history.removeLast();
    }
    _history.add(entry);
    _activateRoute(entry, updateHash: true, replace: true);
  }

  /// Clears the navigation stack and navigates to [routeName].
  static void offAllNamed(
    String routeName, {
    dynamic arguments,
    Map<String, String>? parameters,
  }) {
    final entry = _parseRouteUri(routeName, arguments, parameters);
    _history
      ..clear()
      ..add(entry);
    _activateRoute(entry, updateHash: true, replace: true);
  }

  /// Navigates back if possible, falling back to [fallbackRoute] (default `'/'`).
  static void back({String fallbackRoute = '/'}) {
    if (_history.length > 1) {
      _history.removeLast();
      _activateRoute(_history.last, updateHash: true, replace: true);
    } else {
      offAllNamed(fallbackRoute);
    }
  }

  static void _handleBrowserHashChange() {
    if (_ignoreNextHashChange) {
      _ignoreNextHashChange = false;
      return;
    }
    final parsed = _parseCurrentHash();
    if (parsed == null) return;

    if (_history.length > 1 &&
        _history[_history.length - 2].fullPath == parsed.fullPath) {
      _history.removeLast();
    } else if (_history.last.fullPath != parsed.fullPath) {
      _history.add(parsed);
    }
    _activateRoute(_history.last, updateHash: false, replace: false);
  }

  static void _activateRoute(
    _RouteEntry entry, {
    required bool updateHash,
    required bool replace,
  }) {
    final page = _pages[entry.name] ?? _unknownRoute;
    page?.binding?.call();

    final pageTitle = page?.title;
    web.document.title =
        pageTitle != null ? '$pageTitle | $_defaultTitle' : _defaultTitle;

    if (updateHash) {
      final targetHash = '#${entry.fullPath}';
      if (web.window.location.hash != targetHash) {
        if (replace) {
          web.window.history.replaceState(null, '', targetHash);
        } else {
          _ignoreNextHashChange = true;
          web.window.location.hash = targetHash;
        }
      }
    }

    currentRoute.value = entry.name;
    web.window.scrollTo(0.toJS, 0);
  }

  static _RouteEntry? _parseCurrentHash() {
    final raw = web.window.location.hash;
    if (raw.isEmpty || raw == '#') return null;
    final cleaned = raw.startsWith('#') ? raw.substring(1) : raw;
    if (cleaned.isEmpty) return null;
    return _parseRouteUri(cleaned, null, null);
  }

  static _RouteEntry _parseRouteUri(
    String raw,
    dynamic arguments,
    Map<String, String>? extraParams,
  ) {
    final uri = Uri.parse(raw);
    final name = _normalizePath(uri.path);
    final mergedParams = <String, String>{
      ...uri.queryParameters,
      ...?extraParams,
    };
    return _RouteEntry(
      name: name,
      arguments: arguments,
      parameters: mergedParams,
    );
  }

  static String _normalizePath(String path) {
    if (path.isEmpty) return '/';
    return path.startsWith('/') ? path : '/$path';
  }

  static Widget _buildActivePage() {
    final name = currentRoute.value;
    final page = _pages[name] ?? _unknownRoute;
    if (page != null) {
      return page.page();
    }
    return dom.div([Component.text('Route not found: $name')]);
  }

  // --- Snackbar / Toast ---

  /// Displays a floating GetX snackbar notification without needing `BuildContext`.
  static void snackbar(
    String title,
    String message, {
    SnackbarType type = SnackbarType.info,
    SnackPosition snackPosition = SnackPosition.top,
    Duration duration = const Duration(seconds: 3),
    dom.Color? backgroundColor,
    dom.Color? colorText,
    String? actionLabel,
    void Function()? onAction,
  }) {
    SnackbarController.show(
      title: title,
      message: message,
      type: type,
      snackPosition: snackPosition,
      duration: duration,
      backgroundColor: backgroundColor,
      colorText: colorText,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  static void showSuccess(
    String message, {
    String title = 'تم بنجاح',
    SnackPosition snackPosition = SnackPosition.top,
    String? actionLabel,
    void Function()? onAction,
  }) {
    snackbar(
      title,
      message,
      type: SnackbarType.success,
      snackPosition: snackPosition,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  static void showError(
    String message, {
    String title = 'خطأ',
    SnackPosition snackPosition = SnackPosition.top,
    String? actionLabel,
    void Function()? onAction,
  }) {
    snackbar(
      title,
      message,
      type: SnackbarType.error,
      snackPosition: snackPosition,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  static void showWarning(
    String message, {
    String title = 'تنبيه',
    SnackPosition snackPosition = SnackPosition.top,
    String? actionLabel,
    void Function()? onAction,
  }) {
    snackbar(
      title,
      message,
      type: SnackbarType.warning,
      snackPosition: snackPosition,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  static void showInfo(
    String message, {
    String title = 'معلومة',
    SnackPosition snackPosition = SnackPosition.top,
    String? actionLabel,
    void Function()? onAction,
  }) {
    snackbar(
      title,
      message,
      type: SnackbarType.info,
      snackPosition: snackPosition,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }
}

/// Root application widget that wires GetX named routing + localization with browser history.
class GetMaterialApp extends StatefulWidget {
  final String title;
  final String initialRoute;
  final List<GetPage> getPages;
  final GetPage? unknownRoute;
  final Translations? translations;
  final Locale? locale;
  final Locale? fallbackLocale;
  final Widget Function(BuildContext context, Widget child)? builder;

  const GetMaterialApp({
    this.title = 'Jaspr GetX App',
    this.initialRoute = '/',
    required this.getPages,
    this.unknownRoute,
    this.translations,
    this.locale,
    this.fallbackLocale,
    this.builder,
    super.key,
  });

  @override
  State<GetMaterialApp> createState() => _GetMaterialAppState();
}

class _GetMaterialAppState extends State<GetMaterialApp> {
  JSFunction? _hashListener;

  @override
  void initState() {
    super.initState();
    Get._configureLocalization(
      translations: component.translations,
      initialLocale: component.locale,
      fallbackLocale: component.fallbackLocale,
    );
    Get._configureRouting(
      pages: component.getPages,
      initialRoute: component.initialRoute,
      unknownRoute: component.unknownRoute,
      title: component.title,
    );

    _hashListener = ((web.Event _) => Get._handleBrowserHashChange()).toJS;
    web.window.addEventListener('hashchange', _hashListener);
  }

  @override
  void dispose() {
    if (_hashListener != null) {
      web.window.removeEventListener('hashchange', _hashListener);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final _ = Get.locale.value;
      final pageWidget = Get._buildActivePage();
      final content = component.builder != null
          ? component.builder!(context, pageWidget)
          : pageWidget;
      return Component.fragment([
        content,
        const GetSnackbarOverlay(),
      ]);
    });
  }
}
