import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/jaspr.dart';

/// Flutter-like spacing alias backed by Jaspr's [dom.Spacing].
///
/// Example: `EdgeInsets.all(16.px)` or `EdgeInsets.symmetric(horizontal: 20.px)`.
typedef EdgeInsets = dom.Spacing;

/// Alignment along the main axis of a [Row] or [Column].
enum MainAxisAlignment {
  start(dom.JustifyContent.start),
  center(dom.JustifyContent.center),
  end(dom.JustifyContent.end),
  spaceBetween(dom.JustifyContent.spaceBetween),
  spaceAround(dom.JustifyContent.spaceAround),
  spaceEvenly(dom.JustifyContent.spaceEvenly);

  final dom.JustifyContent cssValue;
  const MainAxisAlignment(this.cssValue);
}

/// Alignment along the cross axis of a [Row] or [Column].
enum CrossAxisAlignment {
  start(dom.AlignItems.start),
  center(dom.AlignItems.center),
  end(dom.AlignItems.end),
  stretch(dom.AlignItems.stretch);

  final dom.AlignItems cssValue;
  const CrossAxisAlignment(this.cssValue);
}

/// How much space a [Row] or [Column] occupies along its main axis.
enum MainAxisSize { min, max }

/// Alignment inside a [Container] or [Center].
enum Alignment {
  topStart(dom.JustifyContent.start, dom.AlignItems.start),
  topCenter(dom.JustifyContent.center, dom.AlignItems.start),
  center(dom.JustifyContent.center, dom.AlignItems.center),
  centerStart(dom.JustifyContent.start, dom.AlignItems.center),
  centerEnd(dom.JustifyContent.end, dom.AlignItems.center),
  bottomCenter(dom.JustifyContent.center, dom.AlignItems.end);

  final dom.JustifyContent justify;
  final dom.AlignItems align;
  const Alignment(this.justify, this.align);
}

/// Visual decoration for [Container] and [AnimatedContainer].
class BoxDecoration {
  final dom.Color? color;
  final dom.BorderRadius? borderRadius;
  final dom.Border? border;
  final dom.BoxShadow? boxShadow;
  final dom.ImageStyle? backgroundImage;

  const BoxDecoration({
    this.color,
    this.borderRadius,
    this.border,
    this.boxShadow,
    this.backgroundImage,
  });
}

/// Shared flex layout helper used by both [Row] and [Column].
class _FlexBox extends StatelessComponent {
  final dom.FlexDirection direction;
  final MainAxisAlignment mainAxisAlignment;
  final CrossAxisAlignment crossAxisAlignment;
  final MainAxisSize mainAxisSize;
  final dom.Unit? gap;
  final bool wrap;
  final String? classes;
  final dom.Styles? extraStyles;
  final List<Component> children;

  const _FlexBox({
    required this.direction,
    required this.mainAxisAlignment,
    required this.crossAxisAlignment,
    required this.mainAxisSize,
    required this.children,
    this.gap,
    this.wrap = false,
    this.classes,
    this.extraStyles,
  });

  @override
  Component build(BuildContext context) {
    final base = dom.Styles(
      display: mainAxisSize == MainAxisSize.min ? .inlineFlex : .flex,
      flexDirection: direction,
      flexWrap: wrap ? .wrap : .nowrap,
      justifyContent: mainAxisAlignment.cssValue,
      alignItems: crossAxisAlignment.cssValue,
      gap: gap != null ? dom.Gap.all(gap!) : null,
      width: mainAxisSize == MainAxisSize.max && direction == .row
          ? 100.percent
          : null,
    );

    return dom.div(
      classes: classes,
      styles: extraStyles != null ? base.combine(extraStyles!) : base,
      children,
    );
  }
}

/// Displays its [children] in a horizontal array, just like Flutter's `Row`.
class Row extends StatelessComponent {
  final MainAxisAlignment mainAxisAlignment;
  final CrossAxisAlignment crossAxisAlignment;
  final MainAxisSize mainAxisSize;
  final dom.Unit? gap;
  final bool wrap;
  final String? classes;
  final dom.Styles? styles;
  final List<Component> children;

