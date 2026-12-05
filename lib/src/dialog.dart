import 'dart:async';
import 'dart:js_interop';

import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/jaspr.dart' hide Text;
import 'package:web/web.dart' as web;

import 'layout.dart';
import 'widget_aliases.dart';

/// Flutter-style modal dialog overlay with backdrop click, Escape closing,
/// and smooth scale/opacity transitions.
class AppModal extends StatefulWidget {
  final bool isOpen;
  final String title;
  final dom.Unit maxWidth;
  final void Function() onClose;
  final Widget child;

  const AppModal({
    required this.isOpen,
    required this.title,
    required this.onClose,
    required this.child,
    this.maxWidth = const dom.Unit.pixels(540),
    super.key,
  });

  @override
  State<AppModal> createState() => _AppModalState();
}

class _AppModalState extends State<AppModal> {
  JSFunction? _keyListener;

  @override
  void initState() {
    super.initState();
    _keyListener = ((web.KeyboardEvent e) {
      if (component.isOpen && e.key == 'Escape' && mounted) {
        component.onClose();
      }
    }).toJS;
    web.window.addEventListener('keydown', _keyListener);
  }

  @override
  void dispose() {
    if (_keyListener != null) {
      web.window.removeEventListener('keydown', _keyListener);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!component.isOpen) {
      return const Component.empty();
    }

    return dom.div(
      attributes: const {'role': 'dialog', 'aria-modal': 'true'},
      events: {'click': (_) => component.onClose()},
      styles: dom.Styles(
        position: const dom.Position.fixed(
          left: dom.Unit.zero,
          right: dom.Unit.zero,
          top: dom.Unit.zero,
          bottom: dom.Unit.zero,
        ),
        zIndex: const dom.ZIndex(1100),
        display: .flex,
        justifyContent: .center,
        alignItems: .center,
        padding: dom.Padding.all(16.px),
        backgroundColor: const dom.Color('#0F172A99'),
      ),
      [
        dom.div(
          events: {'click': (e) => e.stopPropagation()},
          styles: dom.Styles(
            width: 100.percent,
            maxWidth: component.maxWidth,
            maxHeight: 90.vh,
            overflow: const dom.Overflow.only(y: dom.Overflow.auto),
            backgroundColor: dom.Colors.white,
            radius: dom.BorderRadius.all(dom.Radius.circular(18.px)),
            shadow: const dom.BoxShadow(
              offsetX: dom.Unit.zero,
              offsetY: dom.Unit.pixels(20),
              blur: dom.Unit.pixels(50),
              color: dom.Color('#0F172A40'),
            ),
          ),
          [
            Container(
              padding: EdgeInsets.symmetric(horizontal: 18.px, vertical: 14.px),
              border: const dom.Border.only(
                bottom: dom.BorderSide(
                  width: dom.Unit.pixels(1),
                  color: dom.Color('#E2E8F0'),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    component.title,
                    fontSize: 16.px,
                    fontWeight: dom.FontWeight.w800,
                    color: const dom.Color('#0F172A'),
                  ),
                  Container(
                    onTap: component.onClose,
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.px,
                      vertical: 5.px,
                    ),
                    decoration: BoxDecoration(
                      color: const dom.Color('#F1F5F9'),
                      borderRadius: dom.BorderRadius.all(
                        dom.Radius.circular(8.px),
                      ),
                    ),
                    child: const Text(
                      '✕ إغلاق',
                      fontSize: dom.Unit.pixels(12),
                      fontWeight: dom.FontWeight.w700,
                      color: dom.Color('#334155'),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.all(18.px),
              child: component.child,
            ),
          ],
        ),
      ],
    );
  }
}

/// Handle returned by [PopupWindowHelper.open] so callers can close or inspect it.
class PopupWindowSession {
  final web.Window? _window;
  Timer? _pollTimer;
  JSFunction? _messageListener;
  web.BroadcastChannel? _channel;
  JSFunction? _channelListener;

  PopupWindowSession._(this._window);

  bool get hasHandle => _window != null;

  void close() {
    _cleanup();
    if (_window != null && !_window.closed) {
      _window.close();
    }
  }

  void _cleanup() {
    _pollTimer?.cancel();
    _pollTimer = null;
    if (_messageListener != null) {
      web.window.removeEventListener('message', _messageListener);
      _messageListener = null;
    }
    if (_channel != null) {
      if (_channelListener != null) {
        _channel!.removeEventListener('message', _channelListener);
      }
      _channel!.close();
      _channel = null;
      _channelListener = null;
    }
  }
}

/// Opens a centered browser popup window (for payment gateways, OAuth, or print)
/// and tracks `postMessage` + `BroadcastChannel` events + manual closure.
class PopupWindowHelper {
  static PopupWindowSession open({
    required String url,
    String windowName = 'CheckoutPopup',
    int width = 480,
    int height = 640,
    String channelName = 'fk_payment_channel',
    void Function(JSAny? data)? onMessage,
    void Function()? onClosed,
  }) {
    final screenLeft = web.window.screenX;
    final screenTop = web.window.screenY;
    final outerW = web.window.outerWidth;
    final outerH = web.window.outerHeight;
    final left = screenLeft + ((outerW - width) ~/ 2);
    final top = screenTop + ((outerH - height) ~/ 2);

    final features =
        'width=$width,height=$height,left=$left,top=$top,resizable=yes,scrollbars=yes';
    final win = web.window.open(url, windowName, features);
    final session = PopupWindowSession._(win);

    if (onMessage != null) {
      session._messageListener = ((web.MessageEvent event) {
        onMessage(event.data);
      }).toJS;
      web.window.addEventListener('message', session._messageListener);

      final channel = web.BroadcastChannel(channelName);
      session._channel = channel;
      session._channelListener = ((web.MessageEvent event) {
        onMessage(event.data);
        session.close();
      }).toJS;
      channel.addEventListener('message', session._channelListener);
    }

    if (win != null) {
      session._pollTimer = Timer.periodic(
        const Duration(milliseconds: 400),
        (_) {
          if (win.closed) {
            session._cleanup();
            onClosed?.call();
          }
        },
      );
    }

    return session;
  }
}
