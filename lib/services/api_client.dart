import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../core/app_constants.dart';
import '../l10n/app_strings.dart';
import '../models/app_bootstrap.dart';
import '../models/auth_session.dart';
import '../models/custom_test_progress_summary.dart';
import '../models/mistake_question.dart';
import '../models/topic_progress_summary.dart';
import '../models/video_lesson.dart';
import '../models/topic_question.dart';
import '../models/topic_summary.dart';
import '../models/ticket_summary.dart';
import 'offline_cache_store.dart';

class ApiException implements Exception {
  ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => message;
}

class TelegramLoginConfig {
  const TelegramLoginConfig({
    this.codeEnabled = false,
    this.loginEnabled = false,
    this.botEnabled = false,
  });

  final bool codeEnabled;
  final bool loginEnabled;
  final bool botEnabled;

  /// "Telegram orqali kirish" tugmasi: avval (bepul) bot, bo'lmasa Telegram OIDC.
  bool get telegramButton => botEnabled || loginEnabled;

  /// Telefon raqam + kod formasi faqat bot yo'q bo'lganda (bot bo'lsa bitta tugma yetarli).
  bool get showCodeForm => codeEnabled && !botEnabled;
  bool get any => showCodeForm || telegramButton;

  Map<String, dynamic> toJson() => {'codeEnabled': codeEnabled, 'loginEnabled': loginEnabled, 'botEnabled': botEnabled};

  factory TelegramLoginConfig.fromJson(Map<String, dynamic> json) => TelegramLoginConfig(
        codeEnabled: json['codeEnabled'] == true,
        loginEnabled: json['loginEnabled'] == true,
        botEnabled: json['botEnabled'] == true,
      );
}

class TelegramLoginStart {
  const TelegramLoginStart({required this.state, required this.authUrl, this.viaBot = false});

  final String state;
  final String authUrl;
  final bool viaBot;
}

class ApiClient {
  static String _langParam() {
    final code = AppLanguageStore.currentCode;
    return code.isEmpty ? AppLanguageStore.uzLatn : code;
  }

  static Uri _uri(String path, {Map<String, String>? queryParameters}) {
    final params = <String, String>{...?queryParameters, 'lang': _langParam()};
    return Uri.parse('$apiBaseUrl$path').replace(queryParameters: params);
  }

  static Map<String, String> _jsonHeaders({String? accessToken}) {
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (accessToken != null && accessToken.isNotEmpty) {
      headers['Authorization'] = 'Bearer $accessToken';
    }
    return headers;
  }

