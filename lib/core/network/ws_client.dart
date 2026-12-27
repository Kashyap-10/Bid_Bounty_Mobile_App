import 'dart:async';
import 'dart:convert';
import 'package:uuid/uuid.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../env/env_config.dart';

/// WebSocket client matching Section 8 of `auction_app.md`.
///
/// Endpoint: `ws://<host>/ws/rooms/{roomId}`
/// First frame sent after connect is always `AUTH` with the Bearer access token.
class AuctionWsClient {
  AuctionWsClient({required EnvConfig envConfig}) : _envConfig = envConfig;

  final EnvConfig _envConfig;
  final _uuid = const Uuid();
  final _eventsController = StreamController<Map<String, dynamic>>.broadcast();

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;

  /// Offset (`serverTime - deviceTime`) used for accurate countdown timers.
  Duration _serverTimeOffset = Duration.zero;
  Duration get serverTimeOffset => _serverTimeOffset;

  Stream<Map<String, dynamic>> get events => _eventsController.stream;

  void connect({required int roomId, required String accessToken}) {
    disconnect();
    final uri = _envConfig.roomWebSocketUri(roomId);
    _channel = WebSocketChannel.connect(uri);

    _subscription = _channel!.stream.listen(
      (raw) {
        if (raw is! String) return;
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        _updateServerClockOffset(decoded);
        _eventsController.add(decoded);
      },
      onError: (Object err) {
        _eventsController.add({
          'type': 'ERROR',
          'code': 'WS_ERROR',
          'message': err.toString(),
        });
      },
      onDone: () {
        _eventsController.add({'type': 'DISCONNECTED'});
      },
    );

    authenticate(accessToken);
  }

  void _updateServerClockOffset(Map<String, dynamic> event) {
    final rawTime = event['serverNow'] ?? event['serverTime'];
    if (rawTime is String) {
      final serverTime = DateTime.tryParse(rawTime);
      if (serverTime != null) {
        _serverTimeOffset = serverTime.difference(DateTime.now().toUtc());
      }
    }
  }

  /// Current estimated server UTC time.
  DateTime get estimatedServerNow =>
      DateTime.now().toUtc().add(_serverTimeOffset);

  void send(Map<String, dynamic> payload) {
    _channel?.sink.add(jsonEncode(payload));
  }

  void authenticate(String accessToken) {
    send({'type': 'AUTH', 'token': accessToken});
  }

  void startAuction() => send({'type': 'START'});
  void pauseAuction() => send({'type': 'PAUSE'});
  void resumeAuction() => send({'type': 'RESUME'});

  void placeBid({required int lotId, required int amount}) {
    send({
      'type': 'BID',
      'lotId': lotId,
      'amount': amount,
      'requestId': _uuid.v4(),
    });
  }

  void skipLot(int lotId) {
    send({'type': 'SKIP', 'lotId': lotId});
  }

  void disconnect() {
    _subscription?.cancel();
    _subscription = null;
    _channel?.sink.close();
    _channel = null;
  }

  void dispose() {
    disconnect();
    _eventsController.close();
  }
}
