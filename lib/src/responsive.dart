import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/dom.dart' show css;
import 'package:jaspr/jaspr.dart';

import 'layout.dart';

/// CSS-driven responsive flex container: renders as a `Row` on desktop and
/// automatically switches to a `Column` on mobile (`<= 767px`) with zero JS rebuilds.
class ResponsiveFlex extends StatelessComponent {
  final List<Component> children;
  final dom.Unit gap;
  final MainAxisAlignment mainAxisAlignment;
  final CrossAxisAlignment crossAxisAlignment;
  final bool reverseOnMobile;

  const ResponsiveFlex({
    required this.children,
    this.gap = const dom.Unit.pixels(16),
    this.mainAxisAlignment = MainAxisAlignment.start,
    this.crossAxisAlignment = CrossAxisAlignment.stretch,
    this.reverseOnMobile = false,
    super.key,
  });

  @override
  Component build(BuildContext context) {
    final cls = reverseOnMobile ? 'fk-resp-flex fk-resp-flex-rev' : 'fk-resp-flex';
    return dom.div(
      classes: cls,
      styles: dom.Styles(
        justifyContent: mainAxisAlignment.cssValue,
        alignItems: crossAxisAlignment.cssValue,
        gap: dom.Gap.all(gap),
      ),
      children,
    );
  }

  @css
  static List<dom.StyleRule> get styles => [
        css('.fk-resp-flex').styles(
          display: .flex,
          width: 100.percent,
          flexDirection: .row,
        ),
        css.media(dom.MediaQuery.screen(maxWidth: 767.px), [
          css('.fk-resp-flex').styles(
            flexDirection: .column,
          ),
          css('.fk-resp-flex > *').styles(
            raw: {
              'flex': '0 0 auto !important',
              'width': '100% !important',
              'min-width': '0 !important',
            },
          ),
          css('.fk-resp-flex-rev').styles(
            flexDirection: .columnReverse,
          ),
        ]),
      ];
}

/// CSS-driven responsive grid (1 column on mobile, 2 on tablet, 3 on desktop by default,
/// or custom counts via CSS variables).
class ResponsiveGrid extends StatelessComponent {
  final List<Component> children;
  final dom.Unit gap;
  final int mobileColumns;
  final int tabletColumns;
  final int desktopColumns;

  const ResponsiveGrid({
    required this.children,
    this.gap = const dom.Unit.pixels(16),
    this.mobileColumns = 1,
    this.tabletColumns = 2,
    this.desktopColumns = 3,
    super.key,
  });

  @override
  Component build(BuildContext context) {
    return dom.div(
      classes: 'fk-resp-grid',
      styles: dom.Styles(
        gap: dom.Gap.all(gap),
        raw: {
          '--fk-cols-desktop': '$desktopColumns',
          '--fk-cols-tablet': '$tabletColumns',
          '--fk-cols-mobile': '$mobileColumns',
        },
      ),
      children,
    );
  }

  @css
  static List<dom.StyleRule> get styles => [
        css('.fk-resp-grid').styles(
          display: .grid,
          width: 100.percent,
          raw: {
            'grid-template-columns':
                'repeat(var(--fk-cols-desktop, 3), minmax(0, 1fr))',
          },
        ),
        css.media(dom.MediaQuery.screen(maxWidth: 1023.px), [
          css('.fk-resp-grid').styles(
            raw: {
              'grid-template-columns':
                  'repeat(var(--fk-cols-tablet, 2), minmax(0, 1fr))',
            },
          ),
        ]),
        css.media(dom.MediaQuery.screen(maxWidth: 640.px), [
          css('.fk-resp-grid').styles(
            raw: {
              'grid-template-columns':
                  'repeat(var(--fk-cols-mobile, 1), minmax(0, 1fr))',
            },
          ),
        ]),
      ];
}
