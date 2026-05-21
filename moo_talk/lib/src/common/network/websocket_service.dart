import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../constants.dart';

class WebSocketService {
  WebSocketService({required this.token});

  final String token;

  WebSocketChannel? _channel;
  StreamController<Map<String, dynamic>>? _controller;
  Timer? _heartbeatTimer;
  Timer? _reconnectTimer;
  bool _disposed = false;
  int _reconnectDelay = 1;

  Stream<Map<String, dynamic>> get events {
    _controller ??= StreamController<Map<String, dynamic>>.broadcast();
    return _controller!.stream;
  }

  void connect() {
    if (_disposed) return;
    _controller ??= StreamController<Map<String, dynamic>>.broadcast();

    final wsUrl = AppConstants.wsBaseUrl;
    final uri = Uri.parse('$wsUrl/ws?token=$token');

    try {
      _channel = IOWebSocketChannel.connect(uri);
      _reconnectDelay = 1;

      _channel!.ready
          .then((_) {
            _controller?.add({'type': 'connection.established'});
          })
          .catchError((_) {});

      _channel!.stream.listen(
        (raw) {
          try {
            final data = jsonDecode(raw as String) as Map<String, dynamic>;
            _controller!.add(data);
          } catch (_) {}
        },
        onDone: _handleDisconnect,
        onError: (_) => _handleDisconnect(),
        cancelOnError: false,
      );

      _startHeartbeat();
    } catch (_) {
      _scheduleReconnect();
    }
  }

  void send(Map<String, dynamic> payload) {
    try {
      _channel?.sink.add(jsonEncode(payload));
    } catch (_) {}
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      send({'type': 'ping'});
    });
  }

  void _handleDisconnect() {
    _heartbeatTimer?.cancel();
    _channel = null;
    if (!_disposed) _scheduleReconnect();
  }

  void _scheduleReconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(Duration(seconds: _reconnectDelay), () {
      if (!_disposed) {
        _reconnectDelay = (_reconnectDelay * 2).clamp(1, 30);
        connect();
      }
    });
  }

  void dispose() {
    _disposed = true;
    _heartbeatTimer?.cancel();
    _reconnectTimer?.cancel();
    _channel?.sink.close();
    _controller?.close();
  }
}
