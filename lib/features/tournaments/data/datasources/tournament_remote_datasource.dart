import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../models/tournament_models.dart';

class TournamentRemoteDataSource {
  TournamentRemoteDataSource(this._client);

  final DioClient _client;

  Future<List<TournamentModel>> listActiveTournaments() async {
    final res = await _client.get<List<dynamic>>(ApiEndpoints.tournaments);
    final raw = res.data ?? const [];
    return raw
        .whereType<Map>()
        .map((e) => TournamentModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }
}