  static List<Map<String, dynamic>> _mapsFromJsonList(dynamic value) {
    if (value is! List) return const <Map<String, dynamic>>[];
    return value
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  static List<T> _mapModels<T>(
    List<Map<String, dynamic>> value,
    T Function(Map<String, dynamic>) factory,
  ) {
    return value.map(factory).toList();
  }

  static String? _extractRefreshToken(http.Response response) {
    final raw = response.headers['set-cookie'];
    if (raw == null || raw.isEmpty) return null;
    final match = RegExp(r'refresh_token=([^;]+)').firstMatch(raw);
    return match?.group(1);
  }

  static Future<AuthSession> register({
    required String phone,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse('$apiBaseUrl/api/auth/register'),
      headers: _jsonHeaders(),
      body: jsonEncode({'phone': phone, 'password': password}),
    );
    final body = _decodeBody(response);
    if (response.statusCode >= 400) {
      throw Exception(
        body['error']?.toString() ?? 'Ro‘yxatdan o‘tish amalga oshmadi',
      );
    }
    final accessToken = body['accessToken']?.toString();
    final user = body['user'];
    if (accessToken == null || accessToken.isEmpty || user is! Map) {
      throw Exception('Noto‘g‘ri javob keldi');
    }
    return AuthSession(
      accessToken: accessToken,
      refreshToken: _extractRefreshToken(response),
      user: Map<String, dynamic>.from(user),
    );
  }

  // --- Telegram orqali kirish ---------------------------------------------------------------

  static Map<String, dynamic> _telegramBody(http.Response response, String fallbackError) {
    final body = _decodeBody(response);
    if (response.statusCode >= 400) {
      throw ApiException(
        response.statusCode,
        body['error']?.toString() ?? fallbackError,
      );
    }
    return body;
  }

  static AuthSession _sessionFromAuthResponse(http.Response response, Map<String, dynamic> body) {
    final accessToken = body['accessToken']?.toString();
    final user = body['user'];
    if (accessToken == null || accessToken.isEmpty || user is! Map) {
      throw Exception('Noto‘g‘ri javob keldi');
    }
    return AuthSession(
      accessToken: accessToken,
      refreshToken: _extractRefreshToken(response),
      user: Map<String, dynamic>.from(user),
    );
  }

  /// Server qaysi Telegram usullarini sozlagan (eski server yoki xato bo'lsa ikkalasi ham false).
  static Future<TelegramLoginConfig> telegramLoginConfig() async {
    try {
      final response = await http
          .get(Uri.parse('$apiBaseUrl/api/auth/telegram/config'))
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return const TelegramLoginConfig();
      final body = _decodeBody(response);
      return TelegramLoginConfig(
        codeEnabled: body['codeEnabled'] == true,
        loginEnabled: body['loginEnabled'] == true,
        botEnabled: body['botEnabled'] == true,
      );
    } catch (_) {
      return const TelegramLoginConfig();
    }
  }

  /// Telefon raqamga Telegramning rasmiy tasdiqlash xabari orqali kod yuboradi.
  static Future<void> telegramRequestCode(String phone) async {
    final response = await http.post(
      Uri.parse('$apiBaseUrl/api/auth/telegram/request-code'),
      headers: _jsonHeaders(),
      body: jsonEncode({'phone': phone}),
    );
    _telegramBody(response, 'Kod yuborilmadi');
  }

  static Future<AuthSession> telegramVerifyCode({
    required String phone,
    required String code,
  }) async {
    final response = await http.post(
      Uri.parse('$apiBaseUrl/api/auth/telegram/verify-code'),
      headers: _jsonHeaders(),
      body: jsonEncode({'phone': phone, 'code': code}),
    );
    final body = _telegramBody(response, 'Kirish amalga oshmadi');
    return _sessionFromAuthResponse(response, body);
  }

  /// "Telegram orqali kirish": Telegram OIDC havolasi va natijani so'rash uchun `state`.
  static Future<TelegramLoginStart> telegramStartLogin({bool viaBot = false}) async {
    final response = await http.post(
      Uri.parse('$apiBaseUrl/api/auth/telegram/${viaBot ? 'bot' : 'oidc'}/start'),
      headers: _jsonHeaders(),
      body: '{}',
    );
    final body = _telegramBody(response, 'Telegram orqali kirish boshlanmadi');
    final state = body['state']?.toString() ?? '';
    final authUrl = body['authUrl']?.toString() ?? '';
    if (state.isEmpty || authUrl.isEmpty) throw Exception('Noto‘g‘ri javob keldi');
    return TelegramLoginStart(state: state, authUrl: authUrl, viaBot: viaBot);
  }

  /// Tasdiqlanmagan bo'lsa null; tasdiqlangan bo'lsa sessiya; eskirgan/bekor qilingan bo'lsa ApiException(410).
  static Future<AuthSession?> telegramLoginStatus(String state) async {
    final response = await http.get(
      Uri.parse('$apiBaseUrl/api/auth/telegram/oidc/status')
          .replace(queryParameters: {'state': state}),
      headers: _jsonHeaders(),
    );
    final body = _telegramBody(response, 'Tekshirib bo‘lmadi');
    if (body['status'] == 'pending') return null;
    return _sessionFromAuthResponse(response, body);
  }

  static Future<AuthSession> login({
    required String phone,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse('$apiBaseUrl/api/auth/login'),
      headers: _jsonHeaders(),
      body: jsonEncode({'phone': phone, 'password': password}),
    );
    final body = _decodeBody(response);
    if (response.statusCode >= 400) {
      throw Exception(body['error']?.toString() ?? 'Kirish amalga oshmadi');
    }
    final accessToken = body['accessToken']?.toString();
    final user = body['user'];
    if (accessToken == null || accessToken.isEmpty || user is! Map) {
      throw Exception('Noto‘g‘ri javob keldi');
    }
    return AuthSession(
      accessToken: accessToken,
      refreshToken: _extractRefreshToken(response),
      user: Map<String, dynamic>.from(user),
    );
  }

  static Future<void> changePassword({
    required String accessToken,
    String? currentPassword,
    required String newPassword,
  }) async {
    final requestBody = <String, String>{'newPassword': newPassword};
    if (currentPassword != null) {
      requestBody['currentPassword'] = currentPassword;
    }
    final response = await http.post(
      Uri.parse('$apiBaseUrl/api/auth/password-change'),
      headers: _jsonHeaders(accessToken: accessToken),
      body: jsonEncode(requestBody),
    );
    final body = _decodeBody(response);
    if (response.statusCode >= 400) {
      throw Exception(
        body['error']?.toString() ?? 'Parolni almashtirish amalga oshmadi',
      );
    }
  }

  /// Foydalanuvchi o'z ismini saqlaydi (bo'sh yuborilsa ism o'chadi). Yangilangan user obyektini qaytaradi.
  static Future<Map<String, dynamic>> updateProfileName({
    required String accessToken,
    required String fullName,
  }) async {
    final response = await http.patch(
      Uri.parse('$apiBaseUrl/api/me'),
      headers: _jsonHeaders(accessToken: accessToken),
      body: jsonEncode({'fullName': fullName}),
    );
    final body = _decodeBody(response);
    if (response.statusCode >= 400) {
      throw Exception(body['error']?.toString() ?? 'Ismni saqlab bo‘lmadi');
    }
    return Map<String, dynamic>.from((body['user'] ?? const {}) as Map);
  }

  static Future<AuthSession> refresh(String refreshToken) async {
    final response = await http.post(
      Uri.parse('$apiBaseUrl/api/auth/refresh'),
      headers: {'Cookie': 'refresh_token=$refreshToken'},
    );
    final body = _decodeBody(response);
    if (response.statusCode >= 400) {
      throw ApiException(
        response.statusCode,
        body['error']?.toString() ?? 'Session yangilanmadi',
      );
    }
    final accessToken = body['accessToken']?.toString();
    if (accessToken == null || accessToken.isEmpty) {
      throw ApiException(500, 'Access token qaytmadi');
    }
    return AuthSession(
      accessToken: accessToken,
      refreshToken: _extractRefreshToken(response) ?? refreshToken,
      user: const <String, dynamic>{},
    );
  }

  static Future<AuthSession> me(String accessToken) async {
    final response = await http.get(
      Uri.parse('$apiBaseUrl/api/auth/me'),
      headers: _jsonHeaders(accessToken: accessToken),
    );
    final body = _decodeBody(response);
    if (response.statusCode >= 400) {
      throw Exception(body['error']?.toString() ?? 'Profil topilmadi');
    }
    final user = body['user'];
    if (user is! Map) throw Exception('Noto‘g‘ri profil javobi');
    return AuthSession(
      accessToken: accessToken,
      user: Map<String, dynamic>.from(user),
    );
  }

  static Future<void> logout(String refreshToken) async {
    await http.post(
      Uri.parse('$apiBaseUrl/api/auth/logout'),
      headers: {'Cookie': 'refresh_token=$refreshToken'},
    );
  }

  static Future<void> deleteAccount(String accessToken) async {
    final response = await http.delete(
      Uri.parse('$apiBaseUrl/api/auth/account'),
      headers: _jsonHeaders(accessToken: accessToken),
    );
    final body = _decodeBody(response);
    if (response.statusCode >= 400) {
      throw Exception(body['error']?.toString() ?? 'Account o‘chirilmadi');
    }
  }

  static Future<List<TopicSummary>> topics(String accessToken) async {
    final lang = _langParam();
    try {
      final response = await http.get(
        _uri('/api/topics'),
        headers: _jsonHeaders(accessToken: accessToken),
      );
      final body = _decodeBody(response);
      if (response.statusCode >= 400) {
        throw ApiException(
          response.statusCode,
          body['error']?.toString() ?? 'Mavzular yuklanmadi',
        );
      }
      final rawTopics = _mapsFromJsonList(body['topics']);
      if (rawTopics.isNotEmpty) {
        await OfflineCacheStore.saveQuestions(
          kind: 'topics',
          id: 'list',
          lang: lang,
          questions: rawTopics,
        );
      }
      return _mapModels(rawTopics, TopicSummary.fromJson);
    } on SocketException {
      final cached = await OfflineCacheStore.loadQuestions(
        kind: 'topics',
        id: 'list',
        lang: lang,
      );
      if (cached != null) return _mapModels(cached, TopicSummary.fromJson);
      rethrow;
    }
  }

  static Future<List<TicketSummary>> tickets(String accessToken) async {
    final lang = _langParam();
    try {
      final response = await http.get(
        _uri('/api/tickets'),
        headers: _jsonHeaders(accessToken: accessToken),
      );
      final body = _decodeBody(response);
      if (response.statusCode >= 400) {
        throw ApiException(
          response.statusCode,
          body['error']?.toString() ?? 'Biletlar yuklanmadi',
        );
      }
      final rawTickets = _mapsFromJsonList(body['tickets']);
      if (rawTickets.isNotEmpty) {
        await OfflineCacheStore.saveQuestions(
          kind: 'tickets',
          id: 'list',
          lang: lang,
          questions: rawTickets,
        );
      }
      return _mapModels(rawTickets, TicketSummary.fromJson);
    } on SocketException {
      final cached = await OfflineCacheStore.loadQuestions(
        kind: 'tickets',
        id: 'list',
        lang: lang,
      );
      if (cached != null) return _mapModels(cached, TicketSummary.fromJson);
      rethrow;
    }
  }

  /// Biletlardagi oxirgi natijalar (sayt bilan umumiy). Server javob bermasa `null`.
  static Future<Map<String, ({int correct, int wrong, int total})>?> ticketResults(String accessToken) async {
    try {
      final response = await http
          .get(Uri.parse('$apiBaseUrl/api/tickets?lite=1'), headers: _jsonHeaders(accessToken: accessToken))
          .timeout(const Duration(seconds: 8));
      if (response.statusCode >= 400) return null;
      final results = <String, ({int correct, int wrong, int total})>{};
      for (final ticket in _mapsFromJsonList(_decodeBody(response)['tickets'])) {
        final result = ticket['result'];
        if (result is! Map) continue;
        results[ticket['id'].toString()] = (
          correct: (result['correct'] as num?)?.toInt() ?? 0,
          wrong: (result['wrong'] as num?)?.toInt() ?? 0,
          total: (result['total'] as num?)?.toInt() ?? 0,
        );
      }
      return results;
    } catch (_) {
      return null;
    }
  }

  static Future<bool> saveTicketResult({
    required String accessToken,
    required String ticketId,
    required Map<String, int> answers,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$apiBaseUrl/api/ticket-results/$ticketId'),
            headers: _jsonHeaders(accessToken: accessToken),
            body: jsonEncode({'answers': answers}),
          )
          .timeout(const Duration(seconds: 4));
      return response.statusCode < 400;
    } catch (_) {
      return false;
    }
  }

