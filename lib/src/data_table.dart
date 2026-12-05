import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/jaspr.dart' hide Text;

import 'layout.dart';
import 'widget_aliases.dart';

/// Column definition for [DataTable].
class DataColumn<T> {
  final String label;
  final Comparable Function(T item)? sortBy;
  final Widget Function(T item) cellBuilder;
  final dom.TextAlign align;

  const DataColumn({
    required this.label,
    required this.cellBuilder,
    this.sortBy,
    this.align = dom.TextAlign.start,
  });
}

/// Flutter-style sortable, selectable, horizontally-scrollable [DataTable].
class DataTable<T> extends StatelessWidget {
  final List<DataColumn<T>> columns;
  final List<T> rows;
  final int? sortColumnIndex;
  final bool sortAscending;
  final void Function(int columnIndex, bool ascending)? onSort;
  final bool selectable;
  final Set<T> selectedRows;
  final void Function(T item, bool selected)? onSelectRow;
  final void Function(bool selectAll)? onSelectAll;
  final void Function(T item)? onRowTap;

  const DataTable({
    required this.columns,
    required this.rows,
    this.sortColumnIndex,
    this.sortAscending = true,
    this.onSort,
    this.selectable = false,
    this.selectedRows = const {},
    this.onSelectRow,
    this.onSelectAll,
    this.onRowTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final allSelected =
        rows.isNotEmpty && rows.every((r) => selectedRows.contains(r));

    return dom.div(
      styles: dom.Styles(
        width: 100.percent,
        overflow: const dom.Overflow.only(x: dom.Overflow.auto),
        border: dom.Border.all(width: 1.px, color: const dom.Color('#E2E8F0')),
        radius: dom.BorderRadius.all(dom.Radius.circular(14.px)),
        backgroundColor: dom.Colors.white,
      ),
      [
        dom.table(
          styles: dom.Styles(
            width: 100.percent,
            raw: {'border-collapse': 'collapse', 'min-width': '580px'},
          ),
          [
            dom.thead([
              dom.tr(
                styles: const dom.Styles(
                  backgroundColor: dom.Color('#F8FAFC'),
                ),
                [
                  if (selectable)
                    dom.th(
                      styles: dom.Styles(
                        width: 44.px,
                        padding: dom.Padding.symmetric(
                          horizontal: 12.px,
                          vertical: 12.px,
                        ),
                        border: const dom.Border.only(
                          bottom: dom.BorderSide(
                            width: dom.Unit.pixels(1),
                            color: dom.Color('#E2E8F0'),
                          ),
                        ),
                      ),
                      [
                        dom.input<bool>(
                          type: dom.InputType.checkbox,
                          checked: allSelected,
                          onChange: (val) => onSelectAll?.call(val),
                          styles: const dom.Styles(cursor: dom.Cursor.pointer),
                        ),
                      ],
                    ),
                  for (var i = 0; i < columns.length; i++)
                    _headerCell(i, columns[i]),
                ],
              ),
            ]),
            dom.tbody([
              if (rows.isEmpty)
                dom.tr([
                  dom.td(
                    colspan: columns.length + (selectable ? 1 : 0),
                    styles: dom.Styles(
                      padding: dom.Padding.all(24.px),
                      textAlign: dom.TextAlign.center,
                      color: const dom.Color('#64748B'),
                    ),
                    [const Component.text('لا توجد بيانات للعرض')],
                  ),
                ])
              else
                for (var rIdx = 0; rIdx < rows.length; rIdx++)
                  _dataRow(rows[rIdx], rIdx),
            ]),
          ],
        ),
      ],
    );
  }

  Widget _headerCell(int index, DataColumn<T> col) {
    final isSortable = col.sortBy != null && onSort != null;
    final isActive = sortColumnIndex == index;

    return dom.th(
      events: isSortable
          ? {
              'click': (_) =>
                  onSort!(index, isActive ? !sortAscending : true),
            }
          : null,
      styles: dom.Styles(
        padding: dom.Padding.symmetric(horizontal: 14.px, vertical: 12.px),
        textAlign: col.align,
        fontSize: 13.px,
        fontWeight: dom.FontWeight.w800,
        color: isActive
            ? const dom.Color('#1D4ED8')
            : const dom.Color('#334155'),
        cursor: isSortable ? dom.Cursor.pointer : dom.Cursor.defaultCursor,
        userSelect: dom.UserSelect.none,
        border: const dom.Border.only(
          bottom: dom.BorderSide(
            width: dom.Unit.pixels(1),
            color: dom.Color('#E2E8F0'),
          ),
        ),
      ),
      [
        Row(
          mainAxisSize: MainAxisSize.min,
          gap: 6.px,
          children: [
            Component.text(col.label),
            if (isSortable)
              Text(
                isActive ? (sortAscending ? '▲' : '▼') : '↕',
                fontSize: 11.px,
                color: isActive
                    ? const dom.Color('#2563EB')
                    : const dom.Color('#94A3B8'),
              ),
          ],
        ),
      ],
    );
  }

  Widget _dataRow(T item, int index) {
    final isSelected = selectedRows.contains(item);
    final bg = isSelected
        ? const dom.Color('#EFF6FF')
        : (index.isOdd ? const dom.Color('#FAFAF9') : dom.Colors.white);

    return dom.tr(
      events: onRowTap != null ? {'click': (_) => onRowTap!(item)} : null,
      styles: dom.Styles(
        backgroundColor: bg,
        cursor: onRowTap != null ? dom.Cursor.pointer : dom.Cursor.defaultCursor,
        transition: const dom.Transition(
          'background-color',
          duration: Duration(milliseconds: 140),
        ),
      ),
      [
        if (selectable)
          dom.td(
            events: {'click': (e) => e.stopPropagation()},
            styles: dom.Styles(
              padding: dom.Padding.symmetric(
                horizontal: 12.px,
                vertical: 12.px,
              ),
              border: const dom.Border.only(
                bottom: dom.BorderSide(
                  width: dom.Unit.pixels(1),
                  color: dom.Color('#F1F5F9'),
                ),
              ),
            ),
            [
              dom.input<bool>(
                type: dom.InputType.checkbox,
                checked: isSelected,
                onChange: (val) => onSelectRow?.call(item, val),
                styles: const dom.Styles(cursor: dom.Cursor.pointer),
              ),
            ],
          ),
        for (final col in columns)
          dom.td(
            styles: dom.Styles(
              padding: dom.Padding.symmetric(
                horizontal: 14.px,
                vertical: 12.px,
              ),
              textAlign: col.align,
              fontSize: 13.px,
              color: const dom.Color('#0F172A'),
              border: const dom.Border.only(
                bottom: dom.BorderSide(
                  width: dom.Unit.pixels(1),
                  color: dom.Color('#F1F5F9'),
                ),
              ),
            ),
            [col.cellBuilder(item)],
          ),
      ],
    );
  }
}
