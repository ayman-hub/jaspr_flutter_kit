import 'dart:async';

import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/jaspr.dart' hide Text;

import 'getx.dart';
import 'layout.dart';
import 'widget_aliases.dart';

/// Semantic style presets for [Get.snackbar].
enum SnackbarType { success, error, warning, info }

/// Screen placement for snackbars.
enum SnackPosition { top, bottom }

class SnackbarEntry {
  final int id;
  final String title;
  final String message;
  final SnackbarType type;
  final SnackPosition position;
  final dom.Color? backgroundColor;
  final dom.Color? colorText;
  final String? actionLabel;
  final void Function()? onAction;

  const SnackbarEntry({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.position,
    this.backgroundColor,
    this.colorText,
    this.actionLabel,
    this.onAction,
  });
}

/// Manages active snackbars reactively so [Get.snackbar] works without `BuildContext`.
class SnackbarController {
  static int _nextId = 0;
  static final RxList<SnackbarEntry> _items = <SnackbarEntry>[].obs;
  static final Map<int, Timer> _timers = {};

  static List<SnackbarEntry> get items => _items.value;

  static void show({
    required String title,
    required String message,
    SnackbarType type = SnackbarType.info,
    SnackPosition snackPosition = SnackPosition.top,
    Duration duration = const Duration(seconds: 3),
    dom.Color? backgroundColor,
    dom.Color? colorText,
    String? actionLabel,
    void Function()? onAction,
  }) {
    final id = ++_nextId;
    final entry = SnackbarEntry(
      id: id,
      title: title,
      message: message,
      type: type,
      position: snackPosition,
      backgroundColor: backgroundColor,
      colorText: colorText,
      actionLabel: actionLabel,
      onAction: onAction,
    );

    _items.add(entry);
    _timers[id] = Timer(duration, () => dismiss(id));
  }

  static void dismiss(int id) {
    _timers.remove(id)?.cancel();
    final current = _items.value;
    final idx = current.indexWhere((e) => e.id == id);
    if (idx != -1) {
      _items.removeAt(idx);
    }
  }

  static void clearAll() {
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();
    _items.clear();
  }
}

/// Floating overlay mounted automatically by [GetMaterialApp] to render [Get.snackbar].
class GetSnackbarOverlay extends StatelessWidget {
  const GetSnackbarOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final all = SnackbarController.items;
      if (all.isEmpty) {
        return const Component.empty();
      }

      final topItems =
          all.where((e) => e.position == SnackPosition.top).toList();
      final bottomItems =
          all.where((e) => e.position == SnackPosition.bottom).toList();

      return Component.fragment([
        if (topItems.isNotEmpty)
          _stackContainer(items: topItems, isTop: true),
        if (bottomItems.isNotEmpty)
          _stackContainer(items: bottomItems, isTop: false),
      ]);
    });
  }

  Widget _stackContainer({
    required List<SnackbarEntry> items,
    required bool isTop,
  }) {
    return dom.div(
      styles: dom.Styles(
        position: isTop
            ? const dom.Position.fixed(
                top: dom.Unit.pixels(18),
                left: dom.Unit.percent(50),
              )
            : const dom.Position.fixed(
                bottom: dom.Unit.pixels(18),
                left: dom.Unit.percent(50),
              ),
        zIndex: const dom.ZIndex(2000),
        width: 92.percent,
        maxWidth: 440.px,
        transform: dom.Transform.translate(x: (-50).percent),
        pointerEvents: .none,
        display: .flex,
        flexDirection: .column,
        gap: dom.Gap.all(10.px),
      ),
      [
        for (final item in items) _snackbarCard(item),
      ],
    );
  }

  Widget _snackbarCard(SnackbarEntry item) {
    final (bg, border, iconBg, iconChar, fg) = switch (item.type) {
      SnackbarType.success => (
          const dom.Color('#052E16'),
          const dom.Color('#16A34A'),
          const dom.Color('#16A34A'),
          '✓',
          dom.Colors.white,
        ),
      SnackbarType.error => (
          const dom.Color('#450A0A'),
          const dom.Color('#DC2626'),
          const dom.Color('#DC2626'),
          '!',
          dom.Colors.white,
        ),
      SnackbarType.warning => (
          const dom.Color('#451A03'),
          const dom.Color('#D97706'),
          const dom.Color('#D97706'),
          '⚠',
          dom.Colors.white,
        ),
      SnackbarType.info => (
          const dom.Color('#0F172A'),
          const dom.Color('#2563EB'),
          const dom.Color('#2563EB'),
          'i',
          dom.Colors.white,
        ),
    };

    final resolvedBg = item.backgroundColor ?? bg;
    final resolvedFg = item.colorText ?? fg;

    return dom.div(
      attributes: const {'role': 'status', 'aria-live': 'polite'},
      styles: dom.Styles(
        pointerEvents: .auto,
        padding: dom.Padding.symmetric(horizontal: 14.px, vertical: 12.px),
        backgroundColor: resolvedBg,
        border: dom.Border.all(width: 1.5.px, color: border),
        radius: dom.BorderRadius.all(dom.Radius.circular(14.px)),
        shadow: const dom.BoxShadow(
          offsetX: dom.Unit.zero,
          offsetY: dom.Unit.pixels(12),
          blur: dom.Unit.pixels(30),
          color: dom.Color('#00000040'),
        ),
      ),
      [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          gap: 12.px,
          children: [
            Container(
              width: 28.px,
              height: 28.px,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: dom.BorderRadius.all(dom.Radius.circular(999.px)),
              ),
              child: Text(
                iconChar,
                fontSize: 13.px,
                fontWeight: dom.FontWeight.w800,
                color: dom.Colors.white,
              ),
            ),
            Expanded(
              child: Column(
                gap: 2.px,
                children: [
                  if (item.title.isNotEmpty)
                    Text(
                      item.title,
                      fontSize: 14.px,
                      fontWeight: dom.FontWeight.w800,
                      color: resolvedFg,
                    ),
                  if (item.message.isNotEmpty)
                    Text(
                      item.message,
                      fontSize: 13.px,
                      color: const dom.Color('#E2E8F0'),
                    ),
                ],
              ),
            ),
            if (item.actionLabel != null && item.onAction != null)
              Container(
                onTap: () {
                  item.onAction!();
                  SnackbarController.dismiss(item.id);
                },
                padding: EdgeInsets.symmetric(horizontal: 10.px, vertical: 5.px),
                decoration: BoxDecoration(
                  color: const dom.Color('#FFFFFF24'),
                  borderRadius: dom.BorderRadius.all(dom.Radius.circular(8.px)),
                ),
                child: Text(
                  item.actionLabel!,
                  fontSize: 12.px,
                  fontWeight: dom.FontWeight.w700,
                  color: resolvedFg,
                ),
              ),
            Container(
              onTap: () => SnackbarController.dismiss(item.id),
              padding: EdgeInsets.symmetric(horizontal: 7.px, vertical: 4.px),
              decoration: BoxDecoration(
                color: const dom.Color('#FFFFFF1A'),
                borderRadius: dom.BorderRadius.all(dom.Radius.circular(7.px)),
              ),
              child: Text(
                '✕',
                fontSize: 12.px,
                fontWeight: dom.FontWeight.w700,
                color: resolvedFg,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
