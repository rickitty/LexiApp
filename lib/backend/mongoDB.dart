import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';

class Database {
  static String get baseUrl {
    if (kIsWeb) {
      return "http://localhost:3000";
    } else {
      return "http://10.0.2.2:3000";
    }
  }

  static Uri _uri(String path) => Uri.parse('$baseUrl$path');
  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    final t = prefs.getString('token');
    if (t == null || t.isEmpty) return null;
    return t;
  }

  static Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
  }

  static Future<bool> register(
    String email,
    String username,
    String password,
  ) async {
    try {
      final res = await http.post(
        _uri('/api/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email.trim(),
          'username': username.trim(),
          'password': password,
        }),
      );
      return res.statusCode == 201;
    } catch (_) {
      return false;
    }
  }

  static Future<({bool ok, String? token, String? message})> login(
    String emailOrUsername,
    String password,
  ) async {
    try {
      final res = await http.post(
        _uri('/api/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'emailOrUsername': emailOrUsername.trim(),
          'password': password,
        }),
      );

      final body = jsonDecode(res.body);
      if (res.statusCode == 200 && body['ok'] == true) {
        final token = body['token'] as String?;
        if (token != null && token.isNotEmpty) {
          await saveToken(token);
        }
        return (ok: true, token: token, message: null);
      }

      return (
        ok: false,
        token: null,
        message: body['message']?.toString() ?? 'Қайта кіру сәтсіз',
      );
    } catch (_) {
      return (ok: false, token: null, message: 'Ғаламтормен қате');
    }
  }

  static Future<({bool ok, String? devCode, String? message})> sendResetCode(
    String email,
  ) async {
    try {
      final res = await http.post(
        _uri('/api/auth/forgot'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email.trim()}),
      );
      final body = jsonDecode(res.body);
      if (res.statusCode == 200 && body['ok'] == true) {
        return (
          ok: true,
          devCode: body['devCode']?.toString(),
          message: body['message']?.toString(),
        );
      }
      return (
        ok: false,
        devCode: null,
        message: body['message']?.toString() ?? 'Қате',
      );
    } catch (_) {
      return (ok: false, devCode: null, message: 'Ғаламтормен қате');
    }
  }

  static Future<({bool ok, String? message})> verifyCode(
    String email,
    String code,
  ) async {
    try {
      final res = await http.post(
        _uri('/api/auth/verify'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email.trim(), 'code': code.trim()}),
      );
      final body = jsonDecode(res.body);
      if (res.statusCode == 200 && body['ok'] == true) {
        return (ok: true, message: null);
      }
      return (ok: false, message: body['message']?.toString() ?? 'Қате код');
    } catch (_) {
      return (ok: false, message: 'Ғаламтормен қате');
    }
  }

  static Future<({bool ok, String? message})> resetPassword(
    String email,
    String code,
    String newPassword,
  ) async {
    try {
      final res = await http.post(
        _uri('/api/auth/reset'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email.trim(),
          'code': code.trim(),
          'newPassword': newPassword,
        }),
      );
      final body = jsonDecode(res.body);
      if (res.statusCode == 200 && body['ok'] == true) {
        return (ok: true, message: body['message']?.toString());
      }
      return (ok: false, message: body['message']?.toString() ?? 'Қате');
    } catch (_) {
      return (ok: false, message: 'Ғаламтормен қате');
    }
  }

  static Future<({bool ok, bool saved, String? message})> saveReadingText(
    String text,
  ) async {
    try {
      final token = await getToken();
      if (token == null)
        return (ok: false, saved: false, message: 'Токен жоқ. Қайта кіріңіз.');

      final res = await http.post(
        _uri('/api/reading/text'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'text': text}),
      );

      final body = jsonDecode(res.body);

      if (body is Map && body['ok'] == true) {
        final saved = body['saved'] == true; 
        return (ok: true, saved: saved, message: null);
      }

      return (
        ok: false,
        saved: false,
        message: body['message']?.toString() ?? 'Қате',
      );
    } catch (_) {
      return (ok: false, saved: false, message: 'Ғаламтормен қате');
    }
  }

  static Future<({bool ok, List items, String? message})>
  getRecentReading() async {
    try {
      final token = await getToken();
      if (token == null)
        return (
          ok: false,
          items: const [],
          message: 'Токен жоқ. Қайта кіріңіз.',
        );

      final res = await http.get(
        _uri('/api/reading/recent'),
        headers: {'Authorization': 'Bearer $token'},
      );

      final body = jsonDecode(res.body);
      if (res.statusCode == 200 && body['ok'] == true) {
        return (ok: true, items: (body['items'] as List?) ?? [], message: null);
      }
      return (
        ok: false,
        items: const [],
        message: body['message']?.toString() ?? 'Қате',
      );
    } catch (_) {
      return (ok: false, items: const [], message: 'Ғаламтормен қате');
    }
  }

  static Future<
    ({bool ok, bool saved, String? text, String? title, String? message})
  >
  uploadFileForReading({
    required Uint8List bytes,
    required String filename,
  }) async {
    try {
      final token = await getToken();
      if (token == null) {
        return (
          ok: false,
          saved: false,
          text: null,
          title: null,
          message: 'Токен жоқ. Қайта кіріңіз.',
        );
      }

      final req = http.MultipartRequest('POST', _uri('/api/reading/upload'));
      req.headers['Authorization'] = 'Bearer $token';
      req.files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: filename),
      );

      final streamed = await req.send();
      final resp = await http.Response.fromStream(streamed);
      final body = jsonDecode(resp.body);

      if (body is Map && body['ok'] == true) {
        return (
          ok: true,
          saved: body['saved'] == true,
          text: body['text']?.toString(),
          title: body['title']?.toString(),
          message: null,
        );
      }

      return (
        ok: false,
        saved: false,
        text: null,
        title: null,
        message: body['message']?.toString() ?? 'Қате',
      );
    } catch (_) {
      return (
        ok: false,
        saved: false,
        text: null,
        title: null,
        message: 'Ғаламтормен қате',
      );
    }
  }

  static Future<
    ({
      bool ok,
      Map<String, dynamic>? user,
      Map<String, dynamic>? settings,
      Map<String, dynamic>? stats,
      String? message,
    })
  >
  getMe() async {
    try {
      final token = await getToken();
      if (token == null) {
        return (
          ok: false,
          user: null,
          settings: null,
          stats: null,
          message: 'Токен жоқ. Қайта кіріңіз.',
        );
      }

      final res = await http.get(
        _uri('/api/me'),
        headers: {'Authorization': 'Bearer $token'},
      );

      final body = jsonDecode(res.body);
      if (res.statusCode == 200 && body['ok'] == true) {
        return (
          ok: true,
          user: (body['user'] as Map?)?.cast<String, dynamic>(),
          settings: (body['settings'] as Map?)?.cast<String, dynamic>(),
          stats: (body['stats'] as Map?)?.cast<String, dynamic>(),
          message: null,
        );
      }

      return (
        ok: false,
        user: null,
        settings: null,
        stats: null,
        message: body['message']?.toString() ?? 'Қате',
      );
    } catch (_) {
      return (
        ok: false,
        user: null,
        settings: null,
        stats: null,
        message: 'Ғаламтормен қате',
      );
    }
  }

  static Future<({bool ok, Map<String, dynamic>? settings, String? message})>
  getSettings() async {
    final r = await getMe();
    if (!r.ok) return (ok: false, settings: null, message: r.message);
    return (ok: true, settings: r.settings, message: null);
  }

  static Future<({bool ok, Map<String, dynamic>? settings, String? message})>
  updateSettings({
    required String fontSize,
    required String theme,
    required double ttsRate,
    required bool autoSave,
  }) async {
    try {
      final token = await getToken();
      if (token == null) {
        return (
          ok: false,
          settings: null,
          message: 'Токен жоқ. Қайта кіріңіз.',
        );
      }

      final res = await http.put(
        _uri('/api/me/settings'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'fontSize': fontSize,
          'theme': theme,
          'ttsRate': ttsRate,
          'autoSave': autoSave,
        }),
      );

      final body = jsonDecode(res.body);
      if (res.statusCode == 200 && body['ok'] == true) {
        return (
          ok: true,
          settings: (body['settings'] as Map?)?.cast<String, dynamic>(),
          message: null,
        );
      }

      return (
        ok: false,
        settings: null,
        message: body['message']?.toString() ?? 'Қате',
      );
    } catch (_) {
      return (ok: false, settings: null, message: 'Ғаламтормен қате');
    }
  }
