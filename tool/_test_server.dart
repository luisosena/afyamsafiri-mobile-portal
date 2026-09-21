import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';

Map<String, String> loadEnv() {
  final file = File('.env');
  if (!file.existsSync()) return {};
  final lines = file.readAsLinesSync();
  return Map.fromEntries(lines
      .where((l) => l.contains('=') && !l.trim().startsWith('#'))
      .map((l) {
        final i = l.indexOf('=');
        return MapEntry(l.substring(0, i).trim(), l.substring(i + 1).trim());
      }));
}

Future<void> main() async {
  final env = loadEnv();
  final serverUrl = env['DHIS2_SERVER_URL'] ?? 'https://afyamsafiri-admin.moh.go.tz/test';
  final username = env['DHIS2_USERNAME'] ?? 'pttester';
  final password = env['DHIS2_PASSWORD'] ?? '';

  print('=== DHIS2 Server Test ===');
  print('Server: $serverUrl');
  print('Username: $username\n');

  final dio = Dio(BaseOptions(
    headers: {
      if (username.isNotEmpty && password.isNotEmpty)
        HttpHeaders.authorizationHeader:
            'Basic ${base64Encode(utf8.encode('$username:$password'))}',
    },
  ));

  try {
    final r = await dio.get('$serverUrl/api/system/info');
    print('Status: ${r.statusCode}');
    print('System Info:');
    print(r.data);
  } catch (e) {
    if (e is DioException) {
      print('Status: ${e.response?.statusCode}');
      print('Body: ${e.response?.data}');
    } else {
      print('Error: $e');
    }
  }
}