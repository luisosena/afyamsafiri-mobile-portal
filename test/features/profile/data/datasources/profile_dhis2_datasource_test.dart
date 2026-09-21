import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:d2_touch/modules/auth/entities/user.entity.dart';
import 'package:afyamsafiri/core/services/dhis2_service.dart';
import 'package:afyamsafiri/features/profile/data/datasources/profile_dhis2_datasource.dart';

class MockDHIS2Service extends Mock implements DHIS2Service {}

User createTestUser({
  String id = 'user-001',
  String firstName = 'Jane',
  String surname = 'Doe',
  String phoneNumber = '+255711223344',
  String name = 'Jane Doe',
}) {
  return User(
    id: id,
    firstName: firstName,
    surname: surname,
    name: name,
    phoneNumber: phoneNumber,
    baseUrl: 'https://afyamsafiri-admin.moh.go.tz/test',
    isLoggedIn: true,
    dirty: false,
  );
}

void main() {
  late MockDHIS2Service mockDHIS2Service;
  late ProfileDhis2DataSource dataSource;

  setUp(() {
    mockDHIS2Service = MockDHIS2Service();
    dataSource = ProfileDhis2DataSource(dhis2Service: mockDHIS2Service);
  });

  group('ProfileDhis2DataSource', () {
    group('getProfile', () {
      test('returns ProfileModel when currentUser is present', () async {
        when(() => mockDHIS2Service.getCurrentUser())
            .thenAnswer((_) async => createTestUser());

        final profile = await dataSource.getProfile();

        expect(profile.id, 'user-001');
        expect(profile.fullName, 'Jane Doe');
        expect(profile.phone, '+255711223344');
        verify(() => mockDHIS2Service.getCurrentUser()).called(1);
      });

      test('falls back to user.name when firstName and surname are empty', () async {
        when(() => mockDHIS2Service.getCurrentUser()).thenAnswer(
          (_) async => createTestUser(
            firstName: '',
            surname: '',
            name: 'Fallback Name',
          ),
        );

        final profile = await dataSource.getProfile();

        expect(profile.fullName, 'Fallback Name');
      });

      test('throws Exception when getCurrentUser returns null', () async {
        when(() => mockDHIS2Service.getCurrentUser())
            .thenAnswer((_) async => null);

        expect(
          () => dataSource.getProfile(),
          throwsA(isA<Exception>()),
        );
      });
    });

    group('updateProfile', () {
      test('throws UnimplementedError', () async {
        expect(
          () => dataSource.updateProfile(fullName: 'New Name'),
          throwsA(isA<UnimplementedError>()),
        );
      });
    });
  });
}
