/// Native Android Device Feature Integration via MethodChannel (ADR-007).
/// Provides GPS Location capture, Android ConnectivityManager status,
/// Camera/Photo capture, and Local Notification delivery without adding
/// third-party pubspec plugins that could regress AGP 9.1.1 compatibility.
library;

import 'dart:async';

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
  static const EventChannel _connectivityEventChannel = EventChannel(
    'com.smartinventory/connectivity_events',
  );

  /// Continuous native Android connectivity stream backed by
  /// `ConnectivityManager.registerDefaultNetworkCallback` (DEF-02).
  /// Gracefully degrades to an empty stream when running in headless tests.
  Stream<bool> get nativeConnectivityStream {
    try {
      return _connectivityEventChannel
          .receiveBroadcastStream()
          .where((event) => event is bool)
          .cast<bool>()
          .handleError((Object error) {
            debugPrint(
              'DeviceFeaturesService: native connectivity stream unavailable ($error)',
            );
          });
    } on MissingPluginException {
      return const Stream<bool>.empty();
    } on PlatformException {
      return const Stream<bool>.empty();
    }
  }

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

  /// Opens the native Android Gallery / Photo Picker and returns a JPEG
  /// Base64-encoded image string (downscaled safely on-device for upload).
  Future<String?> pickPhotoFromGalleryBase64() async {
    try {
      return await _channel.invokeMethod<String>('pickImageFromGalleryBase64');
    } on MissingPluginException {
      return null;
    } on PlatformException catch (e) {
      debugPrint('DeviceFeaturesService: gallery pick error: ${e.message}');
      return null;
    }
  }
}
