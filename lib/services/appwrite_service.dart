import 'dart:convert';
import 'dart:math';
import 'package:appwrite/appwrite.dart';
import 'package:appwrite/enums.dart';
import '../config.dart';

class AppwriteService {
  static final AppwriteService instance = AppwriteService._();

  late final Client client;
  late final Account account;
  late final Databases databases;
  late final Functions functions;

  AppwriteService._() {
    client = Client()
      ..setEndpoint(AppConfig.appwriteEndpoint)
      ..setProject(AppConfig.appwriteProjectId);
    account = Account(client);
    databases = Databases(client);
    functions = Functions(client);
  }

  String normalizePhone(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[\s\-()]'), '');
    if (RegExp(r'^\d{10}$').hasMatch(cleaned)) {
      return '+91$cleaned';
    }
    return cleaned;
  }

  Future<Map<String, dynamic>> _callOtpFunction(
    Map<String, dynamic> payload,
  ) async {
    final execution = await functions.createExecution(
      functionId: AppConfig.phoneOtpFunctionId,
      body: jsonEncode(payload),
      xasync: false,
      method: ExecutionMethod.pOST,
      headers: const {'Content-Type': 'application/json'},
    );

    final decoded = execution.responseBody.isEmpty
        ? <String, dynamic>{}
        : Map<String, dynamic>.from(
            jsonDecode(execution.responseBody) as Map,
          );

    if (execution.responseStatusCode >= 400 || decoded['ok'] == false) {
      throw Exception(
        decoded['error']?.toString() ??
            'OTP request failed (${execution.responseStatusCode}).',
      );
    }
    return decoded;
  }

  Future<String> sendPhoneOtp(String phone) async {
    final normalized = normalizePhone(phone);
    final res = await _callOtpFunction({
      'action': 'send',
      'phone': normalized,
    });
    return res['phone']?.toString() ?? normalized;
  }

  Future<void> verifyPhoneOtp(String phone, String secret) async {
    final normalized = normalizePhone(phone);
    final res = await _callOtpFunction({
      'action': 'verify',
      'phone': normalized,
      'otp': secret.trim(),
    });
    final tokenId = res['tokenId']?.toString();
    final tokenSecret = res['secret']?.toString();
    if (tokenId == null || tokenSecret == null) {
      throw Exception('Invalid response from OTP verification function.');
    }
    await account.createSession(tokenId: tokenId, secret: tokenSecret);
  }

  Future<String> createAuctionJwt() async {
    final jwt = await account.createJWT();
    return jwt.jwt;
  }

  Future<String> currentUserId() async {
    final user = await account.get();
    return user.$id;
  }

  Future<void> saveProfile({required String name, required String phone}) async {
    final userId = await currentUserId();
    final existing = await databases.listDocuments(
      databaseId: AppConfig.databaseId,
      collectionId: 'profiles',
      queries: [Query.equal('userId', userId)],
    );
    if (existing.documents.isEmpty) {
      await databases.createDocument(
        databaseId: AppConfig.databaseId,
        collectionId: 'profiles',
        documentId: ID.unique(),
        data: {'userId': userId, 'name': name, 'phone': phone},
      );
    } else {
      await databases.updateDocument(
        databaseId: AppConfig.databaseId,
        collectionId: 'profiles',
        documentId: existing.documents.first.$id,
        data: {'name': name},
      );
    }
  }

  Future<String> createRoom({
    required String name,
    required String tournamentId,
    required int maxMembers,
    required int wallet,
    required int squadSize,
    required String teamName,
  }) async {
    final userId = await currentUserId();
    final inviteCode = _generateInviteCode();

    // Freeze tournament categories into rulesSnapshot
    final cats = await databases.listDocuments(
      databaseId: AppConfig.databaseId,
      collectionId: 'categories',
      queries: [Query.equal('tournamentId', tournamentId)],
    );
    final categoriesJson = cats.documents
        .map((d) => {
              'code': d.data['code'],
              'order': d.data['order'],
              'basePrice': d.data['basePrice'],
              'increment': d.data['increment'],
            })
        .toList();
    final lowestBase = categoriesJson.isEmpty
        ? 1
        : categoriesJson
            .map((c) => (c['basePrice'] as num).toInt())
            .reduce(min);

    final room = await databases.createDocument(
      databaseId: AppConfig.databaseId,
      collectionId: 'rooms',
      documentId: ID.unique(),
      data: {
        'name': name,
        'tournamentId': tournamentId,
        'creatorId': userId,
        'maxMembers': maxMembers,
        'wallet': wallet,
        'squadSize': squadSize,
        'inviteCode': inviteCode,
        'status': 'waiting',
        'rulesSnapshot': jsonEncode({
          'categories': categoriesJson,
          'lowestBasePrice': lowestBase,
        }),
      },
    );

    await databases.createDocument(
      databaseId: AppConfig.databaseId,
      collectionId: 'members',
      documentId: ID.unique(),
      data: {
        'roomId': room.$id,
        'userId': userId,
        'teamName': teamName,
        'balance': wallet,
        'squadCount': 0,
      },
    );

    return room.$id;
  }

  Future<String> joinRoom({
    required String inviteCode,
    required String teamName,
  }) async {
    final userId = await currentUserId();
    final rooms = await databases.listDocuments(
      databaseId: AppConfig.databaseId,
      collectionId: 'rooms',
      queries: [Query.equal('inviteCode', inviteCode.trim().toUpperCase())],
    );
    if (rooms.documents.isEmpty) {
      throw Exception('Room not found for invite code.');
    }
    final room = rooms.documents.first;
    if (room.data['status'] != 'waiting') {
      throw Exception('Auction has already started or closed.');
    }

    await databases.createDocument(
      databaseId: AppConfig.databaseId,
      collectionId: 'members',
      documentId: ID.unique(),
      data: {
        'roomId': room.$id,
        'userId': userId,
        'teamName': teamName,
        'balance': room.data['wallet'],
        'squadCount': 0,
      },
    );
    return room.$id;
  }

  Future<void> deleteAccount() async {
    await account.deleteSessions();
  }

  String _generateInviteCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rand = Random.secure();
    return List.generate(6, (_) => chars[rand.nextInt(chars.length)]).join();
  }
}