  const Row({
    this.mainAxisAlignment = MainAxisAlignment.start,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    this.mainAxisSize = MainAxisSize.max,
    this.gap,
    this.wrap = false,
    this.classes,
    this.styles,
    required this.children,
    super.key,
  });

  @override
  Component build(BuildContext context) {
    return _FlexBox(
      direction: .row,
      mainAxisAlignment: mainAxisAlignment,
      crossAxisAlignment: crossAxisAlignment,
      mainAxisSize: mainAxisSize,
      gap: gap,
      wrap: wrap,
      classes: classes,
      extraStyles: styles,
      children: children,
    );
  }
}

/// Displays its [children] in a vertical array, just like Flutter's `Column`.
class Column extends StatelessComponent {
  final MainAxisAlignment mainAxisAlignment;
  final CrossAxisAlignment crossAxisAlignment;
  final MainAxisSize mainAxisSize;
  final dom.Unit? gap;
  final String? classes;
  final dom.Styles? styles;
  final List<Component> children;

  const Column({
    this.mainAxisAlignment = MainAxisAlignment.start,
    this.crossAxisAlignment = CrossAxisAlignment.stretch,
    this.mainAxisSize = MainAxisSize.max,
    this.gap,
    this.classes,
    this.styles,
    required this.children,
    super.key,
  });

  @override
  Component build(BuildContext context) {
    return _FlexBox(
      direction: .column,
      mainAxisAlignment: mainAxisAlignment,
      crossAxisAlignment: crossAxisAlignment,
      mainAxisSize: mainAxisSize,
      gap: gap,
      classes: classes,
      extraStyles: styles,
      children: children,
    );
  }
}

/// Centers its [child] horizontally and vertically.
class Center extends StatelessComponent {
  final Component child;
  final dom.Unit? width;
  final dom.Unit? height;

  const Center({
    required this.child,
    this.width,
    this.height,
    super.key,
  });

  @override
  Component build(BuildContext context) {
    return dom.div(
      styles: dom.Styles(
        display: .flex,
        justifyContent: .center,
        alignItems: .center,
        width: width,
        height: height,
      ),
      [child],
    );
  }
}

/// Insets its [child] by the given [padding].
class Padding extends StatelessComponent {
  final EdgeInsets padding;
  final Component child;

  const Padding({
    required this.padding,
    required this.child,
    super.key,
  });

  @override
  Component build(BuildContext context) {
    return dom.div(
      styles: dom.Styles(padding: padding, boxSizing: .borderBox),
      [child],
    );
  }
}

/// A box with a specified [width], [height], or empty spacing.
class SizedBox extends StatelessComponent {
  final dom.Unit? width;
  final dom.Unit? height;
  final Component? child;

  const SizedBox({
    this.width,
    this.height,
    this.child,
    super.key,
  });

  /// Creates a box that tries to fill available width.
  SizedBox.expand({this.child, super.key})
      : width = 100.percent,
        height = 100.percent;

  @override
  Component build(BuildContext context) {
    return dom.div(
      styles: dom.Styles(
        width: width,
        height: height,
        flex: width != null || height != null ? const dom.Flex(shrink: 0) : null,
      ),
      [if (child != null) child!],
    );
  }
}

/// Expands a child of a [Row] or [Column] to fill available space along the main axis.
class Expanded extends StatelessComponent {
  final int flex;
  final Component child;

  const Expanded({
    this.flex = 1,
    required this.child,
    super.key,
  });

  @override
  Component build(BuildContext context) {
    return dom.div(
      styles: dom.Styles(
        flex: dom.Flex(grow: flex.toDouble(), shrink: 1, basis: 0.px),
        minWidth: 0.px,
        minHeight: 0.px,
      ),
      [child],
    );
  }
}

/// Creates an adjustable, empty spacer inside a [Row] or [Column].
class Spacer extends StatelessComponent {
  final int flex;

  const Spacer({this.flex = 1, super.key});

  @override
  Component build(BuildContext context) {
    return Expanded(flex: flex, child: const SizedBox());
  }
}

