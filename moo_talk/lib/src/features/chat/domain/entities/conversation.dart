class Conversation {
  final int id;
  final String title;
  final String lastMessage;
  final int unreadCount;
  final bool isGroup;

  final Map<int, String> participants;

  Conversation({
    required this.id,
    required this.title,
    required this.lastMessage,
    required this.unreadCount,
    this.isGroup = false,
    this.participants = const {},
  });

  factory Conversation.fromJson(Map<String, dynamic> json) {
    int toInt(dynamic val) {
      if (val == null) return 0;
      if (val is int) return val;
      if (val is String) return int.tryParse(val) ?? 0;
      return 0;
    }

    final isGroup = (json['isGroup'] ?? json['is_group']) as bool? ?? false;
    String title;
    final participantsMap = <int, String>{};

    if (isGroup) {
      title = (json['name'] ?? json['title']) as String? ?? 'Group Chat';
      final rawList =
          (json['participants'] ?? json['members']) as List<dynamic>?;
      if (rawList != null) {
        for (final p in rawList) {
          final uid = toInt(p['userId'] ?? p['id'] ?? p['user_id']);
          final name = p['name'] as String? ?? p['username'] as String?;
          if (uid != 0 && name != null) participantsMap[uid] = name;
        }
      }
    } else {
      final contact =
          (json['contact'] ?? json['other_user']) as Map<String, dynamic>?;
      title =
          contact?['name'] as String? ??
          contact?['username'] as String? ??
          'Unknown';
      final uid = toInt(
        contact?['userId'] ?? contact?['id'] ?? contact?['user_id'],
      );
      final name =
          contact?['name'] as String? ?? contact?['username'] as String?;
      if (uid != 0 && name != null) participantsMap[uid] = name;
    }

    final lastMsg =
        (json['lastMessage'] ?? json['last_message']) as Map<String, dynamic>?;
    final lastMessage = (lastMsg?['content'] ?? '') as String;

    print('Parsing Conversation: $json');

    return Conversation(
      id: toInt(json['conversationId'] ?? json['id']),
      title: title,
      lastMessage: lastMessage,
      unreadCount: toInt(json['unreadCount'] ?? json['unread_count']),
      isGroup: isGroup,
      participants: participantsMap,
    );
  }
}