  /// [ticketId] berilmasa hamma biletlar natijasi o'chadi.
  static Future<void> clearTicketResults({required String accessToken, String? ticketId}) async {
    final path = ticketId == null ? '/api/ticket-results' : '/api/ticket-results/$ticketId';
    final response = await http.delete(Uri.parse('$apiBaseUrl$path'), headers: _jsonHeaders(accessToken: accessToken));
    if (response.statusCode >= 400) {
      throw ApiException(response.statusCode, _decodeBody(response)['error']?.toString() ?? 'Natija o‘chirilmadi');
    }
  }

  /// Yo'l belgilari: `{groups, signs}`. Internet bo'lmasa oxirgi saqlangan nusxa.
  static Future<Map<String, List<Map<String, dynamic>>>> roadSigns(String accessToken) async {
    final lang = _langParam();
    try {
      final response = await http.get(_uri('/api/road-signs'), headers: _jsonHeaders(accessToken: accessToken));
      final body = _decodeBody(response);
      if (response.statusCode >= 400) {
        throw ApiException(response.statusCode, body['error']?.toString() ?? 'Belgilar yuklanmadi');
      }
      final result = <String, List<Map<String, dynamic>>>{
        for (final key in const ['groups', 'signs']) key: _mapsFromJsonList(body[key]),
      };
      for (final entry in result.entries) {
        if (entry.value.isNotEmpty) {
          await OfflineCacheStore.saveQuestions(kind: 'road_signs', id: entry.key, lang: lang, questions: entry.value);
        }
      }
      return result;
    } on SocketException {
      final groups = await OfflineCacheStore.loadQuestions(kind: 'road_signs', id: 'groups', lang: lang);
      final signs = await OfflineCacheStore.loadQuestions(kind: 'road_signs', id: 'signs', lang: lang);
      if (groups == null || signs == null) rethrow;
      return {'groups': groups, 'signs': signs};
    }
  }

