import 'package:isar/isar.dart';

part 'local_conversation.g.dart';

@Collection()
class LocalConversation {
  Id id = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  late int remoteId;

  late String title;

  late String lastMessage;

  late int unreadCount;

  late bool isGroup;

  List<int> participantIds = [];

  late DateTime lastSyncedAt;
}
