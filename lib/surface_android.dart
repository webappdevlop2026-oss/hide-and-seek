import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const _channel = MethodChannel('lukochuri/game');
Future<String?> readGame() => _channel.invokeMethod<String>('read');
Future<void> saveGame(String data) => _channel.invokeMethod<void>('save', data);
Future<bool> drawLane(String data) async {
  return await _channel.invokeMethod<bool>('frame', data) ?? false;
}

Widget scene() => const AndroidView(viewType: 'lukochuri/lane');
