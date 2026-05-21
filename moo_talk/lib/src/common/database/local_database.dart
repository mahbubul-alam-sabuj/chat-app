import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';

import 'models/local_conversation.dart';
import 'models/local_message.dart';

final isarProvider = Provider<Isar>((ref) {
  throw UnimplementedError(
    'Isar has not been initialized. Call initialize() in main.',
  );
});

class LocalDatabase {
  static late final Isar _isar;

  static Isar get isar => _isar;

  static Future<void> initialize() async {
    final dir = await getApplicationDocumentsDirectory();
    _isar = await Isar.open([
      LocalConversationSchema,
      LocalMessageSchema,
    ], directory: dir.path);
  }

  static Future<void> clearAll() async {
    await _isar.writeTxn(() async {
      await _isar.localMessages.clear();
      await _isar.localConversations.clear();
    });
  }
}