/// Combines common painting, positioning, and sizing styles into one Flutter-like box.
class Container extends StatelessComponent {
  final dom.Unit? width;
  final dom.Unit? height;
  final dom.Unit? maxWidth;
  final EdgeInsets? padding;
  final EdgeInsets? margin;
  final dom.Color? color;
  final dom.BorderRadius? borderRadius;
  final dom.Border? border;
  final BoxDecoration? decoration;
  final Alignment? alignment;
  final dom.Cursor? cursor;
  final void Function()? onTap;
  final String? classes;
  final dom.Styles? extraStyles;
  final Component? child;

  const Container({
    this.width,
    this.height,
    this.maxWidth,
    this.padding,
    this.margin,
    this.color,
    this.borderRadius,
    this.border,
    this.decoration,
    this.alignment,
    this.cursor,
    this.onTap,
    this.classes,
    this.extraStyles,
    this.child,
    super.key,
  });

  @override
  Component build(BuildContext context) {
    final resolvedColor = decoration?.color ?? color;
    final resolvedRadius = decoration?.borderRadius ?? borderRadius;
    final resolvedBorder = decoration?.border ?? border;

    final base = dom.Styles(
      display: alignment != null ? .flex : null,
      justifyContent: alignment?.justify,
      alignItems: alignment?.align,
      width: width,
      height: height,
      maxWidth: maxWidth,
      padding: padding,
      margin: margin,
      boxSizing: .borderBox,
      backgroundColor: resolvedColor,
      backgroundImage: decoration?.backgroundImage,
      radius: resolvedRadius,
      border: resolvedBorder,
      shadow: decoration?.boxShadow,
      cursor: cursor ?? (onTap != null ? .pointer : null),
    );

    return dom.div(
      classes: classes,
      styles: extraStyles != null ? base.combine(extraStyles!) : base,
      events: onTap != null ? {'click': (_) => onTap!()} : null,
      [if (child != null) child!],
    );
  }
}

/// Flutter-like [Text] component with typography helpers.
class Text extends StatelessComponent {
  final String data;
  final dom.Unit? fontSize;
  final dom.FontWeight? fontWeight;
  final dom.Color? color;
  final dom.TextAlign? textAlign;
  final dom.Unit? lineHeight;
  final int? maxLines;
  final String? classes;
  final dom.Styles? extraStyles;

  const Text(
    this.data, {
    this.fontSize,
    this.fontWeight,
    this.color,
    this.textAlign,
    this.lineHeight,
    this.maxLines,
    this.classes,
    this.extraStyles,
    super.key,
  });

  @override
  Component build(BuildContext context) {
    final clampRaw = maxLines != null
        ? <String, String>{
            'display': '-webkit-box',
            '-webkit-line-clamp': '$maxLines',
            '-webkit-box-orient': 'vertical',
            'overflow': 'hidden',
          }
        : null;

    final base = dom.Styles(
      margin: .zero,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      textAlign: textAlign,
      lineHeight: lineHeight,
      raw: clampRaw,
    );

    return dom.p(
      classes: classes,
      styles: extraStyles != null ? base.combine(extraStyles!) : base,
      [.text(data)],
    );
  }
}

/// Interactive button styled like Flutter's `ElevatedButton`.
class ElevatedButton extends StatelessComponent {
  final void Function()? onPressed;
  final Component child;
  final dom.Color? backgroundColor;
  final dom.Color? foregroundColor;
  final EdgeInsets? padding;
  final dom.BorderRadius? borderRadius;

  const ElevatedButton({
    required this.onPressed,
    required this.child,
    this.backgroundColor,
    this.foregroundColor,
    this.padding,
    this.borderRadius,
    super.key,
  });

