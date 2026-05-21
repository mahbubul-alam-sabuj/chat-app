import 'package:isar/isar.dart';

part 'local_message.g.dart';

@Collection()
class LocalMessage {
  Id id = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  late int remoteId;

  @Index()
  late int conversationId;

  late int fromUserId;

  late int? toUserId;

  late String content;

  @Index()
  late DateTime createdAt;

  late String status;
}
