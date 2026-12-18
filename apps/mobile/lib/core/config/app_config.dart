import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppEnv { dev, staging, prod }

/// Build-time settings, passed with `--dart-define` (see apps/mobile/README.md).
class AppConfig {
  const AppConfig({required this.env, required this.apiBaseUrl});

  /// Reads `APP_ENV` and `API_BASE_URL`. In dev, a missing URL falls back to
  /// the API running on this computer; staging and prod must set it.
  factory AppConfig.fromEnvironment() {
    const envName = String.fromEnvironment('APP_ENV', defaultValue: 'dev');
    const url = String.fromEnvironment('API_BASE_URL');
    final env = AppEnv.values.firstWhere(
      (e) => e.name == envName,
      orElse: () => throw StateError('Unknown APP_ENV "$envName"'),
    );
    if (url.isEmpty && env != AppEnv.dev) {
      throw StateError('API_BASE_URL is required when APP_ENV=$envName');
    }
    return AppConfig(env: env, apiBaseUrl: url.isNotEmpty ? url : _devUrl());
  }

  final AppEnv env;
  final String apiBaseUrl;

  bool get isDev => env == AppEnv.dev;

  /// The Android emulator reaches this Mac at 10.0.2.2; the iOS simulator
  /// shares the Mac's network. A real phone needs the Mac's Wi-Fi address.
  static String _devUrl() {
    if (!kIsWeb && Platform.isAndroid) return 'http://10.0.2.2:3000';
    return 'http://localhost:3000';
  }
}

/// Overridden in `main.dart` with the real config.
final appConfigProvider = Provider<AppConfig>(
  (ref) => throw UnimplementedError('appConfigProvider must be overridden'),
);
