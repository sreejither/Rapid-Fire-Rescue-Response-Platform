import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:shared_preferences/shared_preferences.dart';

typedef SocketEventCallback = void Function(dynamic data);

class SocketService {
  static IO.Socket? _socket;
  static bool _connected = false;

  static const String _serverUrl = kIsWeb ? 'http://localhost:3000' : 'http://10.0.2.2:3000';

  static bool get isConnected => _connected;

  static Future<void> connect() async {
    if (_connected) return;
    final prefs = await SharedPreferences.getInstance();
    final stationId = prefs.getString('station_id');
    if (stationId == null) return;

    _socket = IO.io(
      _serverUrl,
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .build(),
    );

    _socket!.connect();

    _socket!.onConnect((_) {
      _connected = true;
      debugPrint('✅ Station socket connected');
      // Join station room
      _socket!.emit('join-station', {'stationId': stationId});
    });

    _socket!.onDisconnect((_) {
      _connected = false;
      debugPrint('❌ Station socket disconnected');
    });

    _socket!.onConnectError((err) {
      debugPrint('Socket connect error: $err');
    });
  }

  static void on(String event, SocketEventCallback callback) {
    _socket?.on(event, callback);
  }

  static void off(String event) {
    _socket?.off(event);
  }

  static void disconnect() {
    _socket?.disconnect();
    _connected = false;
  }
}