  static Future<List<TicketSummary>> customTests(String accessToken) async {
    final lang = _langParam();
    try {
      final response = await http.get(
        // compact=1: 62 ta emas, 12 ta tugma (20…1000 ta); har bir kartaga progress so'rovi ham shunga kamayadi.
        Uri.parse('$apiBaseUrl/api/custom-tests?compact=1'),
        headers: _jsonHeaders(accessToken: accessToken),
      );
      final body = _decodeBody(response);
      if (response.statusCode >= 400) {
        throw ApiException(
          response.statusCode,
          body['error']?.toString() ?? 'Sozlamali testlar yuklanmadi',
        );
      }
      final rawTests = _mapsFromJsonList(body['customTests']);
      if (rawTests.isNotEmpty) {
        await OfflineCacheStore.saveQuestions(
          kind: 'custom-tests',
          id: 'list',
          lang: lang,
          questions: rawTests,
        );
      }
      return _mapModels(rawTests, TicketSummary.fromJson);
    } on SocketException {
      final cached = await OfflineCacheStore.loadQuestions(
        kind: 'custom-tests',
        id: 'list',
        lang: lang,
      );
      if (cached != null) return _mapModels(cached, TicketSummary.fromJson);
      rethrow;
    }
  }

  static Future<CustomTestProgressSummary?> customTestProgress({
    required String accessToken,
    required String testId,
  }) async {
    final response = await http.get(
      Uri.parse('$apiBaseUrl/api/custom-test-progress/$testId'),
      headers: _jsonHeaders(accessToken: accessToken),
    );
    final body = _decodeBody(response);
    if (response.statusCode >= 400) {
      throw ApiException(
        response.statusCode,
        body['error']?.toString() ?? 'Progress yuklanmadi',
      );
    }
    final progress = body['progress'];
    if (progress is! Map) return null;
    return CustomTestProgressSummary.fromJson(
      Map<String, dynamic>.from(progress),
    );
  }

