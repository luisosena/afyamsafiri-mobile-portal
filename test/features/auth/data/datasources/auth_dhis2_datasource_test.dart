import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:d2_touch/modules/auth/models/login-response.model.dart';
import 'package:d2_touch/modules/auth/entities/user.entity.dart';
import 'package:afyamsafiri/core/services/dhis2_service.dart';
import 'package:afyamsafiri/features/auth/data/datasources/auth_dhis2_datasource.dart';
import 'package:afyamsafiri/features/auth/data/models/registration_request.dart';

class MockDHIS2Service extends Mock implements DHIS2Service {}

User createTestUser({
  String id = 'pttester-id',
  String firstName = 'PT',
  String surname = 'Tester',
  String token = 'token-123',
}) {
  return User(
    id: id,
    firstName: firstName,
    surname: surname,
    name: '$firstName $surname',
    baseUrl: 'https://afyamsafiri-admin.moh.go.tz/test',
    token: token,
    isLoggedIn: true,
    dirty: false,
  );
}

void main() {
  late MockDHIS2Service mockDHIS2Service;
  late AuthDhis2DataSource dataSource;

  setUp(() {
    mockDHIS2Service = MockDHIS2Service();
    dataSource = AuthDhis2DataSource(dhis2Service: mockDHIS2Service);
  });

  group('AuthDhis2DataSource', () {
    group('login', () {
      test('returns AuthResponse when login succeeds and user is returned', () async {
        when(() => mockDHIS2Service.loginWithCredentials())
            .thenAnswer((_) async => LoginResponseStatus.ONLINE_LOGIN_SUCCESS);
        when(() => mockDHIS2Service.getCurrentUser())
            .thenAnswer((_) async => createTestUser());

        final response = await dataSource.login('pttester', 'pass');

        expect(response.userId, 'pttester-id');
        expect(response.token, 'token-123');
        verify(() => mockDHIS2Service.loginWithCredentials()).called(1);
        verify(() => mockDHIS2Service.getCurrentUser()).called(1);
      });

      test('throws Exception when loginStatus is not ONLINE_LOGIN_SUCCESS', () async {
        final failureStatus = LoginResponseStatus.values.firstWhere(
          (s) => s != LoginResponseStatus.ONLINE_LOGIN_SUCCESS,
        );
        when(() => mockDHIS2Service.loginWithCredentials())
            .thenAnswer((_) async => failureStatus);

        expect(
          () => dataSource.login('pttester', 'wrongpass'),
          throwsA(isA<Exception>()),
        );
      });

      test('throws Exception when getCurrentUser returns null after success', () async {
        when(() => mockDHIS2Service.loginWithCredentials())
            .thenAnswer((_) async => LoginResponseStatus.ONLINE_LOGIN_SUCCESS);
        when(() => mockDHIS2Service.getCurrentUser())
            .thenAnswer((_) async => null);

        expect(
          () => dataSource.login('pttester', 'pass'),
          throwsA(isA<Exception>()),
        );
      });
    });

    group('register', () {
      test('throws UnimplementedError', () async {
        const request = RegistrationRequest(
          fullName: 'Jane Doe',
          email: 'jane@example.com',
          password: 'password123',
          phone: '+255700000000',
        );

        expect(
          () => dataSource.register(request),
          throwsA(isA<UnimplementedError>()),
        );
      });
    });

    group('logout', () {
      test('delegates to dhis2Service.logout', () async {
        when(() => mockDHIS2Service.logout()).thenAnswer((_) async {});

        await dataSource.logout();

        verify(() => mockDHIS2Service.logout()).called(1);
      });
    });

    group('isLoggedIn', () {
      test('returns true when dhis2Service is authenticated', () async {
        when(() => mockDHIS2Service.isAuthenticated()).thenAnswer((_) async => true);

        final result = await dataSource.isLoggedIn();

        expect(result, isTrue);
        verify(() => mockDHIS2Service.isAuthenticated()).called(1);
      });

      test('returns false when dhis2Service is not authenticated', () async {
        when(() => mockDHIS2Service.isAuthenticated()).thenAnswer((_) async => false);

        final result = await dataSource.isLoggedIn();

        expect(result, isFalse);
      });
    });

    group('getCurrentUser', () {
      test('returns mapped user when currentUser exists', () async {
        when(() => mockDHIS2Service.getCurrentUser())
            .thenAnswer((_) async => createTestUser());

        final user = await dataSource.getCurrentUser();

        expect(user, isNotNull);
        expect(user!['id'], 'pttester-id');
        expect(user['fullName'], 'PT Tester');
      });

      test('returns null when currentUser is null', () async {
        when(() => mockDHIS2Service.getCurrentUser())
            .thenAnswer((_) async => null);

        final user = await dataSource.getCurrentUser();

        expect(user, isNull);
      });
    });
  });
}
