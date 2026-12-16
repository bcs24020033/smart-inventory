/// Native Android Device Feature Integration via MethodChannel (ADR-007).
/// Provides GPS Location capture, Android ConnectivityManager status,
/// Camera/Photo capture, and Local Notification delivery without adding
/// third-party pubspec plugins that could regress AGP 9.1.1 compatibility.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class DeviceLocationSnapshot {
  final double latitude;
  final double longitude;
  final String provider;

  const DeviceLocationSnapshot({
    required this.latitude,
    required this.longitude,
    required this.provider,
  });
}

class DeviceFeaturesService {
  static const MethodChannel _channel = MethodChannel(
    'com.smartinventory/device_features',
  );

  Future<bool?> checkNativeConnectivity() async {
    try {
      final result = await _channel.invokeMethod<bool>('isNetworkConnected');
      return result;
    } on MissingPluginException {
      return null;
    } on PlatformException catch (e) {
      debugPrint('DeviceFeaturesService: connectivity check failed: ${e.message}');
      return null;
    }
  }

  Future<DeviceLocationSnapshot?> getCurrentLocation() async {
    try {
      final map = await _channel.invokeMapMethod<String, dynamic>(
        'getCurrentLocation',
      );
      if (map == null) return null;
      final lat = (map['latitude'] as num?)?.toDouble();
      final lng = (map['longitude'] as num?)?.toDouble();
      if (lat == null || lng == null) return null;
      return DeviceLocationSnapshot(
        latitude: lat,
        longitude: lng,
        provider: (map['provider'] as String?) ?? 'android',
      );
    } on MissingPluginException {
      return null;
    } on PlatformException catch (e) {
      debugPrint('DeviceFeaturesService: location unavailable: ${e.message}');
      return null;
    }
  }

  Future<bool> showLocalNotification({
    required String title,
    required String body,
  }) async {
    try {
      final ok = await _channel.invokeMethod<bool>('showLocalNotification', {
        'title': title,
        'body': body,
      });
      return ok ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException catch (e) {
      debugPrint('DeviceFeaturesService: notification error: ${e.message}');
      return false;
    }
  }

  Future<String?> capturePhotoBase64() async {
    try {
      return await _channel.invokeMethod<String>('capturePhotoBase64');
    } on MissingPluginException {
      return null;
    } on PlatformException catch (e) {
      debugPrint('DeviceFeaturesService: camera capture error: ${e.message}');
      return null;
    }
  }
}
