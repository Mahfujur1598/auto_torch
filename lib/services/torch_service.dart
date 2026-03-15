import 'dart:async';
import 'package:flutter/services.dart';

class SensorData {
  final double lux;
  final String status;
  final String message;

  SensorData({
    required this.lux,
    required this.status,
    required this.message,
  });

  factory SensorData.fromMap(dynamic map) {
    final data = Map<dynamic, dynamic>.from(map as Map);

    return SensorData(
      lux: (data['lux'] ?? 0.0).toDouble(),
      status: (data['status'] ?? 'Unknown').toString(),
      message: (data['message'] ?? '').toString(),
    );
  }
}

class TorchService {
  static const MethodChannel _methodChannel =
  MethodChannel('auto_torch/method');

  static const EventChannel _eventChannel =
  EventChannel('auto_torch/events');

  StreamSubscription? _subscription;
  final StreamController<SensorData> _controller =
  StreamController<SensorData>.broadcast();

  Stream<SensorData> get sensorStream => _controller.stream;

  TorchService() {
    _subscription = _eventChannel.receiveBroadcastStream().listen(
          (event) {
        try {
          final sensorData = SensorData.fromMap(event);
          _controller.add(sensorData);
        } catch (e) {
          _controller.addError('Invalid sensor data: $e');
        }
      },
      onError: (error) {
        _controller.addError(error);
      },
    );
  }

  Future<bool> startMonitoring() async {
    try {
      final result = await _methodChannel.invokeMethod('startMonitoring');
      return result == true || result == 'Started';
    } catch (e) {
      _controller.addError('Start failed: $e');
      return false;
    }
  }

  Future<bool> stopMonitoring() async {
    try {
      final result = await _methodChannel.invokeMethod('stopMonitoring');
      return result == true || result == 'Stopped';
    } catch (e) {
      _controller.addError('Stop failed: $e');
      return false;
    }
  }

  Future<bool> isSensorAvailable() async {
    try {
      final result = await _methodChannel.invokeMethod('isSensorAvailable');
      return result == true;
    } catch (_) {
      return false;
    }
  }

  void dispose() {
    _subscription?.cancel();
    _controller.close();
  }
}