  @override
  Component build(BuildContext context) {
    final isDisabled = onPressed == null;
    return dom.button(
      type: dom.ButtonType.button,
      classes: 'fk-btn',
      disabled: isDisabled,
      onClick: onPressed,
      styles: dom.Styles(
        display: .inlineFlex,
        alignItems: .center,
        justifyContent: .center,
        gap: dom.Gap.all(8.px),
        padding: padding ?? .symmetric(horizontal: 18.px, vertical: 11.px),
        backgroundColor: backgroundColor ?? const dom.Color('#2563EB'),
        color: foregroundColor ?? dom.Colors.white,
        border: .none,
        radius: borderRadius ?? .all(.circular(10.px)),
        fontWeight: .w600,
        fontSize: 14.px,
        cursor: isDisabled ? .notAllowed : .pointer,
        opacity: isDisabled ? 0.55 : 1.0,
        shadow: const dom.BoxShadow(
          offsetX: .zero,
          offsetY: dom.Unit.pixels(4),
          blur: dom.Unit.pixels(14),
          color: dom.Color('#2563EB33'),
        ),
        transition: const dom.Transition(
          'transform, box-shadow, filter',
          duration: Duration(milliseconds: 160),
          curve: dom.Curve.easeOut,
        ),
      ),
      [child],
    );
  }
}

/// Lightweight click wrapper similar to Flutter's `GestureDetector`.
class GestureDetector extends StatelessComponent {
  final void Function() onTap;
  final Component child;

  const GestureDetector({
    required this.onTap,
    required this.child,
    super.key,
  });

  @override
  Component build(BuildContext context) {
    return dom.div(
      styles: const dom.Styles(cursor: .pointer),
      events: {'click': (_) => onTap()},
      [child],
    );
  }
}

/// Layers [children] on top of each other using CSS `position: relative`,
/// serving as the anchor box for [Positioned] descendants, just like Flutter's `Stack`.
class Stack extends StatelessComponent {
  final List<Component> children;
  final dom.Unit? width;
  final dom.Unit? height;
  final bool clipContent;
  final String? classes;
  final dom.Styles? extraStyles;

  const Stack({
    required this.children,
    this.width,
    this.height,
    this.clipContent = false,
    this.classes,
    this.extraStyles,
    super.key,
  });

  @override
  Component build(BuildContext context) {
    final base = dom.Styles(
      position: const dom.Position.relative(),
      width: width ?? 100.percent,
      height: height,
      overflow: clipContent ? dom.Overflow.hidden : null,
    );

    return dom.div(
      classes: classes,
      styles: extraStyles != null ? base.combine(extraStyles!) : base,
      children,
    );
  }
}

/// Positions a [child] inside a [Stack] via CSS `position: absolute`,
/// matching Flutter's `Positioned` and `Positioned.fill`.
class Positioned extends StatelessComponent {
  final dom.Unit? top;
  final dom.Unit? right;
  final dom.Unit? bottom;
  final dom.Unit? left;
  final dom.Unit? width;
  final dom.Unit? height;
  final int? zIndex;
  final bool ignorePointer;
  final dom.Styles? extraStyles;
  final Component child;

  const Positioned({
    this.top,
    this.right,
    this.bottom,
    this.left,
    this.width,
    this.height,
    this.zIndex,
    this.ignorePointer = false,
    this.extraStyles,
    required this.child,
    super.key,
  });

  /// Fills the entire [Stack] bounds (`top: 0, right: 0, bottom: 0, left: 0`).
  const Positioned.fill({
    this.zIndex,
    this.ignorePointer = false,
    this.extraStyles,
    required this.child,
    super.key,
  })  : top = dom.Unit.zero,
        right = dom.Unit.zero,
        bottom = dom.Unit.zero,
        left = dom.Unit.zero,
        width = null,
        height = null;

  @override
  Component build(BuildContext context) {
    final base = dom.Styles(
      position: dom.Position.absolute(
        top: top,
        right: right,
        bottom: bottom,
        left: left,
      ),
      width: width,
      height: height,
      zIndex: zIndex != null ? dom.ZIndex(zIndex!) : null,
      pointerEvents: ignorePointer ? .none : null,
    );
    return dom.div(
      styles: extraStyles != null ? base.combine(extraStyles!) : base,
      [child],
    );
  }
}

/// Scroll/layout axis matching Flutter's `Axis`.
enum Axis { vertical, horizontal }

/// How an image should be inscribed into its box, matching Flutter's `BoxFit`.
enum BoxFit {
  cover('cover'),
  contain('contain'),
  fill('fill'),
  none('none'),
  scaleDown('scale-down');

