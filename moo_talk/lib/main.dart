import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_options.dart';
import 'src/common/notifications/firebase_notifications.dart';

export 'src/app.dart';

import 'src/app.dart';
import 'src/common/database/local_database.dart';
import 'src/common/network/token_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  unawaited(NotificationManager.initialize());
  await LocalDatabase.initialize();

  final prefs = await SharedPreferences.getInstance();
  final initialToken = prefs.getString(kAuthTokenKey);
  runApp(
    ProviderScope(
      overrides: [
        tokenProvider.overrideWith(
          (_) => TokenNotifier(initialToken: initialToken),
        ),
        isarProvider.overrideWithValue(LocalDatabase.isar),
      ],
      child: const MooTalkApp(),
    ),
  );
}
