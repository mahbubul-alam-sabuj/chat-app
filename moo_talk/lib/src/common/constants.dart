import 'dart:io';

class AppConstants {
  AppConstants._();

  static String backendBaseUrl = Platform.isAndroid
      ? 'http://10.0.2.2:8000'
      : 'http://localhost:8000';
  static String wsBaseUrl = Platform.isAndroid
      ? 'ws://10.0.2.2:8000'
      : 'ws://localhost:8000';
  static const appName = 'Moo Talk';
}
