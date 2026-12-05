import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:jaspr/dom.dart' as dom;
import 'package:jaspr/jaspr.dart' hide Text;
import 'package:web/web.dart' as web;

import 'widget_aliases.dart';

/// Geographic coordinate pair used by [InteractiveMap] and [GoogleMapEmbed].
class LatLng {
  final double lat;
  final double lng;

  const LatLng(this.lat, this.lng);

  @override
  String toString() =>
      '${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}';
}

/// Zero-config Google Maps location embed using `<iframe>`.
class GoogleMapEmbed extends StatelessWidget {
  final LatLng center;
  final int zoom;
  final dom.Unit height;

  const GoogleMapEmbed({
    required this.center,
    this.zoom = 14,
    this.height = const dom.Unit.pixels(320),
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final url =
        'https://maps.google.com/maps?q=${center.lat},${center.lng}&z=$zoom&output=embed';
    return dom.iframe(
      src: url,
      attributes: const {
        'loading': 'lazy',
        'referrerpolicy': 'no-referrer-when-downgrade',
      },
      styles: dom.Styles(
        width: 100.percent,
        height: height,
        border: dom.Border.none,
        radius: dom.BorderRadius.all(dom.Radius.circular(14.px)),
      ),
      const [],
    );
  }
}

/// Isolated DOM host for JS map SDKs; cached by [_InteractiveMapState] so
/// parent rebuilds never overwrite JS-mutated classes or child panes.
class _StaticMapHost extends StatelessWidget {
  final String wrapperId;
  final dom.Unit height;

  const _StaticMapHost({
    required this.wrapperId,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    return dom.div(
      id: wrapperId,
      styles: dom.Styles(
        position: const dom.Position.relative(),
        zIndex: const dom.ZIndex(0),
        width: 100.percent,
        height: height,
        radius: dom.BorderRadius.all(dom.Radius.circular(14.px)),
        border: dom.Border.all(width: 1.px, color: const dom.Color('#CBD5E1')),
        overflow: dom.Overflow.hidden,
        backgroundColor: const dom.Color('#E2E8F0'),
        raw: const {'isolation': 'isolate'},
      ),
      const [],
    );
  }
}

/// Interactive map widget mounted onto an isolated DOM `<div>` via `dart:js_interop`
/// (powered by Leaflet JS loaded in `web/index.html`, with the exact same
/// mount/interop pattern used for Google Maps JS SDK).
class InteractiveMap extends StatefulWidget {
  final LatLng center;
  final double zoom;
  final dom.Unit height;
  final String? markerTitle;
  final void Function(LatLng position)? onTap;

  const InteractiveMap({
    required this.center,
    this.zoom = 13,
    this.height = const dom.Unit.pixels(340),
    this.markerTitle,
    this.onTap,
    super.key,
  });

  @override
  State<InteractiveMap> createState() => _InteractiveMapState();
}

class _InteractiveMapState extends State<InteractiveMap> {
  static int _counter = 0;
  late final int _instanceNum = ++_counter;
  late final String _wrapperId = 'fk-map-wrap-$_instanceNum';
  late final String _mapId = 'fk-map-$_instanceNum';
  late final Widget _cachedHost = _StaticMapHost(
    wrapperId: _wrapperId,
    height: component.height,
  );

  JSObject? _mapInstance;
  JSObject? _markerInstance;
  bool _leafletMissing = false;

  @override
  void initState() {
    super.initState();
    web.window.requestAnimationFrame(
      ((JSNumber _) {
        _initMap();
      }).toJS,
    );
  }

  @override
  void didUpdateComponent(InteractiveMap oldComponent) {
    super.didUpdateComponent(oldComponent);
    if (_mapInstance != null &&
        (oldComponent.center.lat != component.center.lat ||
            oldComponent.center.lng != component.center.lng ||
            oldComponent.zoom != component.zoom)) {
      _moveMarkerAndCenter(component.center, component.zoom);
    }
  }

  static Future<bool>? _leafletLoader;

  static Future<bool> _ensureLeafletLoaded() {
    final existing = web.window.getProperty<JSAny?>('L'.toJS);
    if (existing != null && existing.isA<JSObject>()) {
      return Future.value(true);
    }
    return _leafletLoader ??= _loadLeafletAssets();
  }

