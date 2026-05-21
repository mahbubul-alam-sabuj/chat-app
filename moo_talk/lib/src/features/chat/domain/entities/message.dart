class Message {
  final int id;
  final int conversationId;
  final int fromUserId;
  final int? toUserId;
  final String content;
  final DateTime createdAt;
  final String status;

  Message({
    required this.id,
    required this.conversationId,
    required this.fromUserId,
    this.toUserId,
    required this.content,
    required this.createdAt,
    this.status = 'SYNCED',
  });

  factory Message.fromJson(Map<String, dynamic> json) {
    int toInt(dynamic val) {
      if (val == null) return 0;
      if (val is int) return val;
      if (val is String) return int.tryParse(val) ?? 0;
      if (val is double) return val.toInt();
      return 0;
    }

    DateTime parseDate(dynamic val) {
      if (val == null) return DateTime.now().toLocal();
      if (val is String) {
        var stringValue = val;
        final hasOffset = RegExp(r'(Z|[+-]\d{2}:\d{2})$').hasMatch(stringValue);
        if (!hasOffset) {
          stringValue = '${stringValue}Z';
        }
        final parsed = DateTime.tryParse(stringValue) ?? DateTime.now();
        return parsed.toLocal();
      }
      if (val is int) {
        final parsed = val > 100000000000
            ? DateTime.fromMillisecondsSinceEpoch(val)
            : DateTime.fromMillisecondsSinceEpoch(val * 1000);
        return parsed.toLocal();
      }
      return DateTime.now().toLocal();
    }

    final Map<String, dynamic> data = (json['message'] is Map)
        ? (json['message'] as Map<String, dynamic>)
        : json;

    print('Parsing Message: $data');

    final message = Message(
      id: toInt(
        data['messageId'] ??
            data['id'] ??
            data['remoteId'] ??
            data['remote_id'],
      ),
      conversationId: toInt(data['conversationId'] ?? data['conversation_id']),
      fromUserId: toInt(data['fromUserId'] ?? data['from_user_id']),
      toUserId: (data['toUserId'] ?? data['to_user_id']) is int
          ? (data['toUserId'] ?? data['to_user_id']) as int?
          : (data['toUserId'] ?? data['to_user_id']) is String
          ? int.tryParse((data['toUserId'] ?? data['to_user_id']) as String)
          : null,
      content: (data['content'] ?? '') as String,
      createdAt: parseDate(data['createdAt'] ?? data['created_at']),
      status: (data['status'] ?? 'SYNCED') as String,
    );
    return message;
  }

  factory Message.optimistic({
    required int tempId,
    required int conversationId,
    required int fromUserId,
    required String content,
  }) {
    return Message(
      id: tempId,
      conversationId: conversationId,
      fromUserId: fromUserId,
      toUserId: null,
      content: content,
      createdAt: DateTime.now(),
      status: 'sending',
    );
  }

  Message copyWith({int? id, int? toUserId, String? status}) {
    return Message(
      id: id ?? this.id,
      conversationId: conversationId,
      fromUserId: fromUserId,
      toUserId: toUserId ?? this.toUserId,
      content: content,
      createdAt: createdAt,
      status: status ?? this.status,
    );
  }
}
