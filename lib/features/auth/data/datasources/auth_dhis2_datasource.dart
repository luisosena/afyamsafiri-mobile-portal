import 'package:afyamsafiri/core/services/dhis2_service.dart';
import 'package:d2_touch/modules/auth/models/login-response.model.dart';
import '../models/auth_response.dart';
import '../models/registration_request.dart';
import '../mappers/auth_mappers.dart';
import 'auth_datasource.dart';

class AuthDhis2DataSource implements AuthDataSource {
  AuthDhis2DataSource({required this.dhis2Service});

  final DHIS2Service dhis2Service;

  @override
  Future<AuthResponse> login(String email, String password) async {
    final status = await dhis2Service.loginWithCredentials();
    if (status != LoginResponseStatus.ONLINE_LOGIN_SUCCESS) {
      throw Exception('Login failed: $status');
    }
    final user = await dhis2Service.getCurrentUser();
    if (user == null) throw Exception('Login failed: no user returned');
    return mapD2UserToAuthResponse(user);
  }

  @override
  Future<AuthResponse> register(RegistrationRequest request) async {
    throw UnimplementedError(
      'Traveller self-registration not supported — travellers are created as TEIs',
    );
  }

  @override
  Future<void> logout() => dhis2Service.logout();

  @override
  Future<bool> isLoggedIn() => dhis2Service.isAuthenticated();

  @override
  Future<Map<String, dynamic>?> getCurrentUser() async {
    final user = await dhis2Service.getCurrentUser();
    if (user == null) return null;
    return mapD2UserToCurrentUser(user);
  }
}
