import 'package:flutter/services.dart';

class WakeWordAccessService {
  WakeWordAccessService._();
  static const MethodChannel _channel = MethodChannel('avantika/wake');

  static Future<bool> start() async =>
      await _channel.invokeMethod<bool>('start') ?? false;

  static Future<void> stop() => _channel.invokeMethod<void>('stop');

  static Future<bool> isRunning() async =>
      await _channel.invokeMethod<bool>('status') ?? false;

  static Future<bool> wasDetected() async =>
      await _channel.invokeMethod<bool>('detected') ?? false;

  static Future<void> clearDetected() =>
      _channel.invokeMethod<void>('clearDetected');
}
