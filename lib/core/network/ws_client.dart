import 'dart:async';
import 'dart:convert';
import 'package:uuid/uuid.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../env/env_config.dart';

/// Pure streaming WebSocket client matching Section 8 of `auction_app.md`.
///
/// - Endpoint: `ws://<host>/ws/rooms/{roomId}`
/// - First frame sent after connect is always `AUTH` with the Bearer access token.
/// - No polling: events are pushed directly over the open stream.
/// - Automatically refreshes the access token and reconnects once on `AUTH_FAILED`.
class AuctionWsClient {
  AuctionWsClient({
    required EnvConfig envConfig,
    this.onRefreshToken,
    this.onSessionExpired,
  }) : _envConfig = envConfig;

  final EnvConfig _envConfig;
  final Future<String?> Function()? onRefreshToken;
  final void Function()? onSessionExpired;

  final _uuid = const Uuid();
  final _eventsController = StreamController<Map<String, dynamic>>.broadcast();

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;

  int? _activeRoomId;
  bool _retriedAuthRefresh = false;
  bool _refreshingAndReconnecting = false;
  bool _manuallyClosed = false;
  bool _disposed = false;

  /// Offset (`serverTime - deviceTime`) used for accurate countdown timers.
  Duration _serverTimeOffset = Duration.zero;
  Duration get serverTimeOffset => _serverTimeOffset;

  Stream<Map<String, dynamic>> get events => _eventsController.stream;

  void connect({required int roomId, required String accessToken}) {
    _manuallyClosed = false;
    _activeRoomId = roomId;
    _openSocket(roomId: roomId, accessToken: accessToken);
  }

  void _openSocket({required int roomId, required String accessToken}) {
    _closeChannelOnly();
    final uri = _envConfig.roomWebSocketUri(roomId);
    _channel = WebSocketChannel.connect(uri);

    _subscription = _channel!.stream.listen(
      (raw) {
        if (raw is! String || _disposed) return;
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        _updateServerClockOffset(decoded);

        final type = decoded['type'];
        if (type == 'SNAPSHOT') {
          _retriedAuthRefresh = false;
        } else if (type == 'AUTH_FAILED') {
          unawaited(_handleAuthFailed(decoded));
          return;
        }

        _eventsController.add(decoded);
      },
      onError: (Object err) {
        if (_disposed || _manuallyClosed) return;
        _eventsController.add({
          'type': 'ERROR',
          'code': 'WS_ERROR',
          'message': err.toString(),
        });
      },
      onDone: () {
        if (_disposed || _manuallyClosed || _refreshingAndReconnecting) return;
        _eventsController.add({'type': 'DISCONNECTED'});
      },
    );

    authenticate(accessToken);
  }

  Future<void> _handleAuthFailed(Map<String, dynamic> event) async {
    final roomId = _activeRoomId;
    final refreshFn = onRefreshToken;

    // Only attempt silent refresh once per failure cycle to prevent loops.
    if (roomId == null ||
        refreshFn == null ||
        _retriedAuthRefresh ||
        _refreshingAndReconnecting ||
        _manuallyClosed ||
        _disposed) {
      if (!_disposed) _eventsController.add(event);
      return;
    }

    _retriedAuthRefresh = true;
    _refreshingAndReconnecting = true;
    _closeChannelOnly();

    try {
      final newAccessToken = await refreshFn();
      if (_disposed || _manuallyClosed) return;

      if (newAccessToken != null && newAccessToken.isNotEmpty) {
        _openSocket(roomId: roomId, accessToken: newAccessToken);
      } else {
        onSessionExpired?.call();
        if (!_disposed) _eventsController.add(event);
      }
    } catch (_) {
      if (!_disposed) _eventsController.add(event);
    } finally {
      _refreshingAndReconnecting = false;
    }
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

  void _closeChannelOnly() {
    _subscription?.cancel();
    _subscription = null;
    _channel?.sink.close();
    _channel = null;
  }

  void disconnect() {
    _manuallyClosed = true;
    _closeChannelOnly();
  }

  void dispose() {
    _disposed = true;
    disconnect();
    _eventsController.close();
  }
}