  static Future<List<VideoLesson>> videos(String accessToken) async {
    try {
      final response = await http.get(
        _uri('/api/video-lessons'),
        headers: _jsonHeaders(accessToken: accessToken),
      );
      final body = _decodeBody(response);
      if (response.statusCode >= 400) {
        throw ApiException(
          response.statusCode,
          body['error']?.toString() ?? 'Video darslar yuklanmadi',
        );
      }
      final rawVideos = _mapsFromJsonList(body['videos']);
      return _mapModels(rawVideos, VideoLesson.fromJson);
    } on SocketException {
      throw ApiException(
        503,
        'Video darslar uchun internet kerak. Ushbu bo‘lim oflayn ishlamaydi.',
      );
    }
  }

  static Future<AppBootstrapConfig> appConfig() async {
    final response = await http.get(_uri('/api/public/app-config'));
    final body = _decodeBody(response);
    if (response.statusCode >= 400) {
      throw ApiException(
        response.statusCode,
        body['error']?.toString() ?? 'Ilova sozlamalari yuklanmadi',
      );
    }
    final config = body['appConfig'];
    if (config is! Map) {
      throw ApiException(500, 'Ilova sozlamalari topilmadi');
    }
    return AppBootstrapConfig.fromJson(Map<String, dynamic>.from(config));
  }

  static Future<OfflineManifest> offlineManifest() async {
    final response = await http.get(_uri('/api/public/offline-manifest'));
    final body = _decodeBody(response);
    if (response.statusCode >= 400) {
      throw ApiException(
        response.statusCode,
        body['error']?.toString() ?? 'Offline manifest yuklanmadi',
      );
    }
    final manifest = body['manifest'];
    if (manifest is! Map) {
      throw ApiException(500, 'Offline manifest topilmadi');
    }
    return OfflineManifest.fromJson(Map<String, dynamic>.from(manifest));
  }

  static Future<String> uploadQuestionAudio({
    required String accessToken,
    required String audioPath,
    required String audioName,
    required String sourceKind,
    required String sourceId,
    required String questionId,
    String oldAudioUrl = '',
  }) async {
    final file = File(audioPath);
    if (!await file.exists()) {
      throw ApiException(400, 'Audio fayli topilmadi');
    }

    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      throw ApiException(400, 'Audio fayli bo‘sh');
    }