  static Future<bool> _loadLeafletAssets() async {
    final head = web.document.head;
    if (head == null) return false;

    if (web.document.getElementById('fk-leaflet-css') == null) {
      final link = web.document.createElement('link') as web.HTMLLinkElement;
      link.id = 'fk-leaflet-css';
      link.rel = 'stylesheet';
      link.href = 'https://unpkg.com/leaflet@1.9.4/dist/leaflet.css';
      head.appendChild(link);
    }

    final completer = Completer<bool>();
    final script =
        web.document.createElement('script') as web.HTMLScriptElement;
    script.id = 'fk-leaflet-js';
    script.src = 'https://unpkg.com/leaflet@1.9.4/dist/leaflet.js';
    script.async = true;
    script.addEventListener(
      'load',
      ((web.Event _) {
        if (!completer.isCompleted) completer.complete(true);
      }).toJS,
    );
    script.addEventListener(
      'error',
      ((web.Event _) {
        if (!completer.isCompleted) completer.complete(false);
      }).toJS,
    );
    head.appendChild(script);
    return completer.future;
  }

  Future<void> _initMap() async {
    final loaded = await _ensureLeafletLoaded();
    if (!mounted) return;
    final leaflet = web.window.getProperty<JSAny?>('L'.toJS);
    if (!loaded || leaflet == null || !leaflet.isA<JSObject>()) {
      setState(() => _leafletMissing = true);
      return;
    }

    final wrapper = web.document.getElementById(_wrapperId);
    if (wrapper == null) return;

    // Create an inner element outside Jaspr's diffing tree for Leaflet to own.
    final inner = web.document.createElement('div') as web.HTMLElement;
    inner.id = _mapId;
    inner.style.width = '100%';
    inner.style.height = '100%';
    wrapper.appendChild(inner);

    final lObj = leaflet as JSObject;
    final map = lObj.callMethod<JSObject>('map'.toJS, _mapId.toJS);
    map.callMethod<JSAny?>(
      'setView'.toJS,
      [component.center.lat.toJS, component.center.lng.toJS].toJS,
      component.zoom.toJS,
    );

    final tileLayer = lObj.callMethod<JSObject>(
      'tileLayer'.toJS,
      'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png'.toJS,
      {'attribution': '© OpenStreetMap'}.jsify(),
    );
    tileLayer.callMethod<JSAny?>('addTo'.toJS, map);

    final marker = lObj.callMethod<JSObject>(
      'marker'.toJS,
      [component.center.lat.toJS, component.center.lng.toJS].toJS,
    );
    marker.callMethod<JSAny?>('addTo'.toJS, map);
    if (component.markerTitle != null) {
      marker.callMethod<JSAny?>(
        'bindPopup'.toJS,
        component.markerTitle!.toJS,
      );
    }

    map.callMethod<JSAny?>(
      'on'.toJS,
      'click'.toJS,
      ((JSObject event) {
        final latlng = event.getProperty<JSObject>('latlng'.toJS);
        final lat = (latlng.getProperty<JSNumber>('lat'.toJS)).toDartDouble;
        final lng = (latlng.getProperty<JSNumber>('lng'.toJS)).toDartDouble;
        final picked = LatLng(lat, lng);
        marker.callMethod<JSAny?>(
          'setLatLng'.toJS,
          [lat.toJS, lng.toJS].toJS,
        );
        component.onTap?.call(picked);
      }).toJS,
    );

    _mapInstance = map;
    _markerInstance = marker;
  }

  void _moveMarkerAndCenter(LatLng target, double zoom) {
    final map = _mapInstance;
    final marker = _markerInstance;
    if (map == null) return;
    map.callMethod<JSAny?>(
      'setView'.toJS,
      [target.lat.toJS, target.lng.toJS].toJS,
      zoom.toJS,
    );
    marker?.callMethod<JSAny?>(
      'setLatLng'.toJS,
      [target.lat.toJS, target.lng.toJS].toJS,
    );
  }

  @override
  void dispose() {
    _mapInstance?.callMethod<JSAny?>('remove'.toJS);
    _mapInstance = null;
    _markerInstance = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_leafletMissing) {
      return GoogleMapEmbed(
        center: component.center,
        height: component.height,
      );
    }

    return _cachedHost;
  }
}