static Future<({bool ok, bool saved, String? text, String? title, String? url, String? message})>
scanWeb(String url) async {
  try {
    final token = await getToken();
    if (token == null) {
      return (ok: false, saved: false, text: null, title: null, url: null, message: 'Токен жоқ');
    }

    final res = await http.post(
      _uri('/api/reading/web'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'url': url.trim()}),
    );

    final body = jsonDecode(res.body);

    if ((res.statusCode == 200 || res.statusCode == 201) && body['ok'] == true) {
      return (
        ok: true,
        saved: body['saved'] == true,
        text: body['text']?.toString(),
        title: body['title']?.toString(),
        url: body['url']?.toString(),
        message: null,
      );
    }

    return (
      ok: false,
      saved: false,
      text: null,
      title: null,
      url: null,
      message: body['message']?.toString() ?? 'Қате',
    );
  } catch (_) {
    return (ok: false, saved: false, text: null, title: null, url: null, message: 'Ғаламтормен қате');
  }
}

  static Future<({bool ok, Map<String, dynamic>? user, String? message})>
  updateUsername(String username) async {
    try {
      final token = await getToken();
      if (token == null) return (ok: false, user: null, message: 'Токен жоқ');

      final res = await http.put(
        _uri('/api/me/profile'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'username': username.trim()}),
      );

      final body = jsonDecode(res.body);
      if (res.statusCode == 200 && body['ok'] == true) {
        return (
          ok: true,
          user: (body['user'] as Map?)?.cast<String, dynamic>(),
          message: null,
        );
      }

      return (
        ok: false,
        user: null,
        message: body['message']?.toString() ?? 'Қате',
      );
    } catch (_) {
      return (ok: false, user: null, message: 'Ғаламтормен қате');
    }
  }

  static Future<({bool ok, String? message})> saveReadingScan(
    String text, {
    String? title,
  }) async {
    try {
      final token = await getToken();
      if (token == null)
        return (ok: false, message: 'Токен жоқ. Қайта кіріңіз.');

      final res = await http.post(
        _uri('/api/reading/scan'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'text': text, if (title != null) 'title': title}),
      );

      final body = jsonDecode(res.body);
      if (res.statusCode == 201 && body['ok'] == true) {
        return (ok: true, message: null);
      }
      return (ok: false, message: body['message']?.toString() ?? 'Қате');
    } catch (_) {
      return (ok: false, message: 'Ғаламтормен қате');
    }
  }
}
