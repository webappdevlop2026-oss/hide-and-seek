import 'dart:js_interop';
import 'package:flutter/material.dart';

@JS('mountLane')
external JSBoolean _mount(JSObject element);
@JS('drawLane')
external JSBoolean _paint(JSString data);
@JS('localStorage.getItem')
external JSString? _read(JSString key);
@JS('localStorage.setItem')
external void _write(JSString key, JSString value);
Future<String?> readGame() async {
  try {
    return _read('lukochuri.v1'.toJS)?.toDart;
  } catch (_) {
    return null;
  }
}

Future<void> saveGame(String data) async {
  try {
    _write('lukochuri.v1'.toJS, data.toJS);
  } catch (_) {}
}

Future<bool> drawLane(String data) async => _paint(data.toJS).toDart;
Widget scene() => HtmlElementView.fromTagName(
  tagName: 'canvas',
  onElementCreated: (element) {
    final canvas = element as JSObject;
    _mount(canvas);
  },
);