    final response = await http.post(
      _uri('/api/upload-audio'),
      headers: _jsonHeaders(accessToken: accessToken),
      body: jsonEncode({
        'audioBase64': base64Encode(bytes),
        'audioName': audioName,
        'audioType': _audioMimeTypeFromPath(audioPath),
        'oldAudioUrl': oldAudioUrl,
        if (sourceKind == 'ticket') 'ticketId': sourceId,
        if (sourceKind == 'topic') 'topicId': sourceId,
        if (sourceKind == 'customTest') 'customTestId': sourceId,
        'questionId': questionId,
      }),
    );
    final body = _decodeBody(response);
    if (response.statusCode >= 400) {
      throw ApiException(
        response.statusCode,
        body['error']?.toString() ?? 'Audio yuklash amalga oshmadi',
      );
    }
    final audioUrl = body['audioUrl']?.toString();
    if (audioUrl == null || audioUrl.isEmpty) {
      throw ApiException(500, 'Audio URL qaytmadi');
    }
    return audioUrl;
  }

  static Future<void> deleteQuestionAudio({
    required String accessToken,
    required String sourceKind,
    required String sourceId,
    required String questionId,
    required String audioUrl,
  }) async {
    final body = <String, String>{
      'audioUrl': audioUrl,
      'questionId': questionId,
    };
    if (sourceKind == 'ticket') {
      body['ticketId'] = sourceId;
    } else if (sourceKind == 'topic') {
      body['topicId'] = sourceId;
    } else if (sourceKind == 'customTest') {
      body['customTestId'] = sourceId;
    }

    final response = await http.delete(
      _uri('/api/upload-audio'),
      headers: _jsonHeaders(accessToken: accessToken),
      body: jsonEncode(body),
    );
    final decoded = _decodeBody(response);
    if (response.statusCode >= 400) {
      throw ApiException(
        response.statusCode,
        decoded['error']?.toString() ?? 'Audio o‘chirish amalga oshmadi',
      );
    }
  }

  static Future<String> videoPlaybackUrl({
    required String accessToken,
    required String videoId,
  }) async {
    try {
      final response = await http.get(
        _uri('/api/video-lessons/$videoId/playback'),
        headers: _jsonHeaders(accessToken: accessToken),
      );
      final body = _decodeBody(response);
      if (response.statusCode >= 400) {
        throw ApiException(
          response.statusCode,
          body['error']?.toString() ?? 'Playback yuklanmadi',
        );
      }
      final playbackUrl = body['playbackUrl']?.toString();
      if (playbackUrl == null || playbackUrl.isEmpty) {
        throw ApiException(500, 'Playback URL topilmadi');
      }
      return playbackUrl;
    } on SocketException {
      throw ApiException(
        503,
        'Video darslar uchun internet kerak. Ushbu bo‘lim oflayn ishlamaydi.',
      );
    }
  }

  static String _audioMimeTypeFromPath(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.mp3')) return 'audio/mpeg';
    if (lower.endsWith('.m4a') || lower.endsWith('.mp4')) return 'audio/mp4';
    if (lower.endsWith('.wav')) return 'audio/wav';
    if (lower.endsWith('.webm')) return 'audio/webm';
    if (lower.endsWith('.ogg') || lower.endsWith('.oga')) return 'audio/ogg';
    return 'audio/mp4';
  }

  static Future<Map<String, dynamic>?> exam(String accessToken) async {
    final response = await http.get(
      _uri('/api/exam'),
      headers: _jsonHeaders(accessToken: accessToken),
    );
    final body = _decodeBody(response);
    if (response.statusCode >= 400) {
      throw ApiException(
        response.statusCode,
        body['error']?.toString() ?? 'Imtihon ma’lumoti yuklanmadi',
      );
    }
    final exam = body['exam'];
    if (exam == null || exam is! Map) return null;
    return Map<String, dynamic>.from(exam);
  }

  static Future<Map<String, dynamic>> startExam({
    required String accessToken,
    required int count,
  }) async {
    final response = await http.post(
      _uri('/api/exam/start'),
      headers: _jsonHeaders(accessToken: accessToken),
      body: jsonEncode({'count': count}),
    );
    final body = _decodeBody(response);
    if (response.statusCode >= 400) {
      throw ApiException(
        response.statusCode,
        body['error']?.toString() ?? 'Imtihon boshlanmadi',
      );
    }
    final exam = body['exam'];
    if (exam is! Map) {
      throw ApiException(500, 'Imtihon javobi noto‘g‘ri');
    }
    return Map<String, dynamic>.from(exam);
  }

  static Future<Map<String, dynamic>> examProgress({
    required String accessToken,
    required Map<String, int> answers,
    bool finalize = false,
  }) async {
    final response = await http.post(
      _uri('/api/exam/progress'),
      headers: _jsonHeaders(accessToken: accessToken),
      body: jsonEncode({'answers': answers, 'finalize': finalize}),
    );
    final body = _decodeBody(response);
    if (response.statusCode >= 400) {
      throw ApiException(
        response.statusCode,
        body['error']?.toString() ?? 'Imtihon saqlanmadi',
      );
    }
    return body;
  }

  static Future<void> examReset(String accessToken) async {
    final response = await http.post(
      _uri('/api/exam/reset'),
      headers: _jsonHeaders(accessToken: accessToken),
    );
    final body = _decodeBody(response);
    if (response.statusCode >= 400) {
      throw ApiException(
        response.statusCode,
        body['error']?.toString() ?? 'Imtihonni qayta boshlash amalga oshmadi',
      );
    }
  }

  static Future<Map<String, dynamic>> answers({
    required String accessToken,
    int offset = 0,
    int limit = 40,
    String search = '',
    String filter = 'all',
    bool shuffle = false,
    int? seed,
  }) async {
    final params = <String, String>{
      'offset': '$offset',
      'limit': '$limit',
      'q': search,
      'filter': filter,
    };
    if (shuffle) {
      params['shuffle'] = '1';
    }
    if (seed != null) {
      params['seed'] = '$seed';
    }
    final uri = _uri('/api/answers', queryParameters: params);
    final cacheId =
        '$offset|$limit|$search|$filter|${shuffle ? 1 : 0}|${seed ?? ''}';
    try {
      final response = await http.get(
        uri,
        headers: _jsonHeaders(accessToken: accessToken),
      );
      final body = _decodeBody(response);
      if (response.statusCode >= 400) {
        throw ApiException(
          response.statusCode,
          body['error']?.toString() ?? 'Savollar yuklanmadi',
        );
      }
      final rawQuestions = _mapsFromJsonList(body['questions']);
      if (rawQuestions.isNotEmpty) {
        await OfflineCacheStore.saveQuestions(
          kind: 'answers',
          id: cacheId,
          lang: _langParam(),
          questions: rawQuestions,
        );
      }
      return body;
    } on SocketException {
      final cached = await OfflineCacheStore.loadQuestions(
        kind: 'answers',
        id: cacheId,
        lang: _langParam(),
      );
      if (cached != null) {
        return <String, dynamic>{
          'questions': cached,
          'total': cached.length,
          'offset': offset,
          'limit': limit,
          'hasMore': false,
        };
      }
      rethrow;
    }
  }

  static Future<List<MistakeQuestion>> mistakes(String accessToken) async {
    final response = await http.get(
      _uri('/api/mistakes'),
      headers: _jsonHeaders(accessToken: accessToken),
    );
    final body = _decodeBody(response);
    if (response.statusCode >= 400) {
      throw ApiException(
        response.statusCode,
        body['error']?.toString() ?? 'Xatolar yuklanmadi',
      );
    }
    final rawQuestions = body['questions'];
    if (rawQuestions is! List) return const [];
    return rawQuestions
        .whereType<Map>()
        .map(
          (question) =>
              MistakeQuestion.fromJson(Map<String, dynamic>.from(question)),
        )
        .toList();
  }

  static Future<Map<String, dynamic>> mistakesProgress({
    required String accessToken,
    required Map<String, int> answers,
  }) async {
    final response = await http.post(
      _uri('/api/mistakes/progress'),
      headers: _jsonHeaders(accessToken: accessToken),
      body: jsonEncode({'answers': answers}),
    );
    final body = _decodeBody(response);
    if (response.statusCode >= 400) {
      throw ApiException(
        response.statusCode,
        body['error']?.toString() ?? 'Xatolar saqlanmadi',
      );
    }
    return body;
  }

  static Future<void> deleteMistake({
    required String accessToken,
    required String questionKey,
  }) async {
    final response = await http.delete(
      _uri('/api/mistakes/${Uri.encodeComponent(questionKey)}'),
      headers: _jsonHeaders(accessToken: accessToken),
    );
    final body = _decodeBody(response);
    if (response.statusCode >= 400) {
      throw ApiException(
        response.statusCode,
        body['error']?.toString() ?? 'Savol o‘chirilmadi',
      );
    }
  }

  static Future<void> syncMistake({
    required String accessToken,
    required Map<String, dynamic> question,
    required int wrongAnswer,
  }) async {
    final response = await http.post(
      _uri('/api/mistakes/sync'),
      headers: _jsonHeaders(accessToken: accessToken),
      body: jsonEncode({
        'question': question,
        'wrongAnswer': wrongAnswer,
        'kind': question['kind'],
        'sourceId': question['sourceId'],
        'sourceTitle': question['sourceTitle'],
        'questionIndex': question['questionIndex'],
      }),
    );
    final body = _decodeBody(response);
    if (response.statusCode >= 400) {
      throw ApiException(
        response.statusCode,
        body['error']?.toString() ?? 'Xato saqlanmadi',
      );
    }
  }

  static Future<List<TopicQuestion>> ticketQuestions({
    required String accessToken,
    required String ticketId,
  }) async {
    final lang = _langParam();
    try {
      final response = await http.get(
        _uri('/api/tickets/$ticketId'),
        headers: _jsonHeaders(accessToken: accessToken),
      );
      final body = _decodeBody(response);
      if (response.statusCode >= 400) {
        throw ApiException(
          response.statusCode,
          body['error']?.toString() ?? 'Bilet yuklanmadi',
        );
      }
      final ticket = body['ticket'];
      if (ticket is! Map) {
        throw Exception('Noto‘g‘ri bilet javobi');
      }
      final questions = _mapsFromJsonList(ticket['questions']);
      if (questions.isNotEmpty) {
        await OfflineCacheStore.saveQuestions(
          kind: 'ticket',
          id: ticketId,
          lang: lang,
          questions: questions,
        );
      }
      return _mapModels(questions, TopicQuestion.fromJson);
    } on SocketException {
      final cached = await OfflineCacheStore.loadQuestions(
        kind: 'ticket',
        id: ticketId,
        lang: lang,
      );
      if (cached != null) return _mapModels(cached, TopicQuestion.fromJson);
      rethrow;
    }
  }

  static Future<List<TopicQuestion>> customTestQuestions({
    required String accessToken,
    required String testId,
    int? seed,
  }) async {
    final lang = _langParam();
    try {
      final response = await http.get(
        _uri(
          '/api/custom-tests/$testId',
          queryParameters: {if (seed != null) 'seed': '$seed'},
        ),
        headers: _jsonHeaders(accessToken: accessToken),
      );
      final body = _decodeBody(response);
      if (response.statusCode >= 400) {
        throw ApiException(
          response.statusCode,
          body['error']?.toString() ?? 'Sozlamali test yuklanmadi',
        );
      }
      final customTest = body['customTest'];
      if (customTest is! Map) {
        throw Exception('Noto‘g‘ri sozlamali test javobi');
      }
      final questions = _mapsFromJsonList(customTest['questions']);
      if (questions.isNotEmpty) {
        await OfflineCacheStore.saveQuestions(
          kind: 'custom-test',
          id: testId,
          lang: lang,
          questions: questions,
        );
      }
      return _mapModels(questions, TopicQuestion.fromJson);
    } on SocketException {
      final cached = await OfflineCacheStore.loadQuestions(
        kind: 'custom-test',
        id: testId,
        lang: lang,
      );
      if (cached != null) return _mapModels(cached, TopicQuestion.fromJson);
      rethrow;
    }
  }

  static Future<List<TopicQuestion>> topicQuestions({
    required String accessToken,
    required String topicId,
  }) async {
    final paths = <String>[
      '/api/topics/$topicId/questions',
      '/api/topics/$topicId/quiz',
      '/api/topics/$topicId',
    ];

    Object? lastErrorBody;
    final lang = _langParam();
    for (final path in paths) {
      try {
        final response = await http.get(
          _uri(path),
          headers: _jsonHeaders(accessToken: accessToken),
        );
        final body = _decodeBody(response);
        if (response.statusCode == 404) {
          lastErrorBody = body;
          continue;
        }
        if (response.statusCode >= 400) {
          throw ApiException(
            response.statusCode,
            body['error']?.toString() ?? 'Savollar yuklanmadi',
          );
        }

        final questions = _extractQuestionMaps(body);
        if (questions.isNotEmpty) {
          await OfflineCacheStore.saveQuestions(
            kind: 'topic',
            id: topicId,
            lang: lang,
            questions: questions,
          );
          return _mapModels(questions, TopicQuestion.fromJson);
        }
      } on SocketException {
        final cached = await OfflineCacheStore.loadQuestions(
          kind: 'topic',
          id: topicId,
          lang: lang,
        );
        if (cached != null) return _mapModels(cached, TopicQuestion.fromJson);
        rethrow;
      }
    }

    throw Exception(
      (lastErrorBody is Map && lastErrorBody['error'] != null
              ? lastErrorBody['error'].toString()
              : null) ??
          'Savollar topilmadi',
    );
  }

  static Future<void> saveTopicProgress({
    required String accessToken,
    required String topicId,
    required Map<String, int> answers,
  }) async {
    final response = await http.post(
      _uri('/api/topic-progress/$topicId'),
      headers: _jsonHeaders(accessToken: accessToken),
      body: jsonEncode({'answers': answers}),
    );
    final body = _decodeBody(response);
    if (response.statusCode >= 400) {
      throw ApiException(
        response.statusCode,
        body['error']?.toString() ?? 'Progress saqlanmadi',
      );
    }
  }

  static Future<TopicProgressSummary?> topicProgress({
    required String accessToken,
    required String topicId,
  }) async {
    final response = await http.get(
      _uri('/api/topic-progress/$topicId'),
      headers: _jsonHeaders(accessToken: accessToken),
    );
    final body = _decodeBody(response);
    if (response.statusCode >= 400) {
      throw ApiException(
        response.statusCode,
        body['error']?.toString() ?? 'Progress yuklanmadi',
      );
    }
    final progress = body['progress'];
    if (progress is! Map) return null;
    return TopicProgressSummary.fromJson(Map<String, dynamic>.from(progress));
  }

  static Future<void> saveTicketProgress({
    required String accessToken,
    required String ticketId,
    required Map<String, int> answers,
  }) async {
    final response = await http.post(
      _uri('/api/progress/$ticketId'),
      headers: _jsonHeaders(accessToken: accessToken),
      body: jsonEncode({'answers': answers}),
    );
    final body = _decodeBody(response);
    if (response.statusCode >= 400) {
      throw ApiException(
        response.statusCode,
        body['error']?.toString() ?? 'Progress saqlanmadi',
      );
    }
  }

  static Future<void> saveCustomTestProgress({
    required String accessToken,
    required String testId,
    required Map<String, int> answers,
    int? seed,
  }) async {
    final response = await http.post(
      _uri('/api/custom-test-progress/$testId'),
      headers: _jsonHeaders(accessToken: accessToken),
      // seed: serverga qaysi tasodifiy to'plam ustida hisoblashni bildiradi.
      body: jsonEncode({'answers': answers, 'seed': ?seed}),
    );
    final body = _decodeBody(response);
    if (response.statusCode >= 400) {
      throw ApiException(
        response.statusCode,
        body['error']?.toString() ?? 'Progress saqlanmadi',
      );
    }
  }

  static List<Map<String, dynamic>> _extractQuestionMaps(
    Map<String, dynamic> body,
  ) {
    final candidates = <dynamic>[
      body['questions'],
      body['topic'] is Map ? (body['topic'] as Map)['questions'] : null,
      body['data'] is Map ? (body['data'] as Map)['questions'] : null,
      body['data'],
    ];

    for (final candidate in candidates) {
      final maps = _mapsFromJsonList(candidate);
      if (maps.isNotEmpty) return maps;
    }
    return const <Map<String, dynamic>>[];
  }

  static Map<String, dynamic> _decodeBody(http.Response response) {
    if (response.body.isEmpty) return <String, dynamic>{};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) return decoded;
      return <String, dynamic>{'data': decoded};
    } catch (_) {
      return <String, dynamic>{};
    }
  }
}
