import 'dart:async';
import 'dart:convert';
import 'package:uuid/uuid.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../config.dart';

class AuctionWsService {
  WebSocketChannel? _channel;
  final _eventsController = StreamController<Map<String, dynamic>>.broadcast();
  final _uuid = const Uuid();

  Stream<Map<String, dynamic>> get events => _eventsController.stream;

  void connect({required String jwt, required String roomId}) {
    disconnect();
    final uri = Uri.parse('${AppConfig.auctionWsUrl}?jwt=$jwt');
    _channel = WebSocketChannel.connect(uri);
    _channel!.stream.listen(
      (raw) {
        final decoded = jsonDecode(raw as String) as Map<String, dynamic>;
        _eventsController.add(decoded);
      },
      onError: (err) => _eventsController.add({'type': 'error', 'reason': err.toString()}),
      onDone: () => _eventsController.add({'type': 'disconnected'}),
    );
    send({'type': 'join', 'roomId': roomId});
  }

  void send(Map<String, dynamic> payload) {
    _channel?.sink.add(jsonEncode(payload));
  }

  void placeBid({required String lotId, required int amount}) {
    send({
      'type': 'bid',
      'lotId': lotId,
      'amount': amount,
      'requestId': _uuid.v4(),
    });
  }

  void skipLot(String lotId) => send({'type': 'skip', 'lotId': lotId});
  void startAuction() => send({'type': 'start'});
  void pauseAuction() => send({'type': 'pause'});
  void resumeAuction() => send({'type': 'resume'});

  void disconnect() {
    _channel?.sink.close();
    _channel = null;
  }
}
