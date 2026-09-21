import 'package:d2_touch/modules/auth/models/login-response.model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'app.dart';
import 'core/services/dhis2_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  DHIS2Service? dhis2Service;
  try {
    await dotenv.load(fileName: '.env');

    dhis2Service = DHIS2Service(
      serverUrl: dotenv.env['DHIS2_SERVER_URL'] ?? '',
      username: dotenv.env['DHIS2_USERNAME'] ?? '',
      password: dotenv.env['DHIS2_PASSWORD'] ?? '',
    );

    final ok = await dhis2Service.init();
    if (!ok) {
      dhis2Service = null;
    } else {
      final loginStatus = await dhis2Service.loginWithCredentials();
      if (loginStatus != LoginResponseStatus.ONLINE_LOGIN_SUCCESS) {
        dhis2Service = null;
      }
    }
  } catch (_) {
    dhis2Service = null;
  }

  runApp(AfyaMsafiriApp(dhis2Service: dhis2Service));
}
