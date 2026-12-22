import 'package:d2_touch/modules/auth/models/login-response.model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'app.dart';
import 'core/services/dhis2_service.dart';
import 'core/services/mediator_service.dart';
import 'main.reflectable.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  initializeReflectable();

  DHIS2Service? dhis2Service;
  try {
    await dotenv.load(fileName: '.env');
    debugPrint('[DHIS2] .env loaded successfully');

    final serverUrl = dotenv.env['DHIS2_SERVER_URL'] ?? '';
    final username = dotenv.env['DHIS2_USERNAME'] ?? '';
    final password = dotenv.env['DHIS2_PASSWORD'] ?? '';

    if (serverUrl.isEmpty || username.isEmpty || password.isEmpty) {
      debugPrint('[DHIS2] Missing credentials in .env, falling back to Demo Mode');
    } else {
      dhis2Service = DHIS2Service(
        serverUrl: serverUrl,
        username: username,
        password: password,
      );

      debugPrint('[DHIS2] Initializing D2Touch...');
      final ok = await dhis2Service.init().timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          debugPrint('[DHIS2] D2Touch.init() timed out after 15s');
          return false;
        },
      );
      debugPrint('[DHIS2] D2Touch init result: $ok');

      if (!ok) {
        debugPrint('[DHIS2] Init failed, falling back to Demo Mode');
        dhis2Service = null;
      } else {
        debugPrint('[DHIS2] Logging in to $serverUrl as $username...');
        try {
          final loginStatus = await dhis2Service.loginWithCredentials().timeout(
            const Duration(seconds: 45),
            onTimeout: () {
              debugPrint('[DHIS2] loginWithCredentials() timed out after 45s');
              return LoginResponseStatus.SERVER_ERROR;
            },
          );
          debugPrint('[DHIS2] Login result: $loginStatus');
          if (loginStatus != LoginResponseStatus.ONLINE_LOGIN_SUCCESS) {
            debugPrint('[DHIS2] Login failed ($loginStatus), falling back to Demo Mode');
            dhis2Service = null;
          } else {
            debugPrint('[DHIS2] Connected and logged in successfully!');
          }
        } catch (loginError, loginStack) {
          debugPrint('[DHIS2] Login threw exception: $loginError');
          debugPrint('[DHIS2] Login stack trace: $loginStack');
          dhis2Service = null;
        }
      }
    }
  } catch (e, stack) {
    debugPrint('[DHIS2] Error during initialization: $e\n$stack');
    dhis2Service = null;
  }

  MediatorService? mediatorService;
  try {
    final mediatorBaseUrl = dotenv.env['MEDIATOR_BASE_URL'] ?? '';
    if (mediatorBaseUrl.isNotEmpty) {
      mediatorService = MediatorService(baseUrl: mediatorBaseUrl);
      debugPrint('[Mediator] Initialized with baseUrl: $mediatorBaseUrl');
    }
  } catch (e) {
    debugPrint('[Mediator] Error initializing MediatorService: $e');
  }

  runApp(AfyaMsafiriApp(
    dhis2Service: dhis2Service,
    mediatorService: mediatorService,
  ));
}

