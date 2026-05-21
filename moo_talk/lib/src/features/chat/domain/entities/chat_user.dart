class ChatUser {
  final int id;
  final String name;
  final String? avatarUrl;
  final bool online;
  final DateTime? lastSeenAt;

  ChatUser({
    required this.id,
    required this.name,
    this.avatarUrl,
    this.online = false,
    this.lastSeenAt,
  });

  factory ChatUser.fromJson(Map<String, dynamic> json) {
    DateTime? lastSeen;
    final rawLastSeen = json['lastSeenAt'];
    if (rawLastSeen is String) {
      lastSeen = DateTime.tryParse(rawLastSeen);
    } else if (rawLastSeen is DateTime) {
      lastSeen = rawLastSeen;
    }

    return ChatUser(
      id: json['id'] as int,
      name: json['name'] as String,
      avatarUrl: json['avatarUrl'] as String?,
      online: json['online'] as bool? ?? false,
      lastSeenAt: lastSeen,
    );
  }
}