  final String cssValue;
  const BoxFit(this.cssValue);
}

/// Displays its [children] in multiple horizontal or vertical runs, like Flutter's `Wrap`.
class Wrap extends StatelessComponent {
  final dom.Unit spacing;
  final dom.Unit runSpacing;
  final MainAxisAlignment alignment;
  final CrossAxisAlignment crossAxisAlignment;
  final List<Component> children;

  const Wrap({
    this.spacing = const dom.Unit.pixels(8),
    this.runSpacing = const dom.Unit.pixels(8),
    this.alignment = MainAxisAlignment.start,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    required this.children,
    super.key,
  });

  @override
  Component build(BuildContext context) {
    return dom.div(
      styles: dom.Styles(
        display: .flex,
        flexWrap: .wrap,
        justifyContent: alignment.cssValue,
        alignItems: crossAxisAlignment.cssValue,
        raw: {'column-gap': spacing.value, 'row-gap': runSpacing.value},
      ),
      children,
    );
  }
}

/// A scrollable container for a single child, similar to Flutter's `SingleChildScrollView`.
class SingleChildScrollView extends StatelessComponent {
  final Axis scrollDirection;
  final EdgeInsets? padding;
  final bool hideScrollbar;
  final String? id;
  final String? classes;
  final dom.Styles? extraStyles;
  final Component child;

  const SingleChildScrollView({
    this.scrollDirection = Axis.vertical,
    this.padding,
    this.hideScrollbar = false,
    this.id,
    this.classes,
    this.extraStyles,
    required this.child,
    super.key,
  });

  @override
  Component build(BuildContext context) {
    final isHorizontal = scrollDirection == Axis.horizontal;
    final base = dom.Styles(
      padding: padding,
      boxSizing: .borderBox,
      raw: {
        'overflow-x': isHorizontal ? 'auto' : 'hidden',
        'overflow-y': isHorizontal ? 'hidden' : 'auto',
        'scroll-behavior': 'smooth',
        if (hideScrollbar) 'scrollbar-width': 'none',
      },
    );
    final cls = [
      if (classes != null && classes!.isNotEmpty) classes!,
      if (hideScrollbar) 'no-scrollbar',
    ].join(' ');

    return dom.div(
      id: id,
      classes: cls.isEmpty ? null : cls,
      styles: extraStyles != null ? base.combine(extraStyles!) : base,
      [child],
    );
  }
}

/// A thin horizontal line separator, matching Flutter's `Divider`.
class Divider extends StatelessComponent {
  final dom.Unit height;
  final dom.Color color;
  final EdgeInsets? margin;

  const Divider({
    this.height = const dom.Unit.pixels(1),
    this.color = const dom.Color('#E5E7EB'),
    this.margin,
    super.key,
  });

  @override
  Component build(BuildContext context) {
    return dom.div(
      styles: dom.Styles(
        width: 100.percent,
        height: height,
        backgroundColor: color,
        margin: margin,
        flex: const dom.Flex(shrink: 0),
      ),
      const [],
    );
  }
}

/// Flutter-like network image component (`Image.network` equivalent).
class ImageView extends StatelessComponent {
  final String src;
  final String alt;
  final dom.Unit? width;
  final dom.Unit? height;
  final BoxFit fit;
  final dom.BorderRadius? borderRadius;
  final bool ignorePointer;
  final double? opacity;
  final String? classes;
  final dom.Styles? extraStyles;

  const ImageView(
    this.src, {
    this.alt = '',
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.ignorePointer = false,
    this.opacity,
    this.classes,
    this.extraStyles,
    super.key,
  });

  @override
  Component build(BuildContext context) {
    final base = dom.Styles(
      display: .block,
      width: width ?? 100.percent,
      height: height ?? 100.percent,
      radius: borderRadius,
      opacity: opacity,
      pointerEvents: ignorePointer ? .none : null,
      raw: {'object-fit': fit.cssValue},
    );

    return dom.img(
      src: src,
      alt: alt,
      classes: classes,
      styles: extraStyles != null ? base.combine(extraStyles!) : base,
    );
  }
}
