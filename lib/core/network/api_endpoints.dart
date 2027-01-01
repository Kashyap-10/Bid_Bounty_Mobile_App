/// Centralized REST & WebSocket endpoint constants matching `auction_app.md`.
class ApiEndpoints {
  ApiEndpoints._();

  // Health
  static const String health = '/actuator/health';

  // Auth (public)
  static const String requestOtp = '/api/v1/auth/otp/request';
  static const String verifyOtp = '/api/v1/auth/otp/verify';
  static const String refreshToken = '/api/v1/auth/refresh';
  static const String logout = '/api/v1/auth/logout';

  // Profile & devices
  static const String me = '/api/v1/me';
  static const String meDevices = '/api/v1/me/devices';

  // Tournaments
  static const String tournaments = '/api/v1/tournaments';

  // Rooms
  static const String rooms = '/api/v1/rooms';
  static const String joinRoom = '/api/v1/rooms/join';
  static String roomDetail(int roomId) => '/api/v1/rooms/$roomId';
  static String archiveRoom(int roomId) => '/api/v1/rooms/$roomId/archive';
  static String removeRoomMember(int roomId, int memberId) =>
      '/api/v1/rooms/$roomId/members/$memberId';

  // Pool, squads, standings & match detail
  static String roomPool(int roomId) => '/api/v1/rooms/$roomId/pool';
  static String roomSquads(int roomId) => '/api/v1/rooms/$roomId/squads';
  static String roomStandings(int roomId) => '/api/v1/rooms/$roomId/standings';
  static String roomMatchDetail(int roomId, int matchId) =>
      '/api/v1/rooms/$roomId/matches/$matchId';
}
