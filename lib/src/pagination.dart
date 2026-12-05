import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/jaspr.dart' show BuildContext;

import 'animations.dart';
import 'layout.dart';
import 'widget_aliases.dart';

/// Reusable Flutter-style pagination bar with smart page windowing,
/// previous/next controls, and optional page-size selector.
class PaginationBar extends StatelessWidget {
  final int currentPage;
  final int totalPages;
  final int totalItems;
  final int pageSize;
  final List<int> pageSizeOptions;
  final bool isLoading;
  final void Function(int page) onPageChanged;
  final void Function(int size)? onPageSizeChanged;

  const PaginationBar({
    required this.currentPage,
    required this.totalPages,
    required this.totalItems,
    required this.pageSize,
    required this.onPageChanged,
    this.pageSizeOptions = const [6, 9, 12],
    this.isLoading = false,
    this.onPageSizeChanged,
    super.key,
  });

  /// Returns page numbers to display, using `-1` to represent an ellipsis (`...`).
  List<int> _visiblePages() {
    if (totalPages <= 7) {
      return [for (var i = 1; i <= totalPages; i++) i];
    }
    final pages = <int>[1];
    final start = (currentPage - 1).clamp(2, totalPages - 3);
    final end = (currentPage + 1).clamp(4, totalPages - 1);

    if (start > 2) pages.add(-1);
    for (var i = start; i <= end; i++) {
      pages.add(i);
    }
    if (end < totalPages - 1) pages.add(-1);
    pages.add(totalPages);
    return pages;
  }

  @override
  Widget build(BuildContext context) {
    final safeTotal = totalPages < 1 ? 1 : totalPages;
    final canPrev = !isLoading && currentPage > 1;
    final canNext = !isLoading && currentPage < safeTotal;
    final pages = _visiblePages();

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14.px, vertical: 12.px),
      decoration: BoxDecoration(
        color: const dom.Color('#F8FAFC'),
        borderRadius: dom.BorderRadius.all(dom.Radius.circular(14.px)),
        border: dom.Border.all(width: 1.px, color: const dom.Color('#E2E8F0')),
      ),
      child: Row(
        wrap: true,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        gap: 12.px,
        children: [
          Text(
            'صفحة $currentPage من $safeTotal • إجمالي $totalItems عنصر',
            fontSize: 13.px,
            fontWeight: dom.FontWeight.w600,
            color: const dom.Color('#475569'),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            wrap: true,
            gap: 6.px,
            children: [
              _navButton(
                label: 'السابق',
                enabled: canPrev,
                onTap: () => onPageChanged(currentPage - 1),
              ),
              for (final p in pages)
                if (p == -1)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4.px),
                    child: const Text(
                      '...',
                      fontWeight: dom.FontWeight.w700,
                      color: dom.Color('#64748B'),
                    ),
                  )
                else
                  _pageChip(
                    page: p,
                    isActive: p == currentPage,
                    disabled: isLoading,
                    onTap: () {
                      if (!isLoading && p != currentPage) {
                        onPageChanged(p);
                      }
                    },
                  ),
              _navButton(
                label: 'التالي',
                enabled: canNext,
                onTap: () => onPageChanged(currentPage + 1),
              ),
            ],
          ),
          if (onPageSizeChanged != null)
            Row(
              mainAxisSize: MainAxisSize.min,
              gap: 6.px,
              children: [
                const Text(
                  'لكل صفحة:',
                  fontSize: dom.Unit.pixels(12),
                  color: dom.Color('#64748B'),
                ),
                for (final size in pageSizeOptions)
                  _sizeChip(
                    size: size,
                    isActive: size == pageSize,
                    disabled: isLoading,
                    onTap: () {
                      if (!isLoading && size != pageSize) {
                        onPageSizeChanged!(size);
                      }
                    },
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _navButton({
    required String label,
    required bool enabled,
    required void Function() onTap,
  }) {
    return Container(
      onTap: enabled ? onTap : null,
      padding: EdgeInsets.symmetric(horizontal: 12.px, vertical: 7.px),
      cursor: enabled ? dom.Cursor.pointer : dom.Cursor.notAllowed,
      decoration: BoxDecoration(
        color: enabled ? dom.Colors.white : const dom.Color('#F1F5F9'),
        borderRadius: dom.BorderRadius.all(dom.Radius.circular(8.px)),
        border: dom.Border.all(width: 1.px, color: const dom.Color('#CBD5E1')),
      ),
      extraStyles: dom.Styles(opacity: enabled ? 1.0 : 0.5),
      child: Text(
        label,
        fontSize: 13.px,
        fontWeight: dom.FontWeight.w700,
        color: const dom.Color('#1E293B'),
      ),
    );
  }

  Widget _pageChip({
    required int page,
    required bool isActive,
    required bool disabled,
    required void Function() onTap,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      onTap: disabled ? null : onTap,
      padding: EdgeInsets.symmetric(horizontal: 11.px, vertical: 7.px),
      decoration: BoxDecoration(
        color: isActive ? const dom.Color('#2563EB') : dom.Colors.white,
        borderRadius: dom.BorderRadius.all(dom.Radius.circular(8.px)),
        border: dom.Border.all(
          width: 1.px,
          color: isActive
              ? const dom.Color('#2563EB')
              : const dom.Color('#CBD5E1'),
        ),
      ),
      child: Text(
        '$page',
        fontSize: 13.px,
        fontWeight: dom.FontWeight.w700,
        color: isActive ? dom.Colors.white : const dom.Color('#334155'),
      ),
    );
  }

  Widget _sizeChip({
    required int size,
    required bool isActive,
    required bool disabled,
    required void Function() onTap,
  }) {
    return Container(
      onTap: disabled ? null : onTap,
      padding: EdgeInsets.symmetric(horizontal: 9.px, vertical: 5.px),
      decoration: BoxDecoration(
        color: isActive ? const dom.Color('#0F172A') : dom.Colors.white,
        borderRadius: dom.BorderRadius.all(dom.Radius.circular(7.px)),
        border: dom.Border.all(width: 1.px, color: const dom.Color('#CBD5E1')),
      ),
      child: Text(
        '$size',
        fontSize: 12.px,
        fontWeight: dom.FontWeight.w700,
        color: isActive ? dom.Colors.white : const dom.Color('#475569'),
      ),
    );
  }
}
