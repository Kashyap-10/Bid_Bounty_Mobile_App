import '../../data/models/tournament_models.dart';

abstract class TournamentRepository {
  Future<List<TournamentModel>> listActiveTournaments();
}
