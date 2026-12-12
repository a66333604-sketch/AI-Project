import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';

enum AppPermissionOutcome {
  granted,
  denied,
  permanentlyDenied,
}

/// Android SDK-aware runtime permission handler.
///
/// - On Android 10+ (API 29+), app-scoped document exports and system share sheets
///   do not require legacy WRITE_EXTERNAL_STORAGE.
/// - On Android 9 and below (API <= 28), requests runtime [Permission.storage].
/// - On Android 13+ (API 33+), optionally supports [Permission.notification] for
///   export status alerts without blocking file export if declined.
class PermissionService {
  PermissionService({DeviceInfoPlugin? deviceInfo})
      : _deviceInfo = deviceInfo ?? DeviceInfoPlugin();

  final DeviceInfoPlugin _deviceInfo;
  int? _cachedAndroidSdkInt;

  Future<int> _getAndroidSdkInt() async {
    if (_cachedAndroidSdkInt != null) return _cachedAndroidSdkInt!;
    if (!Platform.isAndroid) return 34;
    final info = await _deviceInfo.androidInfo;
    _cachedAndroidSdkInt = info.version.sdkInt;
    return _cachedAndroidSdkInt!;
  }

  /// Ensures the app has the necessary permission to export & store a PDF report.
  Future<AppPermissionOutcome> ensureReportExportPermission() async {
    if (!Platform.isAndroid) return AppPermissionOutcome.granted;

    final sdkInt = await _getAndroidSdkInt();

    // Android 10+ (API 29+): Scoped Storage allows writing into app-specific
    // documents/external files and sharing via FileProvider with zero legacy storage prompts.
    if (sdkInt >= 29) {
      return AppPermissionOutcome.granted;
    }

    // Legacy Android (API 24..28): request runtime storage permission.
    final status = await Permission.storage.status;
    if (status.isGranted) return AppPermissionOutcome.granted;

    final requested = await Permission.storage.request();
    if (requested.isGranted) return AppPermissionOutcome.granted;
    if (requested.isPermanentlyDenied) {
      return AppPermissionOutcome.permanentlyDenied;
    }
    return AppPermissionOutcome.denied;
  }

  /// Optional notification permission check for Android 13+ (API 33+).
  Future<AppPermissionOutcome> requestNotificationPermissionIfApplicable() async {
    if (!Platform.isAndroid) return AppPermissionOutcome.granted;
    final sdkInt = await _getAndroidSdkInt();
    if (sdkInt < 33) return AppPermissionOutcome.granted;

    final status = await Permission.notification.status;
    if (status.isGranted) return AppPermissionOutcome.granted;

    final requested = await Permission.notification.request();
    if (requested.isGranted) return AppPermissionOutcome.granted;
    if (requested.isPermanentlyDenied) {
      return AppPermissionOutcome.permanentlyDenied;
    }
    return AppPermissionOutcome.denied;
  }

  Future<bool> openSettings() => openAppSettings();
}
