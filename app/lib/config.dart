import 'package:flutter/foundation.dart';

/// Override at run time for a real phone:
/// flutter run --dart-define=API_URL=http://192.168.1.50:3000
String get baseUrl {
  const override = String.fromEnvironment('API_URL');
  if (override.isNotEmpty) return override;
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:3000'; // Android emulator -> your laptop
  }
  return 'http://localhost:3000';
}
