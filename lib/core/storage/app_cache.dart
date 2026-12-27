import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/auth/data/models/auth_models.dart';
import '../../features/rooms/data/models/room_models.dart';
import '../../features/tournaments/data/models/tournament_models.dart';

/// Persistent local cache for data that does not change instantaneously.
///
/// Populated on app startup and updated only when the user manually refreshes
/// (or on logout/account deletion, which clears it).
class AppCache {
  AppCache(this._prefs);

  final SharedPreferences _prefs;

  static const _userKey = 'cache_user_profile';
  static const _roomsKey = 'cache_my_rooms';
  static const _tournamentsKey = 'cache_tournaments';

  static Future<AppCache> create() async {
    final prefs = await SharedPreferences.getInstance();
    return AppCache(prefs);
  }

  // ---- User / Profile ----

  UserModel? readUser() {
    final raw = _prefs.getString(_userKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return UserModel.fromJson(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> writeUser(UserModel user) async {
    await _prefs.setString(_userKey, jsonEncode(user.toJson()));
  }

  // ---- Rooms ----

  List<RoomSummaryModel> readRooms() {
    final raw = _prefs.getString(_roomsKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map>()
          .map((e) => RoomSummaryModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> writeRooms(List<RoomSummaryModel> rooms) async {
    await _prefs.setString(
      _roomsKey,
      jsonEncode(rooms.map((r) => r.toJson()).toList()),
    );
  }

  // ---- Tournaments ----

  List<TournamentModel> readTournaments() {
    final raw = _prefs.getString(_tournamentsKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map>()
          .map((e) => TournamentModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> writeTournaments(List<TournamentModel> tournaments) async {
    await _prefs.setString(
      _tournamentsKey,
      jsonEncode(tournaments.map((t) => t.toJson()).toList()),
    );
  }

  // ---- Clear on logout / delete account ----

  Future<void> clearAll() async {
    await Future.wait([
      _prefs.remove(_userKey),
      _prefs.remove(_roomsKey),
      _prefs.remove(_tournamentsKey),
    ]);
  }
}
